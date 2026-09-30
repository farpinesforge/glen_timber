extends Node2D

## North of the painted village. 960×360, so the square can scroll a little.
## An inn, a well, and empty stables. The north path climbs to the overlook.
## The south edge returns to the village. The inn door opens the interior.


const VILLAGE_SCENE := "res://scenes/village.tscn"
const INN_SCENE := "res://scenes/inn.tscn"
const OVERLOOK_SCENE := "res://scenes/overlook.tscn"
const INN_DOOR_RETURN := Vector2(200, 190)
const OVERLOOK_RETURN := Vector2(480, 80)

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	_apply_return_spawn()
	$SouthExitTrigger.body_entered.connect(_on_south_exit_body_entered)
	$NorthExitTrigger.body_entered.connect(_on_north_exit_body_entered)
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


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


func _on_south_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var village: Script = load("res://scripts/village.gd")
	village.return_spawn = village.GREEN_RETURN
	get_tree().call_deferred("change_scene_to_file", VILLAGE_SCENE)


func _on_north_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", OVERLOOK_SCENE)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", INN_SCENE)
