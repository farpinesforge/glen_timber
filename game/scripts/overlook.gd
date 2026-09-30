extends Node2D

## A foothill terrace above the village green. One viewport, so it does not
## scroll. Stone, grass, and sky. The south edge returns to the green.


const GREEN_SCENE := "res://scenes/village_green.tscn"

var _leaving: bool = false


func _ready() -> void:
	$SouthExitTrigger.body_entered.connect(_on_south_exit_body_entered)


func _on_south_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var green: Script = load("res://scripts/village_green.gd")
	green.return_spawn = green.OVERLOOK_RETURN
	get_tree().call_deferred("change_scene_to_file", GREEN_SCENE)
