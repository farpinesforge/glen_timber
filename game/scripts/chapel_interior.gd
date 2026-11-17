extends Node2D

## Inside the chapel. One viewport, so it does not scroll. The door stays
## shut until one bridge timber shores the frame. Rough iron is on the
## floor, kept dry. The cracked north wall opens onto a quiet garden once
## the stone hammer and the island's stone set it. The south door returns
## to the glade.


const GLADE_SCENE := "res://scenes/glade.tscn"
const GARDEN_SCENE := "res://scenes/chapel_garden.tscn"
const GARDEN_RETURN := Vector2(320, 90)
const REACH := 40.0

const Keeper = preload("res://scripts/keeper.gd")
const IRON_TEX := preload("res://assets/sprites/items/materials/iron.png")

static var return_spawn := Vector2.ZERO

var _leaving: bool = false
var _iron_pos := Vector2(200, 160)
var _wall_pos := Vector2(320, 110)
var _iron_gone := false


func _ready() -> void:
	_iron_gone = Keeper.has_rough_iron or Keeper.straps > 0
	_add_iron()
	if not Keeper.chapel_restored:
		_add_gap()
	_apply_return_spawn()
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)
	$BackExitTrigger.body_entered.connect(_on_back_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	if id == "wall":
		return _wall_pos
	return _iron_pos


func action_prompt() -> String:
	match _job():
		"iron":
			return "Take the rough iron."
		"wall":
			if not Keeper.has_stone_hammer:
				return "Need the stone hammer."
			if not Keeper.has_building_stone:
				return "Need the stone from the island."
			return "Set the cracked wall."
	return ""


func try_use() -> void:
	match _job():
		"iron":
			Keeper.has_rough_iron = true
			_iron_gone = true
			var iron := get_node_or_null("Iron")
			if iron != null:
				iron.visible = false
		"wall":
			if not Keeper.has_stone_hammer or not Keeper.has_building_stone:
				return
			Keeper.has_building_stone = false
			Keeper.chapel_restored = true
			_open_back()
	_sync_carry()


func _job() -> String:
	var best := ""
	var best_distance := REACH
	var player := $Player as Node2D
	if not _iron_gone:
		var iron_distance := player.position.distance_to(_iron_pos)
		if iron_distance <= best_distance:
			best = "iron"
			best_distance = iron_distance
	if not Keeper.chapel_restored:
		var wall_distance := player.position.distance_to(_wall_pos)
		if wall_distance <= best_distance:
			best = "wall"
	return best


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


func _add_gap() -> void:
	var body := StaticBody2D.new()
	body.name = "Gap"
	body.position = Vector2(320, 12)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(128, 24)
	shape_node.shape = rect
	body.add_child(shape_node)
	add_child(body)
	var crack := ColorRect.new()
	crack.name = "Crack"
	crack.offset_left = 256.0
	crack.offset_top = 0.0
	crack.offset_right = 384.0
	crack.offset_bottom = 24.0
	crack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crack.color = Color("#7a7568")
	add_child(crack)


func _open_back() -> void:
	var gap := get_node_or_null("Gap")
	if gap != null:
		gap.free()
	var crack := get_node_or_null("Crack")
	if crack != null:
		crack.free()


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


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var glade: Script = load("res://scripts/glade.gd")
	glade.return_spawn = glade.CHAPEL_RETURN
	if not SceneFade.change_to(GLADE_SCENE):
		return
	_leaving = true


func _on_back_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not Keeper.chapel_restored:
		return
	if not SceneFade.change_to(GARDEN_SCENE):
		return
	_leaving = true
