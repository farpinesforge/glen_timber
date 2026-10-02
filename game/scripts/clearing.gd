extends Node2D

## The quiet corner past the two large trees. One viewport, so it does not
## scroll. Nothing else lives here yet. The south edge returns to the spur.


const FOREST_SCENE := "res://scenes/forest.tscn"

var _leaving: bool = false


func _ready() -> void:
	$SouthExitTrigger.body_entered.connect(_on_south_exit_body_entered)


func _on_south_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.CLEARING_RETURN
	SceneFade.change_to(FOREST_SCENE)
