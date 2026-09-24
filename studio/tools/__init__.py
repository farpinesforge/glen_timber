"""Importing this package registers every tool.

Adding a new tool means creating (or extending) a module here and importing it
below; nothing else needs to change.
"""

from studio.tools import fs, git, godot, project, shell  # noqa: F401
from studio.tools.registry import (  # noqa: F401
    REGISTRY,
    Tool,
    ToolContext,
    get_tools,
    run_tool,
)

__all__ = ["REGISTRY", "Tool", "ToolContext", "get_tools", "run_tool"]
