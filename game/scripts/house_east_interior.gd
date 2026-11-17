extends Node2D

## Inside the east village cottage. One viewport, so it does not scroll.
## The door stays shut until nine boards open it. The better iron is on
## the floor. The south door returns to the path outside.


const VILLAGE_SCENE := "res://scenes/village.tscn"
const REACH := 40.0

const Keeper = preload("res://scripts/keeper.gd")
const IRON_TEX := preload("res://assets/sprites/items/materials/iron.png")

var _leaving: bool = false
var _iron_pos := Vector2(200, 160)
var _iron_gone := false


func _ready() -> void:
	_iron_gone = Keeper.has_better_iron or Keeper.axe == "improved"
	_add_iron()
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(_id: String) -> Vector2:
	return _iron_pos


func action_prompt() -> String:
	if _iron_gone:
		return ""
	if $Player.position.distance_to(_iron_pos) > REACH:
		return ""
	return "Take the better iron."


func try_use() -> void:
	if _iron_gone:
		return
	if $Player.position.distance_to(_iron_pos) > REACH:
		return
	Keeper.has_better_iron = true
	_iron_gone = true
	var iron := get_node_or_null("Iron")
	if iron != null:
		iron.visible = false
	_sync_carry()


func _add_iron() -> void:
	var node := Sprite2D.new()
	node.name = "Iron"
	node.position = _iron_pos
	node.centered = true
	node.z_index = -1
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.texture = IRON_TEX
	node.visible = not _iron_gone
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
	_leaving = true
	var village: Script = load("res://scripts/village.gd")
	village.return_spawn = village.HOUSE_EAST_RETURN
	SceneFade.change_to(VILLAGE_SCENE)
