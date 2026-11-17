extends Node2D

## The quiet corner past the two large trees. One viewport, so it does not
## scroll. Twelve boards lay a walk across the gap. Stone and two long
## trunks wait on the far side. The south edge returns to the spur.


const FOREST_SCENE := "res://scenes/forest.tscn"
const BOARDS := 12
const REACH := 48.0
const WOOD := Color("#8b5e3c")
const PATH := Color(0.768627, 0.647059, 0.454902, 1)
const TRENCH := Color("#5c4030")

const Keeper = preload("res://scripts/keeper.gd")
const DIRT_FILL := preload("res://shaders/dirt_fill.tres")
const STONE_TEX := preload("res://assets/sprites/items/materials/building_stone.png")

var _leaving: bool = false
var _spots: Array[Dictionary] = []
var _gap: StaticBody2D


func _ready() -> void:
	_build_gap()
	_build_far_side()
	$SouthExitTrigger.body_entered.connect(_on_south_exit_body_entered)
	_refresh_prompt()
	_sync_carry()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	for spot in _spots:
		if spot["id"] == id:
			return spot["pos"]
	return Vector2.ZERO


func action_prompt() -> String:
	var spot := _nearest()
	if spot.is_empty():
		return ""
	return _prompt_for(spot)


func try_use() -> void:
	var spot := _nearest()
	if spot.is_empty():
		return
	match String(spot["kind"]):
		"walk":
			if not Keeper.has_wood_hammer or Keeper.clearing_walk or Keeper.boards < BOARDS:
				return
			Keeper.boards -= BOARDS
			Keeper.clearing_walk = true
			_open_walk()
			spot["gone"] = true
		"stone":
			if not Keeper.clearing_walk or Keeper.has_building_stone or Keeper.center_door_open:
				return
			Keeper.has_building_stone = true
			_hide_spot(spot)
		"trunk":
			if not Keeper.clearing_walk:
				return
			var trunk_id := String(spot["id"])
			if trunk_id in Keeper.trunks_gone:
				return
			Keeper.trunks_gone.append(trunk_id)
			Keeper.trunks += 1
			_hide_spot(spot)
	_sync_carry()


func _nearest() -> Dictionary:
	var origin: Vector2 = $Player.position
	var best: Dictionary = {}
	var best_distance := REACH
	for spot in _spots:
		if spot["gone"]:
			continue
		if spot["kind"] != "walk" and not Keeper.clearing_walk:
			continue
		var distance: float = origin.distance_to(spot["pos"])
		if distance <= best_distance:
			best = spot
			best_distance = distance
	return best


func _prompt_for(spot: Dictionary) -> String:
	match String(spot["kind"]):
		"walk":
			if not Keeper.has_wood_hammer:
				return "The wood hammer is in the west cottage."
			if Keeper.boards < BOARDS:
				return "Need 12 boards from the large trees."
			return "Lay the walk with 12 boards."
		"stone":
			return "Take the building stone."
		"trunk":
			return "Take the long trunk."
	return ""


func _build_gap() -> void:
	var trench := ColorRect.new()
	trench.name = "Trench"
	trench.position = Vector2(16, 148)
	trench.size = Vector2(608, 32)
	trench.color = TRENCH
	trench.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trench)
	_wall(Rect2(16, 148, 256, 32))
	_wall(Rect2(368, 148, 256, 32))
	if Keeper.clearing_walk:
		_planks()
	else:
		_gap = _wall(Rect2(272, 148, 96, 32))
		_gap.name = "Gap"
	_spots.append({
		"id": "walk",
		"kind": "walk",
		"pos": Vector2(320, 200),
		"node": trench,
		"gone": Keeper.clearing_walk,
	})


func _open_walk() -> void:
	if _gap != null and is_instance_valid(_gap):
		_gap.collision_layer = 0
		for child in _gap.get_children():
			if child is CollisionShape2D:
				(child as CollisionShape2D).disabled = true
	_planks()


func _planks() -> void:
	var planks := ColorRect.new()
	planks.name = "Planks"
	planks.position = Vector2(272, 148)
	planks.size = Vector2(96, 32)
	planks.color = PATH
	planks.material = DIRT_FILL
	planks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(planks)


func _build_far_side() -> void:
	var stone_gone := Keeper.has_building_stone or Keeper.center_door_open
	var stone := Sprite2D.new()
	stone.name = "Stone"
	stone.position = Vector2(220, 96)
	stone.centered = true
	stone.z_index = -1
	stone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stone.texture = STONE_TEX
	stone.visible = not stone_gone
	add_child(stone)
	_spots.append({
		"id": "stone",
		"kind": "stone",
		"pos": Vector2(220, 96),
		"node": stone,
		"gone": stone_gone,
	})
	_add_trunk("trunk_1", Vector2(400, 100))
	_add_trunk("trunk_2", Vector2(500, 100))


func _add_trunk(id: String, at: Vector2) -> void:
	var gone := id in Keeper.trunks_gone
	var trunk := ColorRect.new()
	trunk.name = id
	trunk.position = at
	trunk.size = Vector2(36, 14)
	trunk.color = WOOD
	trunk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trunk.visible = not gone
	add_child(trunk)
	_spots.append({
		"id": id,
		"kind": "trunk",
		"pos": at + Vector2(18, 8),
		"node": trunk,
		"gone": gone,
	})


func _wall(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.size * 0.5
	body.add_child(shape)
	add_child(body)
	return body


func _hide_spot(spot: Dictionary) -> void:
	spot["gone"] = true
	var node: Node = spot["node"]
	if node != null and is_instance_valid(node):
		node.visible = false


func _refresh_prompt() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line(action_prompt())


func _sync_carry() -> void:
	var hud := get_node_or_null("Player/CarryHud")
	if hud != null and hud.has_method("refresh"):
		hud.refresh()


func _on_south_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.CLEARING_RETURN
	if not SceneFade.change_to(FOREST_SCENE):
		return
	_leaving = true
