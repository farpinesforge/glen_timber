extends "res://tests/case.gd"


func _village():
	return load("res://scripts/village.gd").new()


func _village_scene() -> Node:
	var packed: PackedScene = load("res://scenes/village.tscn")
	assert_true(packed != null, "village.tscn loads")
	if packed == null:
		return null
	return packed.instantiate()


func _tiles() -> TileMapLayer:
	var scene := _village_scene()
	if scene == null:
		return null
	var tiles: TileMapLayer = scene.get_node_or_null("CollisionTiles")
	assert_true(tiles != null, "CollisionTiles is in the village scene")
	if tiles:
		scene.remove_child(tiles)
	scene.free()
	return tiles


func test_map_is_the_v1_painting() -> void:
	var village = _village()
	assert_eq(village.MAP, Vector2(1024, 384), "map matches village_v1.png")


func test_map_is_larger_than_the_phone() -> void:
	var village = _village()
	assert_true(village.MAP.x > 640.0, "wider than the 640 viewport")
	assert_true(village.MAP.y > 360.0, "taller than the 360 viewport")


func test_design_resolution_stays_pixel_art_base() -> void:
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_width")), 640, "design width")
	assert_eq(int(ProjectSettings.get_setting("display/window/size/viewport_height")), 360, "design height")


func test_desktop_window_uses_iphone_landscape_crop() -> void:
	var width: int = int(ProjectSettings.get_setting("display/window/size/window_width_override"))
	var height: int = int(ProjectSettings.get_setting("display/window/size/window_height_override"))
	assert_eq(width, 1280, "desktop preview width")
	assert_eq(height, 590, "desktop preview height")
	assert_true(float(width) / float(height) > 2.1, "wider than 16:9, like an iPhone")


func test_camera_limits_match_the_painting() -> void:
	var village = _village()
	assert_eq(village.camera_limits(), Rect2(0, 0, 1024, 384), "camera stays on the map")


func test_grid_is_sixteen_pixel_cells() -> void:
	var village = _village()
	assert_eq(village.TILE, 16, "collision cells match the pixel grid")
	assert_eq(village.GRID, Vector2i(64, 24), "1024×384 is 64×24 tiles")


func test_scripted_walls_are_only_the_map_edge() -> void:
	var village = _village()
	assert_eq(village.collider_rects().size(), 4, "buildings are tiles, not extra rects")


func test_first_pass_blocks_sampled_water() -> void:
	var tiles := _tiles()
	if tiles == null:
		return
	assert_true(tiles.get_cell_source_id(Vector2i(20, 22)) != -1, "water tile is solid")
	tiles.free()


func test_first_pass_leaves_the_dock_and_spawn_open() -> void:
	var tiles := _tiles()
	if tiles == null:
		return
	assert_eq(tiles.get_cell_source_id(Vector2i(28, 22)), -1, "dock stays walkable")
	assert_eq(tiles.get_cell_source_id(Vector2i(30, 13)), -1, "spawn stays walkable")
	tiles.free()
