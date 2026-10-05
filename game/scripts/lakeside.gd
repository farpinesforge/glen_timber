extends Node2D

## East of the river, once the bridge is in. 960×360. A handful of log
## cabins on a quiet shore. The first cabin opens because you arrived.
## The second stays shut. The left edge returns to the river's east bank.


const RIVER_SCENE := "res://scenes/river.tscn"
const HUT_SCENE := "res://scenes/hut_interior.tscn"
const HUT_RETURN := Vector2(128, 176)

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	_apply_return_spawn()
	$LeftExitTrigger.body_entered.connect(_on_left_exit_body_entered)
	$HutDoorA.body_entered.connect(_on_hut_door_body_entered)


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
	var river: Script = load("res://scripts/river.gd")
	river.return_spawn = river.LAKESIDE_RETURN
	if not SceneFade.change_to(RIVER_SCENE):
		return
	_leaving = true


func _on_hut_door_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not SceneFade.change_to(HUT_SCENE):
		return
	_leaving = true
