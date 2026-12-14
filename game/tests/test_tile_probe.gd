extends "res://tests/case.gd"

const GroundPatch = preload("res://scripts/ground_patch.gd")
const PlayerScript = preload("res://scripts/player.gd")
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
	for path_name in ["PathNorth", "PathBend", "PathEast", "PathSouth"]:
		var path := scene.get_node(path_name) as ColorRect
		assert_true(path.material != null, path_name + " still uses the dirt fill")
		var path_rect := Rect2(path.global_position, path.size)
		assert_false(path_rect.intersects(cover, true), "the patch stays off " + path_name)
	var exit_shape: CollisionShape2D = scene.get_node("NorthExitTrigger/CollisionShape2D")
	var exit_rect: Rect2 = exit_shape.global_transform * (exit_shape.shape as RectangleShape2D).get_rect()
	assert_false(exit_rect.intersects(cover, true), "the patch stays off the north return")
	assert_true(scene.get_node_or_null("FlowerA") != null, "the meadow still has wildflowers")
	var flower := scene.get_node("FlowerB")
	var swatch: ColorRect = flower.get_node_or_null("Picture") as ColorRect
	if swatch == null and flower is ColorRect:
		swatch = flower
	assert_true(swatch != null, "the gold flower beside the patch is still a picture")
	if swatch != null:
		assert_eq(_rgb(swatch.color), Vector3i(224, 195, 106), "the gold flower beside the patch is unchanged")
		var flower_rect := Rect2(swatch.global_position, swatch.size)
		assert_false(flower_rect.intersects(cover, true), "the gold flower stays off the patch")
	var field: ColorRect = scene.get_node("Ground")
	assert_true(field.material != null, "the meadow grass fill stays a shader rectangle")
	assert_eq(_rgb(field.color), Vector3i(124, 184, 106), "the meadow field colour is unchanged")

	await _walk_the_patch(player, map)
	assert_false(scene._leaving, "standing at the patch does not leave the meadow")
	player.position = scene.get_node("NorthExitTrigger").position
	await physics_frames(2)
	assert_true(scene._leaving, "the north return still leaves for the forest")
	PlayerScript.carried_facing = Vector2.ZERO
	InputSource.set_touch_vector(Vector2.ZERO)
	scene.queue_free()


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
