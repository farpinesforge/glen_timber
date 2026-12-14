extends "res://tests/case.gd"

const Keeper = preload("res://scripts/keeper.gd")
const Chapel = preload("res://scripts/chapel_interior.gd")
const PlayerScript = preload("res://scripts/player.gd")
const GARDEN := preload("res://scenes/chapel_garden.tscn")


func test_pixel_tales_atlas_keeps_its_grass_brick_and_water_pixels() -> void:
	var tile_set: TileSet = load("res://assets/sprites/ground/chapel_garden_tileset.tres")
	var atlas := tile_set.get_source(0) as TileSetAtlasSource
	var image := atlas.texture.get_image()
	assert_eq(image.get_pixel(0, 0).to_html(), "49851aff", "Pixel Tales grass base")
	assert_eq(image.get_pixel(10, 3).to_html(), "90af34ff", "Pixel Tales grass blade")
	assert_eq(image.get_pixel(48, 0).to_html(), "654e42ff", "Pixel Tales basin brick")
	assert_eq(image.get_pixel(24, 40).to_html(), "50b1e6ff", "Pixel Tales pool water")


func test_pixel_tales_tiles_cover_the_entire_garden() -> void:
	var garden := GARDEN.instantiate()
	var tiles := garden.get_node_or_null("GardenTiles") as TileMapLayer
	assert_true(tiles != null, "the garden ground and basin use Pixel Tales tiles")
	if tiles != null:
		assert_eq(tiles.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "tiles stay crisp")
		assert_true(tiles.z_index < 0, "the ground draws behind Leaf")
		assert_true(tiles.collision_enabled, "the pond tiles own their collision")
		var size: Vector2 = garden.get_meta("area_size")
		var uncovered := 0
		for y in range(0, int(size.y), 8):
			for x in range(0, int(size.x), 8):
				var cell := tiles.local_to_map(Vector2(x, y) - tiles.position)
				if tiles.get_cell_tile_data(cell) == null:
					uncovered += 1
		assert_eq(uncovered, 0, "the ground covers every part of the 640×360 view")
		assert_eq(_atlas_at(tiles, Vector2(320, 125)), Vector2i(3, 0), "stone rims the basin")
		assert_eq(_atlas_at(tiles, Vector2(260, 140)), Vector2i(0, 1), "the water starts with a top-left corner")
		assert_eq(_atlas_at(tiles, Vector2(320, 172)), Vector2i(1, 2), "water fills the center")
		assert_eq(_atlas_at(tiles, Vector2(380, 196)), Vector2i(2, 3), "the water ends with a bottom-right corner")
		assert_eq(_atlas_at(tiles, Vector2(320, 280)), Vector2i(3, 6), "Leaf enters on the dirt path")
		assert_eq(_atlas_at(tiles, Vector2(120, 160)), Vector2i(0, 4), "wildflowers grow beside the path")
	garden.free()


func test_the_pond_stops_leaf_from_each_bank() -> void:
	var garden := await in_tree(GARDEN)
	var player: CharacterBody2D = garden.get_node("Player")
	# The middle of each bank is a seam between two water tiles.
	await _walk(player, Vector2(320, 248), Vector2.UP, 50)
	assert_almost_eq(player.position.y, 205.0, "the south bank stops his feet at the water", 0.3)
	await _walk(player, Vector2(320, 96), Vector2.DOWN, 50)
	assert_almost_eq(player.position.y, 139.0, "the north bank stops his feet at the water", 0.3)
	await _walk(player, Vector2(215, 168), Vector2.RIGHT, 50)
	assert_almost_eq(player.position.x, 253.0, "the west bank stops his feet at the water", 0.3)
	await _walk(player, Vector2(425, 168), Vector2.LEFT, 50)
	assert_almost_eq(player.position.x, 387.0, "the east bank stops his feet at the water", 0.3)
	await _walk(player, Vector2(225, 125), Vector2(1, 1).normalized(), 45)
	assert_true(player.position.y > 144.0, "Leaf slides south past the corner")
	assert_true(player.position.x < 253.3, "the northwest corner does not let him into the pond")
	PlayerScript.carried_facing = Vector2.ZERO
	garden.queue_free()


func test_a_tree_blocks_at_its_trunk_and_leaf_can_walk_behind_the_crown() -> void:
	var garden := await in_tree(GARDEN)
	var player: CharacterBody2D = garden.get_node("Player")
	await _walk(player, Vector2(132, 184), Vector2.UP, 38)
	assert_almost_eq(player.position.y, 147.0, "his feet stop at the flowering tree's trunk", 0.3)
	await _walk(player, Vector2(100, 112), Vector2.RIGHT, 36)
	assert_true(player.position.x > 155.0, "the crown leaves room to walk behind the tree")
	PlayerScript.carried_facing = Vector2.ZERO
	garden.queue_free()


func test_garden_trunks_stop_glancing_approaches() -> void:
	var garden := await in_tree(GARDEN)
	var player: CharacterBody2D = garden.get_node("Player")
	for tree_name in ["WestFloweringTree", "EastTallTree", "WestRoundTree", "EastFloweringTree"]:
		var trunk: Node2D = garden.get_node(tree_name)
		for offset in [-12, 12]:
			await _walk(player, trunk.position + Vector2(offset, 34), Vector2.UP, 27)
			assert_almost_eq(player.position.y, trunk.position.y + 8, "%s stops a glancing approach at x offset %d" % [tree_name, offset], 0.3)

	await _walk(player, Vector2(154, 166), Vector2(-0.45, -1).normalized(), 18)
	assert_almost_eq(player.position.y, 147.0, "a diagonal approach meets the front of the trunk", 0.3)
	assert_true(player.position.x < 145.0, "Leaf can slide along the front of the trunk")
	await _walk(player, Vector2(148, 173), Vector2.UP, 34)
	assert_true(player.position.y < 117.0, "a slightly wider approach clears the trunk under the crown")
	PlayerScript.carried_facing = Vector2.ZERO
	garden.queue_free()


func test_leaf_can_walk_the_garden_path_and_return_to_the_chapel() -> void:
	Keeper.reset()
	Keeper.chapel_restored = true
	var garden := await in_tree(GARDEN)
	var player: CharacterBody2D = garden.get_node("Player")
	assert_eq(player.position, Vector2(320, 280), "Leaf enters from the south")
	InputSource.set_touch_vector(Vector2.UP)
	await physics_frames(20)
	InputSource.set_touch_vector(Vector2.LEFT)
	await physics_frames(64)
	InputSource.set_touch_vector(Vector2.UP)
	await physics_frames(77)
	assert_true(player.position.y < 105.0, "Leaf can reach the path north of the pond")
	InputSource.set_touch_vector(Vector2.RIGHT)
	await physics_frames(126)
	assert_true(player.position.x > 437.0, "Leaf can cross the north path to the east side")
	InputSource.set_touch_vector(Vector2.DOWN)
	await physics_frames(78)
	assert_true(player.position.y > 235.0, "Leaf can walk south around the pond")
	InputSource.set_touch_vector(Vector2.LEFT)
	await physics_frames(62)
	assert_true(absf(player.position.x - 320.0) < 12.0, "the path leads back to the entrance")
	assert_false(garden._leaving, "the path stays inside the garden")
	InputSource.set_touch_vector(Vector2.DOWN)
	for _frame in 180:
		if garden._leaving:
			break
		await physics_frames()
	InputSource.set_touch_vector(Vector2.ZERO)
	assert_true(garden._leaving, "walking into the south marker returns to the chapel")
	assert_eq(Chapel.return_spawn, Chapel.GARDEN_RETURN, "the return lands inside the chapel")
	Chapel.return_spawn = Vector2.ZERO
	PlayerScript.carried_facing = Vector2.ZERO
	garden.queue_free()
	Keeper.reset()


func _atlas_at(tiles: TileMapLayer, point: Vector2) -> Vector2i:
	return tiles.get_cell_atlas_coords(tiles.local_to_map(point - tiles.position))


func _walk(player: CharacterBody2D, start: Vector2, direction: Vector2, frames: int) -> void:
	player.position = start
	InputSource.set_touch_vector(direction)
	await physics_frames(frames)
	InputSource.set_touch_vector(Vector2.ZERO)
