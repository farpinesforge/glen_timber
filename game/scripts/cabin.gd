extends Node2D

## One viewport, 640×360. No camera: the whole room is on screen.
## The right edge returns to the upper-left fork in the forest.


const FOREST_SCENE := "res://scenes/forest.tscn"

var _leaving: bool = false


func _ready() -> void:
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.CABIN_RETURN
	get_tree().call_deferred("change_scene_to_file", FOREST_SCENE)
