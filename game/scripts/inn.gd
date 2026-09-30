extends Node2D

## Inside the inn on the village green. One viewport, so it does not scroll.
## Quiet and empty. The south door returns to the square.


const GREEN_SCENE := "res://scenes/village_green.tscn"

var _leaving: bool = false


func _ready() -> void:
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var green: Script = load("res://scripts/village_green.gd")
	green.return_spawn = green.INN_DOOR_RETURN
	get_tree().call_deferred("change_scene_to_file", GREEN_SCENE)
