"""Tool registry.

A tool is a plain Python function plus a JSON schema describing its arguments.
The schema is handed to the model; the function is what actually runs. Tools
return strings, because that is what goes back into the conversation.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Callable

from studio.state import Store


@dataclass
class ToolContext:
    """Everything a tool might need beyond its own arguments."""

    store: Store
    agent: str
    task_id: str | None = None


ToolFn = Callable[..., str]


@dataclass
class Tool:
    name: str
    description: str
    parameters: dict[str, Any]
    fn: ToolFn

    def schema(self) -> dict[str, Any]:
        """OpenAI/Anthropic-compatible function-calling schema."""
        return {
            "type": "function",
            "function": {
                "name": self.name,
                "description": self.description,
                "parameters": self.parameters,
            },
        }


REGISTRY: dict[str, Tool] = {}


def tool(name: str, description: str, parameters: dict[str, Any]) -> Callable[[ToolFn], ToolFn]:
    def decorator(fn: ToolFn) -> ToolFn:
        REGISTRY[name] = Tool(name=name, description=description, parameters=parameters, fn=fn)
        return fn

    return decorator


def obj(properties: dict[str, Any], required: list[str] | None = None) -> dict[str, Any]:
    """Shorthand for a JSON-schema object."""
    return {
        "type": "object",
        "properties": properties,
        "required": required or list(properties.keys()),
        "additionalProperties": False,
    }


def get_tools(names: list[str]) -> list[Tool]:
    missing = [n for n in names if n not in REGISTRY]
    if missing:
        raise KeyError(f"Unknown tools requested: {missing}")
    return [REGISTRY[n] for n in names]


def run_tool(name: str, ctx: ToolContext, arguments: dict[str, Any]) -> str:
    """Execute a tool by name, converting any failure into readable text.

    Errors are returned rather than raised so the agent can read what went
    wrong and try a different approach, which is usually what we want.
    """
    if name not in REGISTRY:
        return f"ERROR: no such tool {name!r}."
    try:
        return REGISTRY[name].fn(ctx, **arguments)
    except TypeError as exc:
        return f"ERROR: bad arguments for {name}: {exc}"
    except Exception as exc:
        return f"ERROR: {type(exc).__name__}: {exc}"
