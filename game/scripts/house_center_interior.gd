extends Node2D

## Inside the center village cottage. One viewport, so it does not scroll.
## The door stays shut until the clearing's stone opens it. A saw blade is
## on the table. Nobody lives here yet. The south door returns outside.


const VILLAGE_SCENE := "res://scenes/village.tscn"
const REACH := 40.0

const Keeper = preload("res://scripts/keeper.gd")
const BLADE_TEX := preload("res://assets/sprites/items/tools/saw_blade.png")

var _leaving: bool = false
var _blade_pos := Vector2(200, 160)
var _blade_gone := false


func _ready() -> void:
	_blade_gone = Keeper.has_blade or Keeper.saw_fitted
	_add_blade()
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(_id: String) -> Vector2:
	return _blade_pos


func action_prompt() -> String:
	if _blade_gone:
		return ""
	if $Player.position.distance_to(_blade_pos) > REACH:
		return ""
	return "Take the saw blade."


func try_use() -> void:
	if _blade_gone:
		return
	if $Player.position.distance_to(_blade_pos) > REACH:
		return
	Keeper.has_blade = true
	_blade_gone = true
	var blade := get_node_or_null("Blade")
	if blade != null:
		blade.visible = false
	_sync_carry()


func _add_blade() -> void:
	var node := Sprite2D.new()
	node.name = "Blade"
	node.position = _blade_pos
	node.centered = true
	node.z_index = -1
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.texture = BLADE_TEX
	node.visible = not _blade_gone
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
	village.return_spawn = village.HOUSE_CENTER_RETURN
	if not SceneFade.change_to(VILLAGE_SCENE):
		return
	_leaving = true
