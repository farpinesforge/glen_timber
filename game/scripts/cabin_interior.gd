extends Node2D

## Inside the cabin. One viewport, 640×360, so it does not scroll.
## The door returns to the yard, just outside the entrance.


const YARD_SCENE := "res://scenes/cabin.tscn"

var _leaving: bool = false


func _ready() -> void:
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var yard: Script = load("res://scripts/cabin.gd")
	yard.return_spawn = yard.DOOR_RETURN
	get_tree().call_deferred("change_scene_to_file", YARD_SCENE)
