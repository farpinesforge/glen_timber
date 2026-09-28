extends Node2D

## Bare forest. No painting yet. The camera follows the player so the
## sprite stays on screen inside the 960×1440 area.


func _ready() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 1440))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()
