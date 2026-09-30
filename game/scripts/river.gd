extends Node2D

## East of the forest. 960×360, one and a half viewports wide and one tall.
## A path runs left to right across a bridge. The river blocks every other
## crossing. Walking off the left edge returns to the right-hand forest fork.


const FOREST_SCENE := "res://scenes/forest.tscn"
const LAKESIDE_SCENE := "res://scenes/lakeside.tscn"
const LAKESIDE_RETURN := Vector2(860, 206)

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	_apply_return_spawn()
	$LeftExitTrigger.body_entered.connect(_on_left_exit_body_entered)
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)


func _process(delta: float) -> void:
	for child in $Flow.get_children():
		var streak := child as ColorRect
		if streak == null:
			continue
		var speed := 72.0 if streak.name.begins_with("Fall") else 36.0
		var height := streak.offset_bottom - streak.offset_top
		streak.offset_top += speed * delta
		streak.offset_bottom = streak.offset_top + height
		if streak.offset_top > 360.0:
			streak.offset_top = -height
			streak.offset_bottom = 0.0


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 360))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


func _on_left_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.RIVER_RETURN
	get_tree().call_deferred("change_scene_to_file", FOREST_SCENE)


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", LAKESIDE_SCENE)
