extends Node2D

## South of the forest. 960×360. A wandering dirt path and wildflowers, not
## a farm. The north edge returns to the forest's south path.
##
## Patch is eight grass cells by three, with a stone edge along the south
## side, on open grass. It sits west of the dirt path and clear of the
## north return.


const FOREST_SCENE := "res://scenes/forest.tscn"
const GroundPatch = preload("res://scripts/ground_patch.gd")

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	GroundPatch.lay($Patch)
	$NorthExitTrigger.body_entered.connect(_on_north_exit_body_entered)


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 360))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()


func _on_north_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.MEADOW_RETURN
	SceneFade.change_to(FOREST_SCENE)
