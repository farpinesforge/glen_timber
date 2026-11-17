extends Node2D

## One small island across the lake. The boat lands on the south shore.
## The stone hammer is already here, and one stack of stone is with it.
## Neither is made at the forge. The south edge returns to the dock.


const LAKESIDE_SCENE := "res://scenes/lakeside.tscn"
const REACH := 40.0

const Keeper = preload("res://scripts/keeper.gd")
const HAMMER_TEX := preload("res://assets/sprites/items/tools/stone_hammer.png")
const STONE_TEX := preload("res://assets/sprites/items/materials/building_stone.png")

var _leaving: bool = false
var _hammer_pos := Vector2(180, 160)
var _stone_pos := Vector2(440, 160)
var _hammer_gone := false
var _stone_gone := false


func _ready() -> void:
	_hammer_gone = Keeper.has_stone_hammer
	_stone_gone = Keeper.has_building_stone or Keeper.chapel_restored
	_add_sprite("StoneHammer", _hammer_pos, HAMMER_TEX, not _hammer_gone)
	_add_sprite("IslandStone", _stone_pos, STONE_TEX, not _stone_gone)
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	if id == "stone":
		return _stone_pos
	return _hammer_pos


func action_prompt() -> String:
	match _nearest():
		"hammer":
			return "Take the stone hammer."
		"stone":
			return "Take the building stone."
	return ""


func try_use() -> void:
	match _nearest():
		"hammer":
			Keeper.has_stone_hammer = true
			_hammer_gone = true
			_hide("StoneHammer")
		"stone":
			Keeper.has_building_stone = true
			_stone_gone = true
			_hide("IslandStone")
		_:
			return
	_sync_carry()


func _nearest() -> String:
	var best := ""
	var best_distance := REACH
	var player := $Player as Node2D
	if not _hammer_gone:
		var hammer_distance := player.position.distance_to(_hammer_pos)
		if hammer_distance <= best_distance:
			best = "hammer"
			best_distance = hammer_distance
	if not _stone_gone:
		var stone_distance := player.position.distance_to(_stone_pos)
		if stone_distance <= best_distance:
			best = "stone"
	return best


func _add_sprite(node_name: String, at: Vector2, texture: Texture2D, shown: bool) -> void:
	var node := Sprite2D.new()
	node.name = node_name
	node.position = at
	node.centered = true
	node.z_index = -1
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.texture = texture
	node.visible = shown
	add_child(node)


func _hide(node_name: String) -> void:
	var node := get_node_or_null(node_name)
	if node != null:
		node.visible = false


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
	var shore: Script = load("res://scripts/lakeside.gd")
	shore.return_spawn = shore.BOAT_RETURN
	if not SceneFade.change_to(LAKESIDE_SCENE):
		return
	_leaving = true
