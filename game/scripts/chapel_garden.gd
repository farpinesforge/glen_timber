extends Node2D

## The quiet ground behind the chapel. One viewport, so it does not scroll.
## No one is here. The south door returns to the chapel.


const CHAPEL_SCENE := "res://scenes/chapel_interior.tscn"

var _leaving: bool = false


func _ready() -> void:
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var chapel: Script = load("res://scripts/chapel_interior.gd")
	chapel.return_spawn = chapel.GARDEN_RETURN
	if not SceneFade.change_to(CHAPEL_SCENE):
		return
	_leaving = true
