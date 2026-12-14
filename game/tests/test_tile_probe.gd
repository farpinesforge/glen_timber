extends "res://tests/case.gd"

const GroundPatch = preload("res://scripts/ground_patch.gd")
const PlayerScript = preload("res://scripts/player.gd")

## Two Pixel Tales cells. Grass is column 4, row 0 of
## Blob tiles/ground/ground textures.png. Stone brick is column 1, row 3.
## The fixture proves the cells alone. The meadow check places that same
## pair on open grass, off the dirt path and off the north return.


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


func test_grass_can_be_walked_and_the_stone_stops_his_feet() -> void:
	var scene = await in_tree(load("res://tests/fixtures/tile_probe.tscn"))
	var map: TileMapLayer = scene.get_node("Tiles")
	assert_eq(map.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "the tiles stay nearest-neighbour")
	assert_eq(map.get_cell_atlas_coords(Vector2i(0, 0)), Vector2i(0, 0), "the patch uses the grass cell")
	assert_eq(map.get_cell_atlas_coords(Vector2i(2, 0)), Vector2i(-1, -1), "the gap between grass and stone is empty")
	assert_eq(map.get_cell_atlas_coords(Vector2i(3, 0)), Vector2i(1, 0), "the blocker uses the stone cell")
	assert_eq(map.get_cell_tile_data(Vector2i(0, 0)).get_collision_polygons_count(0), 0, "grass has no collision polygon")
	var stone_data := map.get_cell_tile_data(Vector2i(3, 0))
	var polygons: int = stone_data.get_collision_polygons_count(0)
	assert_eq(polygons, 1, "stone has one collision polygon")
	if polygons != 1:
		scene.queue_free()
		return
	var points: PackedVector2Array = stone_data.get_collision_polygon_points(0, 0)
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	assert_almost_eq(bounds.size.x, 16.0, "the stone polygon is one cell wide")
	assert_almost_eq(bounds.size.y, 16.0, "the stone polygon is one cell tall")

	await physics_frames(2)
	var grass: Rect2 = scene.cell_rect(Vector2i(0, 0))
	var gap: Rect2 = scene.cell_rect(Vector2i(2, 0))
	var stone: Rect2 = scene.cell_rect(Vector2i(3, 0))
	assert_almost_eq(grass.position.x, 176.0, "the grass cell starts where the map places it")
	assert_almost_eq(stone.position.x, 224.0, "the stone cell is three cells to the right")
	var player: CharacterBody2D = scene.get_node("Player")
	assert_false(_feet_overlap(player, grass.get_center()), "feet standing on the grass are free")
	assert_false(_feet_overlap(player, gap.get_center()), "the empty cell between them does not block")
	assert_true(_feet_overlap(player, stone.get_center()), "feet on the stone cell overlap a solid")

	player.position = Vector2(grass.position.x - 10.0, grass.position.y + 8.0)
	InputSource.set_touch_vector(Vector2.RIGHT)
	await physics_frames(20)
	InputSource.set_touch_vector(Vector2.ZERO)
	assert_true(player.position.x > grass.position.x + 16.0, "he walks across the first grass cell")
	assert_true(player.position.x + 6.0 < stone.position.x, "crossing the grass does not reach the stone")

	player.position = Vector2(stone.position.x - 10.0, stone.position.y + 8.0)
	InputSource.set_touch_vector(Vector2.RIGHT)
	await physics_frames(45)
	var stopped := player.position.x
	await physics_frames(20)
	InputSource.set_touch_vector(Vector2.ZERO)
	var feet_right := player.position.x + 6.0
	assert_true(feet_right > stone.position.x - 1.0, "his feet reach the stone")
	assert_true(feet_right < stone.position.x + 0.25, "his feet do not enter the stone")
	assert_almost_eq(player.position.x, stopped, "pushing again does not move him through", 0.05)
	assert_false(_feet_overlap(player, grass.get_center()), "the grass cell is still open after the stone stops him")

	var old: ColorRect = scene.get_node("OldPatch")
	assert_eq(_rgb(old.color), Vector3i(196, 165, 116), "the flat dirt rectangle beside the tiles is unchanged")
	assert_almost_eq(old.size.x, 32.0, "the unreplaced rectangle stays 32px wide")
	var ground: ColorRect = scene.get_node("Ground")
	assert_eq(_rgb(ground.color), Vector3i(124, 184, 106), "the field fill behind the tiles stays the flat grass colour")
	scene.queue_free()


func test_the_meadow_patch_is_walkable_grass_and_one_blocking_stone() -> void:
	InputSource.set_touch_vector(Vector2.ZERO)
	var scene = await in_tree(load("res://scenes/meadow.tscn"))
	var map := scene.get_node_or_null("Patch") as TileMapLayer
	assert_true(map != null, "the meadow has a patch of tiles")
	if map == null:
		scene.queue_free()
		return
	assert_eq(map.z_index, -1, "the patch draws with the ground, behind Leaf")
	assert_eq(map.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "the meadow tiles stay nearest-neighbour")
	assert_eq(map.get_cell_atlas_coords(Vector2i(0, 0)), Vector2i(0, 0), "the patch uses the grass cell")
	assert_eq(map.get_cell_atlas_coords(Vector2i(2, 0)), Vector2i(-1, -1), "the gap between grass and stone is empty")
	assert_eq(map.get_cell_atlas_coords(Vector2i(3, 0)), Vector2i(1, 0), "the blocker uses the stone cell")
	assert_eq(map.get_cell_tile_data(Vector2i(0, 0)).get_collision_polygons_count(0), 0, "grass has no collision polygon")
	var stone_data := map.get_cell_tile_data(Vector2i(3, 0))
	var polygons: int = stone_data.get_collision_polygons_count(0)
	assert_eq(polygons, 1, "stone has one collision polygon")
	if polygons != 1:
		scene.queue_free()
		return

	await physics_frames(2)
	var grass: Rect2 = GroundPatch.cell_rect(map, Vector2i(0, 0))
	var gap: Rect2 = GroundPatch.cell_rect(map, Vector2i(2, 0))
	var stone: Rect2 = GroundPatch.cell_rect(map, Vector2i(3, 0))
	assert_almost_eq(grass.position.x, 200.0, "the grass cell starts on open meadow")
	assert_almost_eq(grass.position.y, 248.0, "the grass cell sits below the flowers")
	assert_almost_eq(stone.position.x, 248.0, "the stone cell is three cells to the right")
	assert_almost_eq(stone.position.y, 248.0, "the stone cell shares the grass row")
	var player: CharacterBody2D = scene.get_node("Player")
	assert_false(stone.has_point(player.position), "he does not begin inside the stone")
	assert_true(player.test_move(Transform2D(0, Vector2(24, 180)), Vector2(-20, 0)), "the meadow's left wall still blocks")
	for path_name in ["PathNorth", "PathBend", "PathEast", "PathSouth"]:
		var path := scene.get_node(path_name) as ColorRect
		assert_true(path.material != null, path_name + " still uses the dirt fill")
		var path_rect := Rect2(path.global_position, path.size)
		assert_false(path_rect.intersects(stone, true), "the stone stays off " + path_name)
		assert_false(path_rect.intersects(grass, true), "the grass tiles stay off " + path_name)
	var exit_shape: CollisionShape2D = scene.get_node("NorthExitTrigger/CollisionShape2D")
	var exit_rect: Rect2 = exit_shape.global_transform * (exit_shape.shape as RectangleShape2D).get_rect()
	assert_false(exit_rect.intersects(stone, true), "the stone stays off the north return")
	assert_false(exit_rect.intersects(grass, true), "the grass tiles stay off the north return")
	assert_true(scene.get_node_or_null("FlowerA") != null, "the meadow still has wildflowers")
	var flower := scene.get_node("FlowerB")
	var swatch: ColorRect = flower.get_node_or_null("Picture") as ColorRect
	if swatch == null and flower is ColorRect:
		swatch = flower
	assert_true(swatch != null, "the gold flower beside the patch is still a picture")
	if swatch != null:
		assert_eq(_rgb(swatch.color), Vector3i(224, 195, 106), "the gold flower beside the patch is unchanged")
	var field: ColorRect = scene.get_node("Ground")
	assert_true(field.material != null, "the meadow grass fill stays a shader rectangle")
	assert_eq(_rgb(field.color), Vector3i(124, 184, 106), "the meadow field colour is unchanged")

	assert_false(_feet_overlap(player, grass.get_center()), "feet standing on the grass are free")
	assert_false(_feet_overlap(player, gap.get_center()), "the empty cell between them does not block")
	assert_true(_feet_overlap(player, stone.get_center()), "feet on the stone cell overlap a solid")

	player.position = Vector2(grass.position.x - 10.0, grass.position.y + 8.0)
	InputSource.set_touch_vector(Vector2.RIGHT)
	await physics_frames(20)
	InputSource.set_touch_vector(Vector2.ZERO)
	assert_true(player.position.x > grass.position.x + 16.0, "he walks across the first grass cell")
	assert_true(player.position.x + 6.0 < stone.position.x, "crossing the grass does not reach the stone")

	player.position = Vector2(stone.position.x - 10.0, stone.position.y + 8.0)
	InputSource.set_touch_vector(Vector2.RIGHT)
	await physics_frames(45)
	var stopped := player.position.x
	await physics_frames(20)
	InputSource.set_touch_vector(Vector2.ZERO)
	var feet_right := player.position.x + 6.0
	assert_true(feet_right > stone.position.x - 1.0, "his feet reach the stone")
	assert_true(feet_right < stone.position.x + 0.25, "his feet do not enter the stone")
	assert_almost_eq(player.position.x, stopped, "pushing again does not move him through", 0.05)

	player.position = Vector2(stone.position.x - 14.0, stone.position.y + 20.0)
	var diagonal := Vector2(1, -1).normalized()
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

	assert_false(scene._leaving, "standing at the patch does not leave the meadow")
	player.position = scene.get_node("NorthExitTrigger").position
	await physics_frames(2)
	assert_true(scene._leaving, "the north return still leaves for the forest")
	PlayerScript.carried_facing = Vector2.ZERO
	InputSource.set_touch_vector(Vector2.ZERO)
	scene.queue_free()


func _feet_overlap(player: CharacterBody2D, at: Vector2) -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = player.get_node("CollisionShape2D").shape
	params.transform = Transform2D(0, at)
	params.collision_mask = 1
	var space := player.get_world_2d().direct_space_state
	return not space.intersect_shape(params, 1).is_empty()


func _rgb(color: Color) -> Vector3i:
	return Vector3i(roundi(color.r * 255.0), roundi(color.g * 255.0), roundi(color.b * 255.0))
