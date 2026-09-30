extends Node2D

## South of the forest. 960×360. A wandering dirt path and wildflowers, not
## a farm. The north edge returns to the forest's south path.


const FOREST_SCENE := "res://scenes/forest.tscn"

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	$NorthExitTrigger.body_entered.connect(_on_north_exit_body_entered)


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 360))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()


func _on_north_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.MEADOW_RETURN
	get_tree().call_deferred("change_scene_to_file", FOREST_SCENE)
