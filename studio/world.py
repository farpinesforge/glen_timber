"""A short map of the playable scenes, read from disk.

Hand-written "what exists" notes go stale, and a stale note is how a plan
rebuilds a place that is already there or treats a finished goal as new work.
"""

from __future__ import annotations

import re
from pathlib import Path

from studio import config

# Rough walk from the village outward. Anything new is appended after these.
_ORDER = (
    "village",
    "village_green",
    "inn",
    "overlook",
    "forest",
    "cabin",
    "cabin_interior",
    "river",
    "lakeside",
    "meadow",
    "glade",
)
_SKIP = {"player.tscn", "enemy.tscn", "main.tscn"}


def world_brief() -> str:
    """One line per playable scene. Empty if the game directory is missing."""
    scene_dir = config.GAME_DIR / "scenes"
    if not scene_dir.is_dir():
        return ""
    scenes = [path for path in scene_dir.glob("*.tscn") if path.name not in _SKIP]
    scenes.sort(key=lambda path: (_ORDER.index(path.stem) if path.stem in _ORDER else len(_ORDER), path.stem))
    if not scenes:
        return ""
    lines = [
        "## Places that exist now",
        "Generated from the scene files. Trust this over an older goal.",
        "Do not plan a place that is already listed. Do not invent a second way to change scenes.",
        "An unwired trigger is a marker. Leave it unwired unless the task names it.",
        "",
    ]
    for scene in scenes:
        lines.append(_line(scene))
    return "\n".join(lines)


def _line(scene: Path) -> str:
    text = scene.read_text(encoding="utf-8", errors="replace")
    script_path = config.GAME_DIR / "scripts" / f"{scene.stem}.gd"
    script = script_path.read_text(encoding="utf-8", errors="replace") if script_path.is_file() else ""
    parts = [f"- {scene.stem} (`game/scenes/{scene.name}`"]
    if script_path.is_file():
        parts[0] += f", `game/scripts/{scene.stem}.gd`"
    parts[0] += ")"
    area = _area(text)
    if area:
        parts.append(area)
    player = _player(text)
    if player:
        parts.append(f"player at {player}")
    parts.append(_camera(text, area))
    triggers = _triggers(text)
    if triggers:
        parts.append("triggers " + ", ".join(triggers))
    dests = _destinations(script)
    if dests:
        parts.append("leaves toward " + ", ".join(dests))
    unwired = _unwired(triggers, script)
    if unwired:
        parts.append("unwired " + ", ".join(unwired))
    return " — ".join(parts)


def _area(text: str) -> str:
    match = re.search(
        r"metadata/area_size = Vector2\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*\)",
        text,
    )
    if not match:
        return ""
    width, height = match.group(1), match.group(2)
    return f"area {width}×{height}"


def _player(text: str) -> str:
    match = re.search(
        r'\[node name="Player"[^\]]*\][^\[]*?position = (Vector2\([^)]+\))',
        text,
        re.DOTALL,
    )
    return match.group(1) if match else ""


def _triggers(text: str) -> list[str]:
    return re.findall(r'\[node name="([^"]+)" type="Area2D"', text)


def _destinations(script: str) -> list[str]:
    consts = dict(
        re.findall(
            r'const\s+(\w+)\s*:=\s*"res://scenes/([^"]+)\.tscn"',
            script,
        )
    )
    found: list[str] = []
    for match in re.finditer(
        r'change_to\(\s*(?:"res://scenes/([^"]+)\.tscn"|(\w+))\s*\)',
        script,
    ):
        literal, const_name = match.group(1), match.group(2)
        name = literal or consts.get(const_name or "", "")
        stem = name.removesuffix(".tscn")
        if stem and stem not in found:
            found.append(stem)
    return found


def _unwired(triggers: list[str], script: str) -> list[str]:
    if not script:
        return []
    used = set(re.findall(r"\$([A-Za-z0-9_]+)", script))
    return [name for name in triggers if name not in used]


def _camera(text: str, area: str) -> str:
    has_camera = '[node name="Camera2D"' in text
    wide = False
    match = re.search(r"area ([0-9.]+)×([0-9.]+)", area)
    if match:
        wide = float(match.group(1)) > 640 or float(match.group(2)) > 360
    if has_camera:
        return "camera follows the player"
    if wide:
        return "NO CAMERA (a scene bigger than 640×360 renders gray without one)"
    return "one screen, no camera"
