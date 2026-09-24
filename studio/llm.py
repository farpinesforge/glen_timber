"""Provider-agnostic model calls.

Real calls go through LiteLLM, which speaks OpenAI, Anthropic, and Gemini with
one signature and reports the dollar cost of each call from actual token
counts. Nothing above this module knows which provider is in use.

Offline mode (STUDIO_OFFLINE=1) swaps in a scripted fake model. It costs
nothing, touches no network, and is what the test suite runs against.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any, Callable

from studio import config


@dataclass
class ToolCall:
    id: str
    name: str
    arguments: dict[str, Any]


@dataclass
class LLMResponse:
    text: str = ""
    tool_calls: list[ToolCall] = field(default_factory=list)
    usd: float = 0.0
    prompt_tokens: int = 0
    completion_tokens: int = 0
    model: str = ""


# --- offline fake model ----------------------------------------------------

# A fake handler receives (model, messages, tools) and returns an LLMResponse.
# Tests install their own to script an exact sequence of agent behaviour.
FakeHandler = Callable[[str, list[dict], list[dict]], LLMResponse]

_fake_handler: FakeHandler | None = None


def set_fake_handler(handler: FakeHandler | None) -> None:
    global _fake_handler
    _fake_handler = handler


def _default_fake(model: str, messages: list[dict], tools: list[dict]) -> LLMResponse:
    return LLMResponse(
        text="[offline mode] No fake handler installed; returning an empty reply.",
        model=model,
    )


# --- real calls ------------------------------------------------------------


def _parse_litellm_response(response: Any, model: str) -> LLMResponse:
    import json

    from litellm import completion_cost

    choice = response.choices[0].message
    calls: list[ToolCall] = []
    for raw in (getattr(choice, "tool_calls", None) or []):
        try:
            args = json.loads(raw.function.arguments or "{}")
        except json.JSONDecodeError:
            args = {"_raw": raw.function.arguments}
        calls.append(ToolCall(id=raw.id, name=raw.function.name, arguments=args))

    try:
        usd = float(completion_cost(completion_response=response) or 0.0)
    except Exception:
        # Unknown model pricing should never crash a run; it just means this
        # call is recorded as $0 and the daily cap is slightly optimistic.
        usd = 0.0

    usage = getattr(response, "usage", None)
    return LLMResponse(
        text=choice.content or "",
        tool_calls=calls,
        usd=usd,
        prompt_tokens=getattr(usage, "prompt_tokens", 0) or 0,
        completion_tokens=getattr(usage, "completion_tokens", 0) or 0,
        model=model,
    )


def complete(model: str, messages: list[dict], tools: list[dict] | None = None) -> LLMResponse:
    """Single model call. Returns text and/or tool calls plus its cost."""
    tools = tools or []

    if config.OFFLINE:
        handler = _fake_handler or _default_fake
        return handler(model, messages, tools)

    import litellm

    litellm.drop_params = True  # tolerate params a given provider doesn't support

    kwargs: dict[str, Any] = {"model": model, "messages": messages}
    if tools:
        kwargs["tools"] = tools
        kwargs["tool_choice"] = "auto"

    response = litellm.completion(**kwargs)
    return _parse_litellm_response(response, model)
