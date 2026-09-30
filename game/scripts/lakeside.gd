extends Node2D

## East of the river. 960×360. A handful of log cabins on a quiet shore.
## The left edge returns to the river's east bank.


const RIVER_SCENE := "res://scenes/river.tscn"

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	$LeftExitTrigger.body_entered.connect(_on_left_exit_body_entered)


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 360))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()


func _on_left_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var river: Script = load("res://scripts/river.gd")
	river.return_spawn = river.LAKESIDE_RETURN
	get_tree().call_deferred("change_scene_to_file", RIVER_SCENE)
