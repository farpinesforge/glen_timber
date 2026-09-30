extends Node2D

## South of the village. 960×1080, one and a half screens by three.
## The dirt path wanders, with two forks to the left and one to the right.
## Grass is walkable only on those patches. The rest is solid woods.
## The north gold bar returns to the village. The upper-left fork enters the cabin.
## The right fork enters the river. The south path enters the meadow. The
## lower-left fork enters the chapel glade. Coming back uses return_spawn.


const TILE := 16
const CABIN_RETURN := Vector2(150, 220)
const RIVER_RETURN := Vector2(760, 370)
const MEADOW_RETURN := Vector2(365, 900)
const GLADE_RETURN := Vector2(160, 820)

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	_build_woods()
	_apply_return_spawn()
	$NorthExitTrigger.body_entered.connect(_on_north_exit_body_entered)
	$CabinExitTrigger.body_entered.connect(_on_cabin_exit_body_entered)
	$RiverExitTrigger.body_entered.connect(_on_river_exit_body_entered)
	$MeadowExitTrigger.body_entered.connect(_on_meadow_exit_body_entered)
	$GladeExitTrigger.body_entered.connect(_on_glade_exit_body_entered)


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
	get_tree().call_deferred("change_scene_to_file", "res://scenes/village.tscn")


func _on_cabin_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", "res://scenes/cabin.tscn")


func _on_river_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", "res://scenes/river.tscn")


func _on_meadow_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", "res://scenes/meadow.tscn")


func _on_glade_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	_leaving = true
	get_tree().call_deferred("change_scene_to_file", "res://scenes/glade.tscn")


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
