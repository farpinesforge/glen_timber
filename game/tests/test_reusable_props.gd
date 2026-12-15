extends "res://tests/case.gd"

const PALETTE := "res://assets/sprites/props/pixel_tales/props_tileset.tres"
const PROPS := ["crate", "bench", "well", "log_pile", "round_tree", "flowering_tree", "tall_tree"]
const FRONT_STOPS := [8.0, 8.0, 7.0, 8.0, 8.0, 8.0, 8.0]
const PLAYER := preload("res://scenes/player.tscn")


func test_placed_copied_and_painted_props_keep_the_same_footprints() -> void:
	assert_true(ResourceLoader.exists(PALETTE), "Pixel Tales has a paintable prop palette")
	if not ResourceLoader.exists(PALETTE):
		return
	var palette := load(PALETTE) as TileSet
	var source := palette.get_source(0) as TileSetScenesCollectionSource
	var world := Node2D.new()
	world.y_sort_enabled = true
	var layer := TileMapLayer.new()
	layer.tile_set = palette
	layer.y_sort_enabled = true
	world.add_child(layer)
	var player := PLAYER.instantiate() as CharacterBody2D
	player.position = Vector2(16, 16)
	world.add_child(player)
	for index in PROPS.size():
		var packed := source.get_scene_tile_scene(index + 1)
		assert_eq(packed.resource_path.get_file(), PROPS[index] + ".tscn", "the palette points at the same prop scene used for placement")
		var placed := packed.instantiate() as StaticBody2D
		placed.position = Vector2(96, 8 + index * 96)
		world.add_child(placed)
		var copy := placed.duplicate() as StaticBody2D
		copy.position = placed.position + Vector2(96, 0)
		world.add_child(copy)
		layer.set_cell(Vector2i(17, index * 6), 0, Vector2i.ZERO, index + 1)
	tree().root.add_child(world)
	await physics_frames(3)
	for index in PROPS.size():
		var y := 8.0 + index * 96.0
		for x in [96.0, 192.0, 280.0]:
			var at := Vector2(x, y)
			var probe := KinematicCollision2D.new()
			var start := at + Vector2(0, 32)
			var label := "%s at x %d" % [PROPS[index], x]
			assert_true(player.test_move(Transform2D(0, start), Vector2(0, -40), probe), label + " stops Leaf from the front")
			assert_almost_eq(start.y + probe.get_travel().y, y + FRONT_STOPS[index], label + " stops at its approved footprint", 0.25)
			assert_false(player.test_move(Transform2D(0, at + Vector2(-36, -24)), Vector2(72, 0)), label + " leaves space to walk behind")

	layer.erase_cell(Vector2i(17, 0))
	await physics_frames(3)
	assert_false(player.test_move(Transform2D(0, Vector2(280, 40)), Vector2(0, -34)), "erasing a painted crate clears its collision")
	assert_true(player.test_move(Transform2D(0, Vector2(192, 40)), Vector2(0, -34)), "its copied crate still blocks")
	world.free()


func test_existing_pixel_tales_props_use_the_shared_scenes() -> void:
	var preview := (load("res://tests/fixtures/village_tiles_preview.tscn") as PackedScene).instantiate()
	var paint: TileMapLayer = preview.get_node("CollisionTiles")
	var nodes := {"Well": "well", "SawBench": "bench", "WorkbenchCrate": "crate", "WestCrate": "crate", "WorkbenchLogs": "log_pile"}
	for key in nodes:
		var prop: Node2D = preview.get_node("Scenery/" + key)
		assert_eq(prop.scene_file_path.get_file(), nodes[key] + ".tscn", key + " can be copied as a prop scene")
		var body := prop.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if body == null:
			assert_true(false, key + " carries collision with it")
			continue
		var shape := body.shape as RectangleShape2D
		var footprint := Rect2(prop.position + body.position + shape.get_rect().position, shape.size)
		var first := paint.local_to_map(footprint.position)
		var last := paint.local_to_map(footprint.end - Vector2(0.01, 0.01))
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				assert_eq(paint.get_cell_source_id(Vector2i(x, y)), -1, key + " has no duplicate painted solid under it")
	preview.free()

	for entry in [["chapel_garden", "WestFloweringTree", "flowering_tree"], ["meadow", "Trees/WestRound", "round_tree"]]:
		var place := (load("res://scenes/%s.tscn" % entry[0]) as PackedScene).instantiate()
		var prop: Node2D = place.get_node(entry[1])
		assert_eq(prop.scene_file_path.get_file(), entry[2] + ".tscn", entry[0] + " places the same tree scene as the palette")
		place.free()
