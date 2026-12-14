extends Node2D

## South of the village. 960×1080, one and a half screens by three.
## The dirt path wanders, with two forks to the left and one to the right.
## Grass is walkable only on those patches. The rest is solid woods.
## The north gold bar returns to the village. The upper-left fork enters the cabin.
## The right fork enters the river. The south path enters the meadow. The
## lower-left fork enters the chapel glade. A short spur between the cabin
## walk and the river fork is blocked by two larger trees until the improved
## axe cuts them. Past those trees is the clearing. Coming back uses return_spawn.


const TILE := 16
const REACH := 44.0
const CABIN_RETURN := Vector2(128, 260)
const RIVER_RETURN := Vector2(808, 410)
const MEADOW_RETURN := Vector2(365, 922)
const GLADE_RETURN := Vector2(132, 815)
const CLEARING_SCENE := "res://scenes/clearing.tscn"
const CLEARING_RETURN := Vector2(650, 268)
const Keeper = preload("res://scripts/keeper.gd")
const TREE_GREAT := preload("res://assets/sprites/props/tree_great.png")
const STUMP_GREAT := preload("res://assets/sprites/props/stump_great.png")
## Trunk foot inside each picture, so the sprite stands on the same ground
## as the wide block that closes the spur.
const GREAT_FEET := Vector2(31.5, 78.0)
const STUMP_FEET := Vector2(11.0, 13.0)

static var return_spawn := Vector2.ZERO

var _leaving: bool = false
var _spots: Array[Dictionary] = []


func _ready() -> void:
	_lock_camera()
	_build_woods()
	_build_large_trees()
	_apply_return_spawn()
	$NorthExitTrigger.body_entered.connect(_on_north_exit_body_entered)
	$CabinExitTrigger.body_entered.connect(_on_cabin_exit_body_entered)
	$RiverExitTrigger.body_entered.connect(_on_river_exit_body_entered)
	$MeadowExitTrigger.body_entered.connect(_on_meadow_exit_body_entered)
	$GladeExitTrigger.body_entered.connect(_on_glade_exit_body_entered)
	$ClearingExitTrigger.body_entered.connect(_on_clearing_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func path_is_open() -> bool:
	return "large_1" in Keeper.felled and "large_2" in Keeper.felled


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
	if Keeper.axe != "improved":
		return
	var tree_id := String(spot["id"])
	if tree_id in Keeper.felled:
		return
	Keeper.felled.append(tree_id)
	Keeper.large_logs += 1
	_fell(spot)
	_sync_carry()


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 1080))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


func _on_north_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	var village: Script = load("res://scripts/village.gd")
	village.return_spawn = village.FOREST_RETURN
	SceneFade.change_to("res://scenes/village.tscn")


func _on_cabin_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	# A real scene swap runs the cabin's new-game branch unless it has
	# an explicit arrival. Only set it for an accepted departure.
	if not SceneFade.change_to("res://scenes/cabin.tscn"):
		return
	var yard: Script = load("res://scripts/cabin.gd")
	yard.return_spawn = yard.FOREST_RETURN
	_leaving = true


func _on_river_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	SceneFade.change_to("res://scenes/river.tscn")


func _on_meadow_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	SceneFade.change_to("res://scenes/meadow.tscn")


func _on_glade_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	SceneFade.change_to("res://scenes/glade.tscn")


func _on_clearing_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving or not path_is_open():
		return
	_leaving = true
	SceneFade.change_to(CLEARING_SCENE)


func _build_large_trees() -> void:
	# The woods open a whole tile when it touches the path, so the trunk has to
	# cover that margin or Leaf can slip past on either side.
	_add_large_tree("large_1", Vector2(616, 156), Rect2(592, 168, 112, 24), Vector2(630, 248))
	_add_large_tree("large_2", Vector2(656, 188), Rect2(592, 200, 112, 24), Vector2(670, 248))


func _add_large_tree(id: String, visual_at: Vector2, block: Rect2, stand_at: Vector2) -> void:
	if id in Keeper.felled:
		_stump(visual_at)
		return
	var tree := Node2D.new()
	tree.name = id
	tree.position = visual_at
	add_child(tree)
	var sprite := Sprite2D.new()
	sprite.texture = TREE_GREAT
	sprite.centered = false
	sprite.position = Vector2(3, 50) - GREAT_FEET
	sprite.flip_h = id == "large_2"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree.add_child(sprite)
	var body := StaticBody2D.new()
	body.name = "Block"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = block.size
	shape.shape = box
	shape.position = block.position - visual_at + block.size * 0.5
	body.add_child(shape)
	tree.add_child(body)
	_spots.append({
		"id": id,
		"pos": stand_at,
		"visual": visual_at,
		"node": tree,
		"gone": false,
	})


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
	if Keeper.axe == "none":
		return "An axe from the yard cuts this."
	if Keeper.axe == "rusty":
		return "Restore the axe before this tree."
	if Keeper.axe == "restored":
		return "Improve the axe before this tree."
	return "Chop for a large log."


func _fell(spot: Dictionary) -> void:
	spot["gone"] = true
	var node: Node = spot["node"]
	if node != null and is_instance_valid(node):
		var block := node.get_node_or_null("Block") as StaticBody2D
		if block != null:
			block.collision_layer = 0
			for child in block.get_children():
				if child is CollisionShape2D:
					(child as CollisionShape2D).disabled = true
		node.visible = false
	_stump(spot["visual"])


func _stump(at: Vector2) -> void:
	var stump := Sprite2D.new()
	stump.texture = STUMP_GREAT
	stump.centered = false
	stump.position = at + Vector2(3, 50) - STUMP_FEET
	stump.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(stump)


func _refresh_prompt() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line(action_prompt())


func _sync_carry() -> void:
	var hud := get_node_or_null("Player/CarryHud")
	if hud != null and hud.has_method("refresh"):
		hud.refresh()


func path_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for child in $Paths.get_children():
		var patch := child as ColorRect
		if patch == null:
			continue
		rects.append(Rect2(
			patch.offset_left,
			patch.offset_top,
			patch.offset_right - patch.offset_left,
			patch.offset_bottom - patch.offset_top
		))
	return rects


func _build_woods() -> void:
	## Fill every tile the path does not cover. The path patches stay in the
	## scene so the shape can be edited; this only keeps the player on them.
	var size: Vector2 = get_meta("area_size", Vector2(960, 1080))
	var patches := path_rects()
	var cols := int(ceil(size.x / float(TILE)))
	var rows := int(ceil(size.y / float(TILE)))
	var blocked: Array = []
	var used: Array = []
	for row in rows:
		var solid: Array[bool] = []
		var seen: Array[bool] = []
		solid.resize(cols)
		seen.resize(cols)
		for col in cols:
			var cell := Rect2(col * TILE, row * TILE, TILE, TILE)
			var open := false
			for patch in patches:
				if cell.intersects(patch):
					open = true
					break
			solid[col] = not open
		blocked.append(solid)
		used.append(seen)

	var woods := StaticBody2D.new()
	woods.name = "Woods"
	woods.collision_layer = 1
	woods.collision_mask = 0
	add_child(woods)

	for row in rows:
		var col := 0
		while col < cols:
			if not blocked[row][col] or used[row][col]:
				col += 1
				continue
			var run := col + 1
			while run < cols and blocked[row][run] and not used[row][run]:
				run += 1
			var depth := 1
			while row + depth < rows and _span_is_solid(blocked, used, row + depth, col, run):
				depth += 1
			for rr in range(row, row + depth):
				for cc in range(col, run):
					used[rr][cc] = true
			var origin := Vector2(col * TILE, row * TILE)
			var rect_size := Vector2((run - col) * TILE, depth * TILE)
			rect_size.x = minf(rect_size.x, size.x - origin.x)
			rect_size.y = minf(rect_size.y, size.y - origin.y)
			_add_wall(woods, Rect2(origin, rect_size))
			col = run


func _span_is_solid(blocked: Array, used: Array, row: int, col: int, run: int) -> bool:
	for cc in range(col, run):
		if not blocked[row][cc] or used[row][cc]:
			return false
	return true


func _add_wall(body: StaticBody2D, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.position + rect.size * 0.5
	body.add_child(shape)
