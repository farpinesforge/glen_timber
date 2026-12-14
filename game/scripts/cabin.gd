extends Node2D

## Leaf's yard. One viewport, 640×360, so it does not scroll.
## The forge, the rusty axe, and the three small trees are here. The
## sawhorse already in the scene is the saw. The building door opens the
## interior. The right edge returns to the upper-left fork in the forest.
## Coming back from the interior uses return_spawn so the player stands
## outside the door. A fresh visit, with no return pending, stands him in
## the yard instead of on that exit.


const FOREST_SCENE := "res://scenes/forest.tscn"
const INTERIOR_SCENE := "res://scenes/cabin_interior.tscn"
const DOOR_RETURN := Vector2(130, 194)
const FOREST_RETURN := Vector2(596, 180)
const HOME := Vector2(300, 160)
const REACH := 40.0
const BOARDS_PER_SMALL_LOG := 3
const BOARDS_PER_LARGE_LOG := 6

const WOOD := Color("#8b5e3c")
const STONE := Color("#7a7568")
const GOLD := Color("#e0c36a")

const Keeper = preload("res://scripts/keeper.gd")
const TREE_ROUND := preload("res://assets/sprites/props/tree_round.png")
const STUMP_ROUND := preload("res://assets/sprites/props/stump_round.png")
## Trunk foot inside each picture, so the sprite stands where the old box stood.
const ROUND_FEET := Vector2(23.5, 62.0)
const STUMP_FEET := Vector2(8.0, 11.0)
const AXE_RUSTY := preload("res://assets/sprites/items/tools/axe_rusty.png")
const STONES_TEX := preload("res://assets/sprites/items/materials/stones.png")
const IRON_TEX := preload("res://assets/sprites/items/materials/iron.png")

static var return_spawn := Vector2.ZERO

var _leaving: bool = false
var _spots: Array[Dictionary] = []
var _forge_mouth: ColorRect


func _ready() -> void:
	_build_workshop()
	if return_spawn != Vector2.ZERO:
		_apply_return_spawn()
	elif get_tree().current_scene == self:
		# The scene's authored position is the forest arrival. The game
		# itself opens with Leaf at home, clear of that exit, unless a
		# save already put him somewhere.
		if DisplayServer.get_name() != "headless" and Keeper.has_resume and Keeper.resume_scene != scene_file_path:
			if ResourceLoader.exists(Keeper.resume_scene):
				SceneFade.cover()
				call_deferred("_resume_elsewhere", Keeper.resume_scene)
			else:
				Keeper.has_resume = false
				$Player.position = HOME
		elif not Keeper.resume_applied:
			$Player.position = HOME
		Keeper.resume_applied = false
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)
	$DoorExitTrigger.body_entered.connect(_on_door_exit_body_entered)
	_refresh_prompt()
	_sync_carry()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func _resume_elsewhere(path: String) -> void:
	if SceneFade.change_to(path, true):
		return
	SceneFade.uncover()
	Keeper.has_resume = false
	$Player.position = HOME


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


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
		"axe":
			if Keeper.axe == "none":
				Keeper.axe = "rusty"
				_hide_spot(spot)
		"stones":
			if not Keeper.has_stones:
				Keeper.has_stones = true
				_hide_spot(spot)
		"iron":
			if not Keeper.has_iron:
				Keeper.has_iron = true
				_hide_spot(spot)
		"forge":
			if Keeper.has_rough_iron and Keeper.straps == 0:
				Keeper.has_rough_iron = false
				Keeper.straps = 2
			elif Keeper.axe == "rusty" and Keeper.has_stones and Keeper.has_iron and not Keeper.forge_lit:
				Keeper.has_stones = false
				Keeper.has_iron = false
				Keeper.axe = "restored"
				Keeper.forge_lit = true
				_show_forge_lit()
			elif Keeper.axe == "restored" and Keeper.has_better_iron:
				Keeper.has_better_iron = false
				Keeper.axe = "improved"
		"tree":
			if Keeper.axe == "restored" or Keeper.axe == "improved":
				var tree_id := String(spot["id"])
				if tree_id not in Keeper.felled:
					Keeper.felled.append(tree_id)
					Keeper.logs += 1
					_hide_spot(spot)
					spot["block"].collision_layer = 0
					_stump(spot["node"].position)
		"saw":
			if Keeper.has_blade and not Keeper.saw_fitted:
				Keeper.has_blade = false
				Keeper.saw_fitted = true
				_show_saw_fitted()
			elif Keeper.trunks > 0 and Keeper.saw_fitted:
				Keeper.trunks -= 1
				Keeper.timbers += 1
			elif Keeper.large_logs > 0:
				Keeper.large_logs -= 1
				Keeper.boards += BOARDS_PER_LARGE_LOG
			elif Keeper.logs > 0:
				Keeper.logs -= 1
				Keeper.boards += BOARDS_PER_SMALL_LOG
	_sync_carry()


func _nearest() -> Dictionary:
	var origin: Vector2 = $Player.position
	var best: Dictionary = {}
	var best_distance := REACH
	for spot in _spots:
		if spot["gone"]:
			continue
		var distance: float = origin.distance_to(spot["pos"])
		if distance <= best_distance:
			best = spot
			best_distance = distance
	return best


func _prompt_for(spot: Dictionary) -> String:
	match String(spot["kind"]):
		"axe":
			return "Take the rusty axe"
		"stones":
			return "Take the stones"
		"iron":
			return "Take the old iron"
		"forge":
			return _forge_prompt()
		"tree":
			if Keeper.axe == "none":
				return "The rusty axe is by the forge."
			if Keeper.axe == "rusty":
				return "Restore it at the forge first."
			return "Chop for a small log."
		"saw":
			return _saw_prompt()
	return ""


func _saw_prompt() -> String:
	if Keeper.has_blade and not Keeper.saw_fitted:
		return "Fit the saw blade."
	if Keeper.trunks > 0 and Keeper.saw_fitted:
		return "Saw this trunk into timber."
	if Keeper.large_logs > 0:
		return "Saw this large log into 6 boards."
	if Keeper.logs > 0:
		return "Saw this log into 3 boards."
	if Keeper.trunks > 0:
		return "Fit the blade before a trunk."
	return "Bring a log from the yard trees."


func _forge_prompt() -> String:
	if Keeper.has_rough_iron and Keeper.straps == 0:
		return "Forge two straps from this iron."
	if Keeper.axe == "improved":
		return ""
	if Keeper.axe == "restored" and Keeper.has_better_iron:
		return "Improve the axe with this iron."
	if Keeper.forge_lit:
		return ""
	if Keeper.axe != "rusty":
		return "Bring the rusty axe here."
	if not Keeper.has_stones and not Keeper.has_iron:
		return "Need the stones and the old iron."
	if not Keeper.has_stones:
		return "Need the stones by the forge."
	if not Keeper.has_iron:
		return "Need the old iron by the forge."
	return "Restore the axe with these."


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


func _build_workshop() -> void:
	var forge_at := Vector2(400, 72)
	_add_forge(forge_at)
	_add_pickup("axe", "axe", Vector2(348, 72), Keeper.axe != "none")
	_add_pickup("stones", "stones", Vector2(452, 72), Keeper.has_stones or Keeper.forge_lit)
	_add_pickup("iron", "iron", Vector2(400, 124), Keeper.has_iron or Keeper.forge_lit)
	_add_trees()
	_spots.append({
		"id": "saw",
		"kind": "saw",
		"pos": $Sawhorse.position + Vector2(32, 14),
		"node": $Sawhorse,
		"gone": false,
	})
	if Keeper.saw_fitted:
		_show_saw_fitted()


func _add_forge(at: Vector2) -> void:
	var forge := Node2D.new()
	forge.name = "Forge"
	forge.position = at
	add_child(forge)
	_box(forge, Vector2(0, 16), Vector2(40, 18), STONE if not Keeper.forge_lit else WOOD)
	_forge_mouth = _box(forge, Vector2(8, 4), Vector2(24, 14), STONE if not Keeper.forge_lit else GOLD)
	if Keeper.forge_lit:
		_show_forge_lit()
	_solid(at + Vector2(0, 16), Vector2(40, 18))
	_spots.append({
		"id": "forge",
		"kind": "forge",
		"pos": at + Vector2(20, 18),
		"node": forge,
		"gone": false,
	})


func _show_saw_fitted() -> void:
	var beam := get_node_or_null("Sawhorse/Beam") as ColorRect
	if beam != null:
		beam.color = GOLD


func _show_forge_lit() -> void:
	if _forge_mouth != null:
		_forge_mouth.color = GOLD
	var forge := get_node_or_null("Forge")
	if forge == null:
		return
	for child in forge.get_children():
		if child is ColorRect and child != _forge_mouth:
			(child as ColorRect).color = WOOD


func _add_pickup(id: String, kind: String, at: Vector2, already_taken: bool) -> void:
	var node := Sprite2D.new()
	node.name = id.capitalize()
	node.position = at + Vector2(16, 16)
	node.centered = true
	node.z_index = -1
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "axe":
		node.texture = AXE_RUSTY
	elif kind == "stones":
		node.texture = STONES_TEX
	else:
		node.texture = IRON_TEX
	node.visible = not already_taken
	add_child(node)
	_spots.append({
		"id": id,
		"kind": kind,
		"pos": at + Vector2(10, 10),
		"node": node,
		"gone": already_taken,
	})


func _add_trees() -> void:
	var spots := {
		"small_1": Vector2(500, 64),
		"small_2": Vector2(548, 108),
		"small_3": Vector2(496, 148),
	}
	for id in spots:
		var at: Vector2 = spots[id]
		if id in Keeper.felled:
			_stump(at)
			continue
		var tree := Node2D.new()
		tree.name = id
		tree.position = at
		add_child(tree)
		var sprite := Sprite2D.new()
		sprite.texture = TREE_ROUND
		sprite.centered = false
		sprite.position = Vector2(14, 34) - ROUND_FEET
		sprite.flip_h = id == "small_2"
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tree.add_child(sprite)
		var block := _solid(at + Vector2(8, 16), Vector2(12, 16))
		_spots.append({
			"id": id,
			"kind": "tree",
			"block": block,
			"pos": at + Vector2(14, 18),
			"node": tree,
			"gone": false,
		})


func _stump(at: Vector2) -> void:
	var stump := Sprite2D.new()
	stump.texture = STUMP_ROUND
	stump.centered = false
	stump.position = at + Vector2(14, 34) - STUMP_FEET
	stump.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(stump)


func _box(parent: Node2D, at: Vector2, size: Vector2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = at
	rect.size = size
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _solid(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.position = size * 0.5
	body.add_child(shape)
	add_child(body)
	return body


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.CABIN_RETURN
	SceneFade.change_to(FOREST_SCENE)


func _on_door_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	SceneFade.change_to(INTERIOR_SCENE)
