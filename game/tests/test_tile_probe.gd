extends "res://tests/case.gd"

const GroundPatch = preload("res://scripts/ground_patch.gd")
const PlayerScript = preload("res://scripts/player.gd")
const Forest = preload("res://scripts/forest.gd")
const PATCH_GRASS := Vector2i(8, 3)
const PATCH_STONES := 8

## Two Pixel Tales cells. Grass is column 4, row 0 of
## Blob tiles/ground/ground textures.png. Stone brick is column 1, row 3.
## The patch is eight grass cells by three, with eight stone cells along
## the south edge. The meadow lays that patch on open grass, off the dirt
## path and off the north return.


func test_the_atlas_keeps_the_grass_and_stone_texels() -> void:
	var texture: Texture2D = load("res://assets/sprites/ground/patch_atlas.png")
	var image := texture.get_image()
	assert_eq(image.get_width(), 32, "the atlas is two 16px cells")
	assert_eq(image.get_height(), 16, "each cell is 16px tall")
	assert_eq(_rgb(image.get_pixel(0, 0)), Vector3i(73, 133, 26), "grass base texel")
	assert_eq(_rgb(image.get_pixel(10, 3)), Vector3i(144, 175, 52), "grass tuft texel")
	assert_eq(_rgb(image.get_pixel(16, 0)), Vector3i(101, 78, 66), "stone dark texel")
	assert_eq(_rgb(image.get_pixel(20, 0)), Vector3i(122, 114, 91), "stone light texel")
	assert_true(_rgb(image.get_pixel(0, 0)) != _rgb(image.get_pixel(10, 3)), "the grass cell is not one flat colour")


func test_grass_can_be_walked_and_the_stone_edge_stops_his_feet() -> void:
	var scene = await in_tree(load("res://tests/fixtures/tile_probe.tscn"))
	var map: TileMapLayer = scene.get_node("Tiles")
	assert_eq(map.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "the tiles stay nearest-neighbour")
	if not _expect_patch(map):
		scene.queue_free()
		return
	await physics_frames(2)
	var grass: Rect2 = scene.cell_rect(Vector2i(0, 0))
	assert_almost_eq(grass.position.x, 176.0, "the grass cell starts where the map places it")
	assert_almost_eq(grass.position.y, 168.0, "the grass cell keeps the fixture row")
	var player: CharacterBody2D = scene.get_node("Player")
	await _walk_the_patch(player, map)
	var old: ColorRect = scene.get_node("OldPatch")
	assert_eq(_rgb(old.color), Vector3i(196, 165, 116), "the flat dirt rectangle beside the tiles is unchanged")
	assert_almost_eq(old.size.x, 32.0, "the unreplaced rectangle stays 32px wide")
	var ground: ColorRect = scene.get_node("Ground")
	assert_eq(_rgb(ground.color), Vector3i(124, 184, 106), "the field fill behind the tiles stays the flat grass colour")
	scene.queue_free()


func test_the_meadow_patch_is_walkable_grass_with_a_stone_edge() -> void:
	InputSource.set_touch_vector(Vector2.ZERO)
	var scene = await in_tree(load("res://scenes/meadow.tscn"))
	var map := scene.get_node_or_null("Patch") as TileMapLayer
	assert_true(map != null, "the meadow has a patch of tiles")
	if map == null:
		scene.queue_free()
		return
	assert_eq(map.z_index, -1, "the patch draws with the ground, behind Leaf")
	assert_eq(map.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "the meadow tiles stay nearest-neighbour")
	if not _expect_patch(map):
		scene.queue_free()
		return

	await physics_frames(2)
	var grass: Rect2 = GroundPatch.cell_rect(map, Vector2i(0, 0))
	var stone: Rect2 = GroundPatch.cell_rect(map, Vector2i(0, 3))
	assert_almost_eq(grass.position.x, 200.0, "the grass cell starts on open meadow")
	assert_almost_eq(grass.position.y, 248.0, "the grass cell sits below the flowers")
	assert_almost_eq(stone.position.x, 200.0, "the stone edge starts under the grass")
	assert_almost_eq(stone.position.y, 296.0, "the stone edge sits on the south side")
	var cover := Rect2(grass.position, Vector2(128, 64))
	var player: CharacterBody2D = scene.get_node("Player")
	assert_false(cover.has_point(player.position), "he does not begin on the patch")
	assert_true(player.test_move(Transform2D(0, Vector2(24, 180)), Vector2(-20, 0)), "the meadow's left wall still blocks")
	var field := scene.get_node_or_null("MeadowTiles") as TileMapLayer
	if field != null:
		var road_overlaps_patch := false
		for cell in field.get_used_cells():
			if _is_road(field, cell) and GroundPatch.cell_rect(field, cell).intersects(cover):
				road_overlaps_patch = true
		assert_false(road_overlaps_patch, "the stone edge stays off the walking path")
	var exit_shape: CollisionShape2D = scene.get_node("NorthExitTrigger/CollisionShape2D")
	var exit_rect: Rect2 = exit_shape.global_transform * (exit_shape.shape as RectangleShape2D).get_rect()
	assert_false(exit_rect.intersects(cover, true), "the patch stays off the north return")
	await _walk_the_patch(player, map)
	assert_false(scene._leaving, "standing at the patch does not leave the meadow")
	player.position = scene.get_node("NorthExitTrigger").position
	await physics_frames(2)
	assert_true(scene._leaving, "the north return still leaves for the forest")
	Forest.return_spawn = Vector2.ZERO
	PlayerScript.carried_facing = Vector2.ZERO
	InputSource.set_touch_vector(Vector2.ZERO)
	scene.queue_free()


func test_pixel_tales_covers_the_meadow_and_connects_the_path_bends() -> void:
	var scene := (load("res://scenes/meadow.tscn") as PackedScene).instantiate()
	var field := scene.get_node_or_null("MeadowTiles") as TileMapLayer
	assert_true(field != null, "the meadow uses Pixel Tales tiles across the scene")
	if field != null:
		assert_eq(field.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "the meadow tiles stay crisp")
		assert_false(field.collision_enabled, "grass, flowers, and dirt do not stop Leaf")
		var size: Vector2 = scene.get_meta("area_size")
		assert_eq(size, Vector2(960, 360), "the full meadow keeps its size")
		var uncovered := 0
		for y in range(0, int(size.y), 8):
			for x in range(0, int(size.x), 8):
				if field.get_cell_tile_data(field.local_to_map(Vector2(x, y) - field.position)) == null:
					uncovered += 1
		assert_eq(uncovered, 0, "grass and dirt cover the entire meadow")
		for position in [Vector2(460, 46), Vector2(388, 132), Vector2(551, 150), Vector2(660, 196), Vector2(681, 280)]:
			assert_true(_is_road(field, field.local_to_map(position - field.position)), "the path reaches %s" % position)
		assert_eq(field.get_cell_atlas_coords(field.local_to_map(Vector2(244, 204) - field.position)).y, 4,
			"the gold wildflowers still grow north of the stone edge")
	scene.free()


func test_leaf_can_thread_the_trees_and_walk_around_the_stone_edge() -> void:
	var scene = await in_tree(load("res://scenes/meadow.tscn"))
	var player: CharacterBody2D = scene.get_node("Player")
	await _walk(player, Vector2(256, 226), Vector2.DOWN, 32)
	assert_almost_eq(player.position.y, 263.0, "a glancing approach stops at the tree trunk", 0.3)
	await _walk(player, Vector2(263, 226), Vector2.DOWN, 30)
	assert_true(player.position.y > 282.0 and player.position.y < 291.0, "Leaf fits between the two trunks")
	await _walk(player, player.position, Vector2.DOWN, 25)
	assert_almost_eq(player.position.y, 296.0, "the stones stop Leaf at the end of the gap", 0.3)
	await _walk(player, Vector2(263, 287), Vector2.RIGHT, 43)
	assert_true(player.position.x > 340.0, "he can walk between the trunks and stones and clear the end")
	await _walk(player, player.position, Vector2.DOWN, 25)
	assert_true(player.position.y > 326.0, "he can walk around the end of the stones")
	await _walk(player, Vector2(213, 254), Vector2.RIGHT, 50)
	assert_true(player.position.x > 308.0, "he can walk behind both crowns")
	PlayerScript.carried_facing = Vector2.ZERO
	scene.queue_free()


func test_leaf_can_follow_the_meadow_bends_and_return_to_the_forest() -> void:
	var scene = await in_tree(load("res://scenes/meadow.tscn"))
	var player: CharacterBody2D = scene.get_node("Player")
	assert_eq(player.position, Vector2(460, 46), "the meadow arrival stays on the north path")
	await _walk(player, player.position, Vector2.DOWN, 45)
	await _walk(player, player.position, Vector2.RIGHT, 55)
	await _walk(player, player.position, Vector2.DOWN, 25)
	await _walk(player, player.position, Vector2.RIGHT, 55)
	await _walk(player, player.position, Vector2.DOWN, 44)
	assert_true(player.position.x >= 675.0 and player.position.y >= 265.0, "the winding path reaches the lower clearing")
	await _walk(player, player.position, Vector2.UP, 44)
	await _walk(player, player.position, Vector2.LEFT, 55)
	await _walk(player, player.position, Vector2.UP, 25)
	await _walk(player, player.position, Vector2.LEFT, 55)
	await _walk(player, player.position, Vector2.UP, 60)
	assert_true(scene._leaving, "walking back up the bends reaches the forest exit")
	assert_eq(Forest.return_spawn, Forest.MEADOW_RETURN, "the exit sends Leaf back to the forest's meadow path")
	Forest.return_spawn = Vector2.ZERO
	PlayerScript.carried_facing = Vector2.ZERO
	scene.queue_free()


func _is_road(field: TileMapLayer, cell: Vector2i) -> bool:
	return field.get_cell_atlas_coords(cell).y >= 5


func _walk(player: CharacterBody2D, start: Vector2, direction: Vector2, frames: int) -> void:
	player.position = start
	InputSource.set_touch_vector(direction)
	await physics_frames(frames)
	InputSource.set_touch_vector(Vector2.ZERO)


func _expect_patch(map: TileMapLayer) -> bool:
	assert_eq(map.get_used_cells().size(), PATCH_GRASS.x * PATCH_GRASS.y + PATCH_STONES, "the patch is eight by three grass cells plus eight stones")
	assert_eq(map.get_cell_atlas_coords(Vector2i(7, 2)), Vector2i(0, 0), "the grass covers eight cells by three")
	assert_eq(map.get_cell_atlas_coords(Vector2i(7, 3)), Vector2i(1, 0), "a stone edge runs under the grass")
	assert_eq(map.get_cell_atlas_coords(Vector2i(8, 0)), Vector2i(-1, -1), "the cell beside the patch stays empty")
	assert_eq(map.get_cell_atlas_coords(Vector2i(0, 4)), Vector2i(-1, -1), "the cell below the stone edge stays empty")
	var grass_data := map.get_cell_tile_data(Vector2i(0, 0))
	if grass_data == null:
		assert_true(false, "the first grass cell has tile data")
		return false
	assert_eq(grass_data.get_collision_polygons_count(0), 0, "grass has no collision polygon")
	var ready := true
	for x in PATCH_STONES:
		var data := map.get_cell_tile_data(Vector2i(x, PATCH_GRASS.y))
		var polygons := 0
		if data != null:
			polygons = data.get_collision_polygons_count(0)
		assert_eq(polygons, 1, "stone cell %d has one collision polygon" % x)
		if polygons != 1:
			ready = false
			continue
		var points: PackedVector2Array = data.get_collision_polygon_points(0, 0)
		var bounds := Rect2(points[0], Vector2.ZERO)
		for point in points:
			bounds = bounds.expand(point)
		assert_almost_eq(bounds.size.x, 16.0, "stone cell %d is one cell wide" % x)
		assert_almost_eq(bounds.size.y, 16.0, "stone cell %d is one cell tall" % x)
	return ready


func _walk_the_patch(player: CharacterBody2D, map: TileMapLayer) -> void:
	var grass: Rect2 = GroundPatch.cell_rect(map, Vector2i(0, 0))
	var beside: Rect2 = GroundPatch.cell_rect(map, Vector2i(8, 0))
	var stone: Rect2 = GroundPatch.cell_rect(map, Vector2i(0, 3))
	var last: Rect2 = GroundPatch.cell_rect(map, Vector2i(7, 3))
	assert_false(_feet_overlap(player, grass.get_center()), "feet standing on the grass are free")
	assert_false(_feet_overlap(player, beside.get_center()), "the empty cell beside the patch does not block")
	assert_true(_feet_overlap(player, stone.get_center()), "feet on the first stone overlap a solid")
	assert_true(_feet_overlap(player, last.get_center()), "feet on the last stone overlap a solid")

	player.position = Vector2(grass.position.x - 10.0, grass.position.y + 8.0)
	InputSource.set_touch_vector(Vector2.RIGHT)
	await physics_frames(40)
	InputSource.set_touch_vector(Vector2.ZERO)
	var crossed := player.position
	assert_true(crossed.x > grass.position.x + 48.0, "he walks across three grass cells")
	assert_true(crossed.x + 6.0 < grass.position.x + 128.0, "the grass walk stays on the patch")
	assert_false(_feet_overlap(player, crossed + Vector2(0, -4)), "the grass seams stay open")

	await _stop_against(player, Vector2(stone.position.x - 10.0, stone.position.y + 8.0), Vector2.RIGHT)
	var feet_right := player.position.x + 6.0
	assert_true(feet_right > stone.position.x - 1.0, "his feet meet the left end of the edge")
	assert_true(feet_right < stone.position.x + 0.25, "his feet stay outside the left end")

	await _stop_against(player, Vector2(last.end.x + 10.0, last.position.y + 8.0), Vector2.LEFT)
	var feet_left := player.position.x - 6.0
	assert_true(feet_left < last.end.x + 1.0, "his feet meet the right end of the edge")
	assert_true(feet_left > last.end.x - 0.25, "his feet stay outside the right end")

	var seam := stone.position.x + 16.0
	await _stop_against(player, Vector2(seam, stone.position.y - 12.0), Vector2.DOWN)
	assert_true(player.position.y > stone.position.y - 1.0, "his feet meet the stone along the seam")
	assert_true(player.position.y < stone.position.y + 0.25, "his feet stay above the seam")

	player.position = Vector2(stone.position.x - 14.0, stone.position.y - 20.0)
	var diagonal := Vector2(1, 1).normalized()
	InputSource.set_touch_vector(diagonal)
	var entered := false
	var blocked_on_diagonal := false
	var shape_node: CollisionShape2D = player.get_node("CollisionShape2D")
	for _step in 24:
		await physics_frames(1)
		var feet_center: Vector2 = player.position + shape_node.position
		var feet := Rect2(feet_center - Vector2(6, 4), Vector2(12, 8))
		var overlap := feet.intersection(stone)
		if overlap.size.x >= 1.0 and overlap.size.y >= 1.0:
			entered = true
		if player.test_move(player.global_transform, diagonal * 8.0):
			blocked_on_diagonal = true
	InputSource.set_touch_vector(Vector2.ZERO)
	assert_false(entered, "a diagonal approach does not put his feet inside the stone at " + str(player.position))
	assert_true(blocked_on_diagonal, "the stone blocks the diagonal step, ended at " + str(player.position))


func _stop_against(player: CharacterBody2D, start: Vector2, direction: Vector2) -> void:
	player.position = start
	InputSource.set_touch_vector(direction)
	await physics_frames(45)
	var stopped := player.position
	await physics_frames(20)
	InputSource.set_touch_vector(Vector2.ZERO)
	assert_almost_eq(player.position.x, stopped.x, "pushing again does not move him through", 0.05)
	assert_almost_eq(player.position.y, stopped.y, "pushing again does not move him through", 0.05)


func _feet_overlap(player: CharacterBody2D, at: Vector2) -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = player.get_node("CollisionShape2D").shape
	params.transform = Transform2D(0, at)
	params.collision_mask = 1
	var space := player.get_world_2d().direct_space_state
	return not space.intersect_shape(params, 1).is_empty()


func _rgb(color: Color) -> Vector3i:
	return Vector3i(roundi(color.r * 255.0), roundi(color.g * 255.0), roundi(color.b * 255.0))
