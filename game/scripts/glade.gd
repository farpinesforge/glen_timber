extends Node2D

## West of the forest's lower-left fork. One viewport. A small stone chapel
## in the trees. The right edge returns to that fork.


const FOREST_SCENE := "res://scenes/forest.tscn"

var _leaving: bool = false


func _ready() -> void:
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.GLADE_RETURN
	get_tree().call_deferred("change_scene_to_file", FOREST_SCENE)
