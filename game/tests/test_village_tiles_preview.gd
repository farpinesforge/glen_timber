extends "res://tests/case.gd"

const ORIGINAL := preload("res://scenes/village.tscn")
const PREVIEW_PATH := "res://tests/fixtures/village_tiles_preview.tscn"
const Routes = preload("res://tests/test_routes.gd")
const Keeper = preload("res://scripts/keeper.gd")


func test_preview_recreates_the_painted_view_with_visual_tiles() -> void:
	assert_true(ResourceLoader.exists(PREVIEW_PATH), "a playable tiled village preview exists")
	if not ResourceLoader.exists(PREVIEW_PATH):
		return
	var preview := (load(PREVIEW_PATH) as PackedScene).instantiate()
	var ground: TileMapLayer = preview.get_node("VillageGround")
	assert_false(preview.get_node("Background").visible, "the preview shows the tile artwork")
	assert_eq(ground.get_used_rect(), Rect2i(0, 0, 64, 24), "the tiles cover the original painted extent")
	assert_eq(ground.get_used_cells().size(), 64 * 24, "every cell in the painted extent has ground")
	assert_false(ground.collision_enabled, "the visual tiles add no collision")
	assert_eq(ground.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "the artwork stays nearest-neighbour")
	var bridge_cell := ground.local_to_map(Vector2(454, 362))
	assert_eq(ground.get_cell_atlas_coords(bridge_cell).y, 10, "the forest approach is visibly on timber decking")
	var creek_cell := ground.local_to_map(Vector2(380, 376))
	assert_eq(ground.get_cell_atlas_coords(creek_cell).y, 9, "the bridge has creek tiles beside it")
	for label in ["West", "Center", "East"]:
		var door: Node2D = preview.get_node("HouseDoor" + label)
		var cottage: Sprite2D = preview.get_node("Scenery/" + label + "Cottage/Picture")
		assert_eq(cottage.get_parent().position.x, door.position.x, label + " cottage art lines up with the entrance")
	preview.free()


func test_preview_limits_collision_edits_to_the_reviewed_areas() -> void:
	assert_true(ResourceLoader.exists(PREVIEW_PATH), "the village preview can be loaded")
	if not ResourceLoader.exists(PREVIEW_PATH):
		return
	var original := ORIGINAL.instantiate()
	var preview := (load(PREVIEW_PATH) as PackedScene).instantiate()
	var original_layer: TileMapLayer = original.get_node("CollisionTiles")
	var preview_layer: TileMapLayer = preview.get_node("CollisionTiles")
	assert_eq(preview_layer.position, original_layer.position, "collision paint keeps its origin")
	assert_true(preview_layer.collision_enabled, "the painted solids are active in the preview")
	var expected: Array[Vector2i] = []
	for y in range(8, 13):
		for x in range(23, 27):
			expected.append(Vector2i(x, y))
	for y in range(10, 15):
		for x in range(55, 57):
			expected.append(Vector2i(x, y))
	for x in range(52, 56):
		expected.append(Vector2i(x, 16))
	for y in range(11, 15):
		expected.append(Vector2i(2, y))
		expected.append(Vector2i(6, y))
	for y in range(12, 15):
		expected.append(Vector2i(7, y))
		expected.append(Vector2i(8, y))
	for y in range(15, 19):
		expected.append(Vector2i(6, y))
	for y in range(10, 12):
		for x in [31, 32, 33, 34, 36, 37]:
			expected.append(Vector2i(x, y))
	for x in range(33, 36):
		expected.append(Vector2i(x, 12))
	var changed: Array[Vector2i] = []
	var cells := original_layer.get_used_cells()
	for cell in preview_layer.get_used_cells():
		if original_layer.get_cell_source_id(cell) < 0:
			cells.append(cell)
	for cell in cells:
		if _stamp(preview_layer, cell) != _stamp(original_layer, cell):
			changed.append(cell)
	expected.sort()
	changed.sort()
	assert_eq(changed, expected, "only the well, east path, west stairs, and work yard are repainted")
	var old_solid := original_layer.tile_set.get_source(0) as TileSetAtlasSource
	var new_solid := preview_layer.tile_set.get_source(0) as TileSetAtlasSource
	assert_eq(new_solid.texture, old_solid.texture, "the preview uses the same collision stamp")
	assert_eq(new_solid.get_tile_data(Vector2i.ZERO, 0).get_collision_polygon_points(0, 0),
		old_solid.get_tile_data(Vector2i.ZERO, 0).get_collision_polygon_points(0, 0), "the original full stamp keeps its shape")
	assert_eq(preview.collider_rects(), original.collider_rects(), "the map edge walls match")
	for name in Routes.LINKS["village"]:
		var original_area: Area2D = original.get_node(name)
		var preview_area: Area2D = preview.get_node(name)
		var original_shape: CollisionShape2D = original_area.get_node("CollisionShape2D")
		var preview_shape: CollisionShape2D = preview_area.get_node("CollisionShape2D")
		assert_eq(preview_area.position + preview_shape.position, original_area.position + original_shape.position, str(name) + " keeps its location")
		assert_eq(preview_shape.shape.get_rect(), original_shape.shape.get_rect(), str(name) + " keeps its size")
		assert_true(preview_area.get_node("Visible").visible, str(name) + " remains marked in play")
	preview.free()
	original.free()


func test_leaf_can_walk_around_the_well_and_still_meets_its_base() -> void:
	var preview := await in_tree(load(PREVIEW_PATH))
	var player: CharacterBody2D = preview.get_node("Player")
	await _walk(player, Vector2(346, 194), Vector2.RIGHT, 28)
	assert_almost_eq(player.position.x, 384.0, "the west approach reaches the well's base", 0.3)
	await _walk(player, Vector2(452, 194), Vector2.LEFT, 27)
	assert_almost_eq(player.position.x, 420.0, "the east approach reaches the well's base", 0.3)
	await _walk(player, Vector2(402, 234), Vector2.UP, 26)
	assert_almost_eq(player.position.y, 208.0, "Leaf stops against the front of the well", 0.3)
	await _walk(player, Vector2(402, 154), Vector2.DOWN, 25)
	assert_almost_eq(player.position.y, 184.0, "Leaf stops against the back of the well", 0.3)
	await _walk(player, Vector2(346, 176), Vector2.RIGHT, 50)
	assert_true(player.position.x > 438.0, "Leaf can walk behind the well roof")
	preview.queue_free()


func test_leaf_can_use_the_east_path_before_meeting_the_tree_line() -> void:
	var preview := await in_tree(load(PREVIEW_PATH))
	var player: CharacterBody2D = preview.get_node("Player")
	await _walk(player, Vector2(856, 218), Vector2.RIGHT, 31)
	assert_almost_eq(player.position.x, 906.0, "Leaf can cross the visible dirt up to the tree line", 0.3)
	await _walk(player, Vector2(900, 183), Vector2.DOWN, 32)
	assert_true(player.position.y > 242.0, "Leaf can follow the outside of the bend")
	await _walk(player, Vector2(850, 235), Vector2.DOWN, 29)
	assert_almost_eq(player.position.y, 272.0, "the south edge of the east path is walkable up to the grass", 0.3)
	preview.queue_free()


func test_west_stairs_are_one_flight_with_walkable_approaches() -> void:
	var preview := await in_tree(load(PREVIEW_PATH))
	var stairs := preview.get_node_or_null("Scenery/WestStairs/Picture") as Sprite2D
	assert_true(stairs != null, "the west path has one connected stair picture")
	if stairs != null:
		assert_eq(stairs.texture.get_size(), Vector2(60, 60), "one stair flight spans the whole west path")
	var player: CharacterBody2D = preview.get_node("Player")
	await _walk(player, Vector2(73, 170), Vector2.DOWN, 45)
	assert_true(player.position.y >= 252.0, "Leaf walks down the center of the stairs")
	await _walk(player, player.position, Vector2.UP, 45)
	assert_true(player.position.y <= 174.0, "Leaf can walk back up the stairs")
	await _walk(player, Vector2(133, 181), Vector2.DOWN, 18)
	assert_true(player.position.y >= 214.0, "the grass beside the east stair rail is walkable")
	if player.position.y >= 214.0:
		await _walk(player, player.position, Vector2.LEFT, 23)
		assert_almost_eq(player.position.x, 108.0, "the east rail still stops Leaf at its edge", 0.3)
	await _walk(player, Vector2(73, 214), Vector2.LEFT, 20)
	assert_almost_eq(player.position.x, 54.0, "the west rail still stops Leaf", 0.3)
	await _walk(player, Vector2(78, 252), Vector2.RIGHT, 22)
	assert_almost_eq(player.position.x, 106.0, "the lower landing reaches further than the rail", 0.3)
	preview.queue_free()


func test_the_work_yard_blocks_only_at_the_bench_logs_and_crate() -> void:
	var preview := await in_tree(load(PREVIEW_PATH))
	var bench: Sprite2D = preview.get_node("Scenery/SawBench/Picture")
	var image := bench.texture.get_image()
	assert_eq(image.get_used_rect(), Rect2i(0, 0, 30, 19), "the bench atlas crop contains one intact piece")
	var empty_columns := 0
	for x in image.get_width():
		var strip := image.get_region(Rect2i(x, 0, 1, image.get_height()))
		if strip.is_invisible():
			empty_columns += 1
	assert_eq(empty_columns, 0, "no disconnected plank strip sits beside the bench")
	var yard_logs: Sprite2D = preview.get_node("Scenery/WorkbenchLogs/Picture")
	var cottage_logs: Sprite2D = preview.get_node("Scenery/EastLogs/Picture")
	assert_eq(yard_logs.texture.get_size(), Vector2(16, 15), "the grass patch has one small log pile")
	assert_eq(cottage_logs.texture.get_size(), Vector2(31, 19), "the east cottage keeps its larger log rack")
	var player: CharacterBody2D = preview.get_node("Player")
	await _walk(player, Vector2(478, 181), Vector2.RIGHT, 27)
	assert_almost_eq(player.position.x, 506.0, "the bench stops Leaf at its legs", 0.3)
	await _walk(player, Vector2(480, 170), Vector2.RIGHT, 48)
	assert_true(player.position.x >= 574.0, "Leaf can walk behind the bench across the grass")
	await _walk(player, Vector2(484, 205), Vector2.RIGHT, 36)
	assert_almost_eq(player.position.x, 535.0, "Leaf reaches the log pile before stopping", 0.3)
	await _walk(player, Vector2(590, 225), Vector2.UP, 25)
	assert_almost_eq(player.position.y, 206.0, "the crate still stops Leaf at its front edge", 0.3)
	preview.queue_free()


func test_leaf_can_reach_all_five_preview_destinations() -> void:
	assert_true(ResourceLoader.exists(PREVIEW_PATH), "the village preview has playable routes")
	if not ResourceLoader.exists(PREVIEW_PATH):
		return
	Keeper.reset()
	Keeper.east_door_open = true
	Keeper.center_door_open = true
	var packed := load(PREVIEW_PATH) as PackedScene
	var preview := await in_tree(packed)
	await physics_frames()
	var route_test := Routes.new()
	var reached := route_test._reachable(preview, route_test._exits(preview))
	preview.free()
	for name in Routes.LINKS["village"]:
		assert_true(reached.has(name), str(name) + " has an approach from the normal arrival")
		if reached.has(name):
			await route_test._walk_last_step(packed, reached[name], Routes.LINKS["village"][name], str(name))
	assert_eq(route_test.failures, [], "door and exit transitions arrive without collision recovery")
	Keeper.reset()


func test_the_shared_west_crate_leaves_the_cottage_approach_open() -> void:
	var packed := load(PREVIEW_PATH) as PackedScene
	var route_test := Routes.new()
	await route_test._walk_last_step(packed, [Vector2(216, 170), Vector2.LEFT], "house_west_interior", "west cottage approach beside the crate")
	assert_eq(route_test.failures, [], "the crate leaves the original approach and return clear")


func test_the_bridge_allows_crossing_and_stops_steps_into_the_creek() -> void:
	var packed := load(PREVIEW_PATH) as PackedScene
	var preview := await in_tree(packed)
	var player: CharacterBody2D = preview.get_node("Player")
	await _walk(player, Vector2(440, 253), Vector2.DOWN, 17)
	await _walk(player, player.position, Vector2(1, 1), 11)
	await _walk(player, player.position, Vector2.DOWN, 24)
	assert_almost_eq(player.position.x, 456.0, "Leaf reaches the center of the deck from the fence gap", 2.1)
	assert_true(player.position.y >= 344.0 and player.position.y <= 356.0, "Leaf walks from the approach onto the deck")
	await _walk(player, Vector2(454, 350), Vector2.RIGHT, 30)
	assert_almost_eq(player.position.x, 490.0, "the east side stops Leaf from stepping into the creek", 0.3)
	await _walk(player, Vector2(454, 350), Vector2.LEFT, 30)
	assert_almost_eq(player.position.x, 422.0, "the west side stops Leaf from stepping into the creek", 0.3)
	await _walk(player, Vector2(454, 362), Vector2.UP, 22)
	assert_true(player.position.y < 324.0, "Leaf can walk back from the deck to the path")
	assert_false(preview._leaving, "moving across the bridge above the gold marker stays in the village")
	preview.queue_free()


func test_the_dirt_path_meets_the_center_of_the_bridge() -> void:
	var preview := (load(PREVIEW_PATH) as PackedScene).instantiate()
	var ground: TileMapLayer = preview.get_node("VillageGround")
	var source := ground.tile_set.get_source(0) as TileSetAtlasSource
	var atlas := source.texture.get_image()
	# Read the actual dirt pixels because the tiles at the bridge entrance also contain wood.
	var fence_gap := _dirt_span(ground, atlas, 286)
	assert_almost_eq(float(fence_gap.x + fence_gap.y) / 2.0, 440.0, "the path still goes through the fence gap", 1.0)
	var bend := _dirt_span(ground, atlas, 296)
	assert_true(bend.y - bend.x >= 36, "the dirt stays connected as the path shifts toward the bridge")
	assert_almost_eq(float(bend.x + bend.y) / 2.0, 449.0, "the turn starts just past the fence", 1.0)
	for y in [304, 319, 320, 327]:
		var span := _dirt_span(ground, atlas, y)
		assert_true(span.y - span.x >= 36, "a broad strip of dirt reaches the bridge at y %d" % y)
		assert_almost_eq(float(span.x + span.y) / 2.0, 456.0, "the dirt is centered between the bridge rails at y %d" % y, 1.0)
	preview.free()


func test_the_preview_cottages_still_require_their_repairs() -> void:
	Keeper.reset()
	var preview := await in_tree(load(PREVIEW_PATH))
	var player: CharacterBody2D = preview.get_node("Player")
	await _walk(player, Vector2(808, 170), Vector2.RIGHT, 6)
	assert_false(preview._leaving, "walking up to the locked east cottage does not enter")
	assert_eq(preview.action_prompt(), "The wood hammer is in the west cottage.", "the east door requires the wood hammer")
	Keeper.has_wood_hammer = true
	Keeper.boards = 8
	assert_eq(preview.action_prompt(), "Need 9 boards from the yard trees.", "the east door shows the missing boards")
	await _use()
	assert_false(Keeper.east_door_open, "eight boards leave the east door locked")
	Keeper.boards = 10
	await _use()
	await _use()
	assert_true(Keeper.east_door_open, "the east repair opens the door")
	assert_eq(Keeper.boards, 1, "the east door spends nine boards once")

	await _walk(player, Vector2(560, 138), Vector2.UP, 6)
	assert_false(preview._leaving, "walking up to the locked center cottage does not enter")
	assert_eq(preview.action_prompt(), "Need the stone from the clearing.", "the center door requires the clearing stone")
	await _use()
	assert_false(Keeper.center_door_open, "the hammer by itself leaves the center door locked")
	Keeper.has_building_stone = true
	await _use()
	assert_true(Keeper.center_door_open, "the center repair opens the door")
	assert_false(Keeper.has_building_stone, "the center door consumes the clearing stone")
	Keeper.has_building_stone = true
	await _use()
	assert_true(Keeper.has_building_stone, "using the already-open center door spends no more stone")
	preview.queue_free()
	Keeper.reset()


func _walk(player: CharacterBody2D, start: Vector2, direction: Vector2, frames: int) -> void:
	player.position = start
	InputSource.set_touch_vector(direction)
	await physics_frames(frames)
	InputSource.set_touch_vector(Vector2.ZERO)


func _stamp(layer: TileMapLayer, cell: Vector2i) -> Array:
	return [layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell)]


func _dirt_span(ground: TileMapLayer, atlas: Image, y: int) -> Vector2i:
	var span := Vector2i(496, 416)
	for x in range(416, 496):
		var point := Vector2i(x, y)
		var cell := ground.local_to_map(Vector2(point))
		var local_pixel := point - Vector2i(ground.map_to_local(cell)) + Vector2i(8, 8)
		var color := atlas.get_pixelv(ground.get_cell_atlas_coords(cell) * 16 + local_pixel)
		if color.r > color.g:
			span.x = mini(span.x, x)
			span.y = maxi(span.y, x + 1)
	return span


func _use() -> void:
	InputSource.set_touch_attack(true)
	await tree().process_frame
	await tree().process_frame
	InputSource.set_touch_attack(false)
