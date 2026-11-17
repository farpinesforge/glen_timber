extends Node2D

## West of the forest's lower-left fork. One viewport. A small stone chapel
## in the trees. Its door stays shut until the wood hammer and one timber shore the
## rotten frame. The right edge returns to that fork.


const FOREST_SCENE := "res://scenes/forest.tscn"
const CHAPEL_SCENE := "res://scenes/chapel_interior.tscn"
const CHAPEL_RETURN := Vector2(140, 190)
const REACH := 48.0

const Keeper = preload("res://scripts/keeper.gd")

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_apply_return_spawn()
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)
	$ChapelDoor.body_entered.connect(_on_chapel_door_body_entered)
	_refresh_prompt()
	_sync_carry()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	if id == "chapel":
		return $ChapelDoor.position
	return Vector2.ZERO


func action_prompt() -> String:
	if Keeper.chapel_open:
		return ""
	if $Player.position.distance_to($ChapelDoor.position) > REACH:
		return ""
	if not Keeper.has_wood_hammer:
		return "The wood hammer is in the west cottage."
	if Keeper.timbers < 1:
		return "Need a timber from the sawhorse."
	return "Shore the door with a timber."


func try_use() -> void:
	if Keeper.chapel_open:
		return
	if $Player.position.distance_to($ChapelDoor.position) > REACH:
		return
	if not Keeper.has_wood_hammer or Keeper.timbers < 1:
		return
	Keeper.timbers -= 1
	Keeper.chapel_open = true
	_sync_carry()


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


func _refresh_prompt() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line(action_prompt())


func _sync_carry() -> void:
	var hud := get_node_or_null("Player/CarryHud")
	if hud != null and hud.has_method("refresh"):
		hud.refresh()


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.GLADE_RETURN
	if not SceneFade.change_to(FOREST_SCENE):
		return
	_leaving = true


func _on_chapel_door_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving or not Keeper.chapel_open:
		return
	if not SceneFade.change_to(CHAPEL_SCENE):
		return
	_leaving = true
