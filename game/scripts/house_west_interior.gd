extends Node2D

## Inside the far-left village house. One viewport, so it does not scroll.
## The south door returns to the village path outside the house.


const VILLAGE_SCENE := "res://scenes/village.tscn"

var _leaving: bool = false


func _ready() -> void:
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var village: Script = load("res://scripts/village.gd")
	village.return_spawn = village.HOUSE_WEST_RETURN
	SceneFade.change_to(VILLAGE_SCENE)
