"""Stage the current game in a disposable project for windowed MCP checks."""
import argparse
import shutil
import tempfile
from pathlib import Path


def prepare(compatibility=False):
    root = Path(__file__).resolve().parents[1]
    project = Path(tempfile.mkdtemp(prefix="glen-exits-")) / "game"
    # Copy the local import cache so run_project can load textures immediately.
    shutil.copytree(root / "game", project, ignore=shutil.ignore_patterns("android", ".git"))
    config = project / "project.godot"
    content = config.read_text()
    replacements = {
        'config/name="Glen & Timber"': f'config/name="{project.parent.name}"',
        'SaveGame="*res://scripts/save_game.gd"': 'ExitCheck="*res://exit_check.gd"',
    }
    if compatibility:
        replacements['renderer/rendering_method="mobile"'] = 'renderer/rendering_method="gl_compatibility"'
    for old, new in replacements.items():
        if content.count(old) != 1:
            raise ValueError(f"Review the project configuration before staging: {old}")
        content = content.replace(old, new)
    if "use_custom_user_dir=true" in content:
        raise ValueError("Review custom save directory isolation before launching")
    config.write_text(content)
    shutil.copyfile(root / "tools/exit_check.gd", project / "exit_check.gd")
    print(project)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compatibility", action="store_true")
    prepare(parser.parse_args().compatibility)
