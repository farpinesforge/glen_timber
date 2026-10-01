"""Provider-agnostic model calls.

Real calls go through LiteLLM, which speaks OpenAI, Anthropic, and Gemini with
one signature and reports the dollar cost of each call from actual token
counts. Nothing above this module knows which provider is in use.

Offline mode (STUDIO_OFFLINE=1) swaps in a scripted fake model. It costs
nothing, touches no network, and is what the test suite runs against.
"""

from __future__ import annotations

import time
from dataclasses import dataclass, field
from typing import Any, Callable

from studio import config

RETRY_ATTEMPTS = 3
RETRY_SECONDS = (1.0, 2.0, 4.0)


class LLMError(Exception):
    """A model call failed after retries. The task should park, not crash."""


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


def _is_transient(exc: BaseException) -> bool:
    """Connection resets, timeouts, and 5xx/429s are worth retrying."""
    name = type(exc).__name__.lower()
    text = str(exc).lower()
    needles = (
        "connection reset",
        "errno 54",
        "econnreset",
        "timed out",
        "timeout",
        "temporarily unavailable",
        "rate limit",
        "429",
        "503",
        "502",
        "overloaded",
    )
    if any(n in text for n in needles):
        return True
    return any(
        n in name
        for n in (
            "timeout",
            "connecterror",
            "internalserver",
            "ratelimit",
            "apiconnection",
            "serviceunavailable",
            "connectionreset",
        )
    )


def _invoke_model(
    model: str,
    messages: list[dict],
    tools: list[dict],
    reasoning_effort: str | None = None,
) -> Any:
    import litellm

    litellm.drop_params = True
    kwargs: dict[str, Any] = {"model": model, "messages": messages}
    if tools:
        kwargs["tools"] = tools
        kwargs["tool_choice"] = "auto"
    if reasoning_effort:
        kwargs["reasoning_effort"] = reasoning_effort
    return litellm.completion(**kwargs)


def complete(
    model: str,
    messages: list[dict],
    tools: list[dict] | None = None,
    *,
    sleep: Callable[[float], None] = time.sleep,
    reasoning_effort: str | None = None,
) -> LLMResponse:
    """Single model call. Transient network errors are retried a few times."""
    tools = tools or []

    if config.OFFLINE:
        handler = _fake_handler or _default_fake
        return handler(model, messages, tools)

    last: BaseException | None = None
    for attempt in range(1, RETRY_ATTEMPTS + 1):
        try:
            return _parse_litellm_response(
                _invoke_model(
                    model, messages, tools, reasoning_effort=reasoning_effort
                ),
                model,
            )
        except LLMError:
            raise
        except Exception as exc:
            last = exc
            if not _is_transient(exc) or attempt == RETRY_ATTEMPTS:
                break
            wait = RETRY_SECONDS[min(attempt - 1, len(RETRY_SECONDS) - 1)]
            print(
                f"  Model call dropped ({type(exc).__name__}). "
                f"Retry {attempt}/{RETRY_ATTEMPTS - 1} in {wait:.0f}s. Sit tight.",
                flush=True,
            )
            sleep(wait)
    assert last is not None
    raise LLMError(
        f"The model call failed after {RETRY_ATTEMPTS} tries: {last}. "
        "Work on disk is kept. Run the same task again."
    ) from last
