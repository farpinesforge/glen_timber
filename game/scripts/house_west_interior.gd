extends Node2D

## Inside the far-left village house. One viewport, so it does not scroll.
## This is not Leaf's house. The wood hammer is on the desk. The south
## door returns to the village path outside the house.


const VILLAGE_SCENE := "res://scenes/village.tscn"
const REACH := 40.0

const Keeper = preload("res://scripts/keeper.gd")
const HAMMER_TEX := preload("res://assets/sprites/items/tools/wood_hammer.png")

var _leaving: bool = false
var _hammer_pos := Vector2(320, 108)
var _hammer_gone := false


func _ready() -> void:
	_hammer_gone = Keeper.has_wood_hammer
	_add_hammer()
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(_id: String) -> Vector2:
	return _hammer_pos


func action_prompt() -> String:
	if _hammer_gone:
		return ""
	if $Player.position.distance_to(_hammer_pos) > REACH:
		return ""
	return "Take the wood hammer."


func try_use() -> void:
	if _hammer_gone:
		return
	if $Player.position.distance_to(_hammer_pos) > REACH:
		return
	Keeper.has_wood_hammer = true
	_hammer_gone = true
	var hammer := get_node_or_null("WoodHammer")
	if hammer != null:
		hammer.visible = false
	_sync_carry()


func _add_hammer() -> void:
	var node := Sprite2D.new()
	node.name = "WoodHammer"
	node.position = _hammer_pos
	node.centered = true
	node.z_index = -1
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.texture = HAMMER_TEX
	node.visible = not _hammer_gone
	add_child(node)


func _refresh_prompt() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line(action_prompt())


func _sync_carry() -> void:
	var hud := get_node_or_null("Player/CarryHud")
	if hud != null and hud.has_method("refresh"):
		hud.refresh()


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var village: Script = load("res://scripts/village.gd")
	village.return_spawn = village.HOUSE_WEST_RETURN
	if not SceneFade.change_to(VILLAGE_SCENE):
		return
	_leaving = true
