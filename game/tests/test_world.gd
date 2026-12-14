extends "res://tests/case.gd"

## New countryside places: the green, inn, overlook, meadow, glade, and lakeside.


func test_the_village_north_enters_the_green() -> void:
	var village := await in_tree(load("res://scenes/village.tscn"))
	if village == null:
		assert_true(false, "village scene loaded")
		return
	var player := village.get_node_or_null("Player")
	var trigger := village.get_node_or_null("NorthExitTrigger")
	assert_true(player != null and trigger != null, "the village has a north exit")
	if player == null or trigger == null:
		village.queue_free()
		return
	player.position = trigger.position
	await physics_frames(2)
	assert_true(village._leaving, "walking north of the village starts the green")
	village.queue_free()


func test_the_green_is_a_square_with_an_inn_and_returns_south() -> void:
	var packed: PackedScene = load("res://scenes/village_green.tscn")
	var green := packed.instantiate()
	assert_eq(green.get_meta("area_size"), Vector2(960, 360), "the green is 1.5 viewports wide")
	assert_true(green.get_node_or_null("Inn") != null, "the square has an inn")
	assert_true(green.get_node_or_null("Stables") != null, "the square has stables")
	assert_true(green.get_node_or_null("Well") != null, "the square has a well")
	var start: Vector2 = green.get_node("Player").position
	assert_true(start.y > 240.0, "coming up from the village places the player near the bottom")
	green.free()

	var live := await in_tree(load("res://scenes/village_green.tscn"))
	if live == null:
		assert_true(false, "green loaded")
		return
	var player := live.get_node("Player")
	var trigger := live.get_node("SouthExitTrigger")
	player.position = trigger.position
	await physics_frames(2)
	assert_true(live._leaving, "walking south of the green starts the return")
	var village_script: Script = load("res://scripts/village.gd")
	assert_eq(village_script.return_spawn, village_script.GREEN_RETURN, "the return stands in the northern village")
	live.queue_free()

	var village := await in_tree(load("res://scenes/village.tscn"))
	if village == null:
		assert_true(false, "village loaded for the return")
		return
	var back: Vector2 = village.get_node("Player").position
	assert_eq(back, village_script.GREEN_RETURN, "the village drops the player on the north route")
	assert_true(back.distance_to(village.get_node("NorthExitTrigger").position) < 40.0, "the return stands just inside the north gate")
	village.queue_free()


func test_the_inn_door_and_overlook_leave_the_green() -> void:
	var green := await in_tree(load("res://scenes/village_green.tscn"))
	if green == null:
		assert_true(false, "green loaded")
		return
	green.get_node("Player").position = green.get_node("DoorExitTrigger").position
	await physics_frames(2)
	assert_true(green._leaving, "walking into the inn door starts the interior")
	green.queue_free()

	var again := await in_tree(load("res://scenes/village_green.tscn"))
	if again == null:
		assert_true(false, "green loaded for the overlook")
		return
	again.get_node("Player").position = again.get_node("NorthExitTrigger").position
	await physics_frames(2)
	assert_true(again._leaving, "walking north of the green starts the overlook")
	again.queue_free()


func test_the_inn_is_one_screen_and_the_door_returns() -> void:
	var packed: PackedScene = load("res://scenes/inn.tscn")
	var inn := packed.instantiate()
	assert_eq(inn.get_meta("area_size"), Vector2(640, 360), "the inn is one design screen")
	assert_true(inn.find_child("Camera2D", true, false) == null, "the inn does not scroll")
	var start: Vector2 = inn.get_node("Player").position
	assert_true(start.y > 240.0, "coming in the south door places the player near the bottom")
	assert_true(start.distance_to(inn.get_node("DoorExitTrigger").position) < 40.0, "the player starts just inside the door")
	inn.free()

	var live := await in_tree(load("res://scenes/inn.tscn"))
	if live == null:
		assert_true(false, "inn loaded")
		return
	live.get_node("Player").position = live.get_node("DoorExitTrigger").position
	await physics_frames(2)
	assert_true(live._leaving, "walking out the inn door starts the return")
	var green_script: Script = load("res://scripts/village_green.gd")
	assert_eq(green_script.return_spawn, green_script.INN_DOOR_RETURN, "the return stands outside the inn")
	live.queue_free()


func test_the_overlook_is_one_screen_and_returns_to_the_green() -> void:
	var packed: PackedScene = load("res://scenes/overlook.tscn")
	var overlook := packed.instantiate()
	assert_eq(overlook.get_meta("area_size"), Vector2(640, 360), "the overlook is one design screen")
	assert_true(overlook.find_child("Camera2D", true, false) == null, "the overlook does not scroll")
	assert_true(overlook.get_node_or_null("Sky") != null, "the overlook shows the sky")
	var start: Vector2 = overlook.get_node("Player").position
	assert_true(start.y > 240.0, "coming up from the green places the player near the bottom")
	assert_true(start.distance_to(overlook.get_node("SouthExitTrigger").position) < 40.0, "the player starts just inside the south exit")
	overlook.free()

	var live := await in_tree(load("res://scenes/overlook.tscn"))
	if live == null:
		assert_true(false, "overlook loaded")
		return
	live.get_node("Player").position = live.get_node("SouthExitTrigger").position
	await physics_frames(2)
	assert_true(live._leaving, "walking south of the overlook starts the return")
	var green_script: Script = load("res://scripts/village_green.gd")
	assert_eq(green_script.return_spawn, green_script.OVERLOOK_RETURN, "the return stands at the north of the green")
	live.queue_free()


func test_the_forest_south_enters_the_meadow() -> void:
	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest loaded")
		return
	forest.get_node("Player").position = forest.get_node("MeadowExitTrigger").position
	await physics_frames(2)
	assert_true(forest._leaving, "walking the south path starts the meadow")
	forest.queue_free()


func test_the_meadow_returns_to_the_forest_south() -> void:
	var packed: PackedScene = load("res://scenes/meadow.tscn")
	var meadow := packed.instantiate()
	assert_eq(meadow.get_meta("area_size"), Vector2(960, 360), "the meadow is 1.5 viewports wide")
	var tiles: TileMapLayer = meadow.get_node("MeadowTiles")
	var flower := tiles.local_to_map(Vector2(184, 92) - tiles.position)
	assert_eq(tiles.get_cell_atlas_coords(flower), Vector2i(3, 4), "wildflowers grow in the west field")
	meadow.free()

	var live := await in_tree(load("res://scenes/meadow.tscn"))
	if live == null:
		assert_true(false, "meadow loaded")
		return
	live.get_node("Player").position = live.get_node("NorthExitTrigger").position
	await physics_frames(2)
	assert_true(live._leaving, "walking north of the meadow starts the return")
	var forest_script: Script = load("res://scripts/forest.gd")
	assert_eq(forest_script.return_spawn, forest_script.MEADOW_RETURN, "the return lands on the south path")
	live.queue_free()


func test_the_forest_lower_left_enters_the_glade() -> void:
	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest loaded")
		return
	forest.get_node("Player").position = forest.get_node("GladeExitTrigger").position
	await physics_frames(2)
	assert_true(forest._leaving, "walking the lower-left fork starts the glade")
	forest.queue_free()


func test_the_glade_has_a_chapel_and_returns_to_the_forest() -> void:
	var packed: PackedScene = load("res://scenes/glade.tscn")
	var glade := packed.instantiate()
	assert_eq(glade.get_meta("area_size"), Vector2(640, 360), "the glade is one design screen")
	assert_true(glade.get_node_or_null("Chapel") != null, "the glade has a stone chapel")
	glade.free()

	var live := await in_tree(load("res://scenes/glade.tscn"))
	if live == null:
		assert_true(false, "glade loaded")
		return
	live.get_node("Player").position = live.get_node("RightExitTrigger").position
	await physics_frames(2)
	assert_true(live._leaving, "walking east of the glade starts the return")
	var forest_script: Script = load("res://scripts/forest.gd")
	assert_eq(forest_script.return_spawn, forest_script.GLADE_RETURN, "the return lands on the lower-left fork")
	live.queue_free()


func test_the_river_east_enters_the_lakeside() -> void:
	var Keeper = load("res://scripts/keeper.gd")
	Keeper.has_wood_hammer = true
	Keeper.bridge_repaired = false
	var river := await in_tree(load("res://scenes/river.tscn"))
	if river == null:
		assert_true(false, "river loaded")
		return
	var player = river.get_node("Player")
	player.position = Vector2(360, 196)
	assert_true(player.test_move(player.global_transform, Vector2(80, 0)), "the broken bridge blocks the channel")
	Keeper.timbers = 1
	Keeper.straps = 2
	river.try_use()
	await physics_frames(2)
	player.position = Vector2(360, 196)
	assert_false(player.test_move(player.global_transform, Vector2(80, 0)), "the repaired bridge opens the channel")
	player.position = river.get_node("RightExitTrigger").position
	await physics_frames(2)
	assert_true(river._leaving, "walking east of the river starts the lakeside")
	river.queue_free()


func test_the_lakeside_has_huts_and_returns_west() -> void:
	var packed: PackedScene = load("res://scenes/lakeside.tscn")
	var shore := packed.instantiate()
	assert_eq(shore.get_meta("area_size"), Vector2(960, 360), "the lakeside is 1.5 viewports wide")
	assert_true(shore.get_node_or_null("HutA") != null, "the shore has cabins")
	assert_true(shore.get_node_or_null("Dock") != null, "the shore has a dock")
	assert_true(shore.get_node_or_null("Lake") != null, "the shore has a lake")
	shore.free()

	var live := await in_tree(load("res://scenes/lakeside.tscn"))
	if live == null:
		assert_true(false, "lakeside loaded")
		return
	var Keeper = load("res://scripts/keeper.gd")
	Keeper.hut_b_open = false
	assert_eq(live.get_node("HutDoorA").body_entered.get_connections().size(), 1, "the first cabin opens")
	assert_eq(live.get_node("HutDoorB").body_entered.get_connections().size(), 1, "the second cabin is a door")
	live.get_node("Player").position = live.get_node("HutDoorB").position
	await physics_frames(2)
	assert_false(live._leaving, "the second cabin stays shut until the stones are set")
	live.get_node("Player").position = live.get_node("LeftExitTrigger").position
	await physics_frames(2)
	assert_true(live._leaving, "walking west of the lakeside starts the return")
	var river_script: Script = load("res://scripts/river.gd")
	assert_eq(river_script.return_spawn, river_script.LAKESIDE_RETURN, "the return lands on the east bank")
	live.queue_free()


func test_grass_and_dirt_share_one_repeating_fill() -> void:
	var grass: ShaderMaterial = load("res://shaders/grass_fill.tres")
	var dirt: ShaderMaterial = load("res://shaders/dirt_fill.tres")
	var grass_tex: Texture2D = grass.get_shader_parameter("pattern")
	var dirt_tex: Texture2D = dirt.get_shader_parameter("pattern")
	assert_eq(grass_tex.resource_path, "res://assets/sprites/ground/grass.png", "grass fill uses the grass picture")
	assert_eq(dirt_tex.resource_path, "res://assets/sprites/ground/dirt.png", "dirt fill uses the dirt picture")
	assert_eq(grass.get_shader_parameter("tile_px"), 128.0, "the grass picture repeats every 128 pixels")
	assert_eq(dirt.get_shader_parameter("tile_px"), 64.0, "the dirt picture repeats every 64 pixels")
	var cabin: Node = load("res://scenes/cabin.tscn").instantiate()
	assert_eq(cabin.get_node("Ground").material, grass, "the yard grass uses the shared fill")
	assert_eq(cabin.get_node("Assembly").material, dirt, "the yard pad uses the shared fill")
	cabin.free()
	var forest: Node = load("res://scenes/forest.tscn").instantiate()
	assert_eq(forest.get_node("Ground").material, grass, "the woods use the same grass fill")
	assert_eq(forest.get_node("Paths/MainNorth").material, dirt, "a forest path uses the same dirt fill")
	forest.free()


func test_leaf_stands_in_front_of_a_trunk_and_behind_its_crown() -> void:
	var Keeper = load("res://scripts/keeper.gd")
	Keeper.reset()
	var cabin := await in_tree(load("res://scenes/cabin.tscn"))
	if cabin == null:
		assert_true(false, "cabin loaded")
		return
	await physics_frames(1)
	var player := cabin.get_node("Player") as CanvasItem
	assert_eq(player.z_index, 0, "Leaf shares a layer with the trees")
	assert_true(cabin.y_sort_enabled, "the yard sorts by feet")
	var crown := cabin.get_node("small_1/Crown/Sprite") as Sprite2D
	var trunk := cabin.get_node("small_1/Trunk/Sprite") as Sprite2D
	var whole: Sprite2D = null
	for child in cabin.get_node("small_1").get_children():
		if child is Sprite2D and not (child as CanvasItem).visible:
			whole = child
	assert_true(whole != null, "the unsplit picture is not drawn twice")
	assert_almost_eq(crown.global_position.y, 36.0, "the crown stays where the picture was planted")
	assert_almost_eq(trunk.global_position.y, 80.0, "the trunk starts where the leaves end")
	assert_almost_eq(crown.region_rect.size.y + trunk.region_rect.size.y, crown.texture.get_height(), "the two parts make the whole tree")
	assert_true(cabin.get_node("small_1/Crown").position.y > cabin.get_node("small_1/Trunk").position.y, "the leaves sort south of the stump")
	var wall := cabin.get_node("House/Wall") as Control
	assert_almost_eq(wall.global_position.y, 56.0, "the cottage wall stays put")
	assert_true(cabin.get_node("House").position.y > 140.0, "the cottage sorts at the foot of the wall")
	assert_eq(cabin.get_node("CabinBody").position, Vector2(40, 28), "the cottage collision stays put")
	var saw := cabin.get_node("Sawhorse/CollisionShape2D") as Node2D
	assert_almost_eq(saw.global_position.y, 234.0, "the sawhorse collision stays put")
	cabin.queue_free()

	var woods := await in_tree(load("res://scenes/forest.tscn"))
	if woods == null:
		assert_true(false, "forest loaded")
		return
	await physics_frames(1)
	var pine := woods.get_node("Trees/TreeA/Crown/Sprite") as Sprite2D
	assert_almost_eq(pine.global_position.y, 57.0, "a scenic pine stays where it was planted")
	assert_true(woods.get_node("Trees/TreeA/Crown").global_position.y > woods.get_node("Trees/TreeA/Trunk").global_position.y, "a scenic crown sorts south of its trunk")
	woods.queue_free()
