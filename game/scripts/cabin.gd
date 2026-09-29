extends Node2D

## The cabin yard. One viewport, 640×360, so it does not scroll.
## The building door opens the interior. The right edge returns to the
## upper-left fork in the forest. Coming back from the interior uses
## return_spawn so the player stands outside the door.


const FOREST_SCENE := "res://scenes/forest.tscn"
const INTERIOR_SCENE := "res://scenes/cabin_interior.tscn"
const DOOR_RETURN := Vector2(180, 190)

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_apply_return_spawn()
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.CABIN_RETURN
	get_tree().call_deferred("change_scene_to_file", FOREST_SCENE)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", INTERIOR_SCENE)
