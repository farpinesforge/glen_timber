extends Node2D

## The second cabin on the lakeside. One viewport, so it does not scroll.
## The stone hammer sets the stones already in the wall, and then it opens.
## Nothing else is here. Nobody lives here yet. The south door returns
## to the shore.


const LAKESIDE_SCENE := "res://scenes/lakeside.tscn"

var _leaving: bool = false


func _ready() -> void:
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var shore: Script = load("res://scripts/lakeside.gd")
	shore.return_spawn = shore.HUT_B_RETURN
	if not SceneFade.change_to(LAKESIDE_SCENE):
		return
	_leaving = true
