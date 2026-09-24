extends Node2D

## Placeholder root scene. The agents will grow this into the real game.
## It exists so `godot --headless` has something valid to boot and so the
## project check means something from day one.

func _ready() -> void:
	print("Game booted. Main scene ready.")
