extends Node2D

## The first cabin on the lakeside. One viewport, so it does not scroll.
## It opens because the bridge is in. Nothing else is here. The south
## door returns to the shore. The next cabin stays shut.


const LAKESIDE_SCENE := "res://scenes/lakeside.tscn"

var _leaving: bool = false


func _ready() -> void:
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var shore: Script = load("res://scripts/lakeside.gd")
	shore.return_spawn = shore.HUT_RETURN
	if not SceneFade.change_to(LAKESIDE_SCENE):
		return
	_leaving = true
