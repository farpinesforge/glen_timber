extends "res://tests/case.gd"

## Walking between areas, tested by actually walking.
##
## These need frames. A trigger's `body_entered` does not fire during the
## call that adds the node; it fires when physics next ticks. Reading the
## script only proves the code is written, not that the collision matches.


func test_entering_up_still_faces_up_near_the_bottom() -> void:
	var player_script: Script = load("res://scripts/player.gd")
	player_script.carried_facing = Vector2.ZERO
	var village := await in_tree(load("res://scenes/village.tscn"))
	if village == null:
		assert_true(false, "village scene loaded")
		return
	var player: CharacterBody2D = village.get_node("Player")
	player.facing = Vector2.UP
	SceneFade.change_to("res://scenes/village_green.tscn")
	assert_eq(player_script.carried_facing, Vector2.UP, "leaving upward is remembered")

	var green_scene: PackedScene = load("res://scenes/village_green.tscn")
	var green := green_scene.instantiate()
	tree().root.add_child(green)
	var arrived: CharacterBody2D = green.get_node("Player")
	assert_eq(arrived.facing, Vector2.UP, "the green still faces up")
	assert_eq(arrived.get_node("Body").frame, arrived.POSE_UP, "the sprite shows the back")
	assert_true(arrived.position.y > 240.0, "walking up arrives near the bottom")
	assert_eq(player_script.carried_facing, Vector2.ZERO, "the facing is used once")
	player_script.carried_facing = Vector2.ZERO
	village.queue_free()
	green.queue_free()


func test_entering_left_still_faces_left_on_the_east_side() -> void:
	var player_script: Script = load("res://scripts/player.gd")
	player_script.carried_facing = Vector2.ZERO
	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest scene loaded")
		return
	var player: CharacterBody2D = forest.get_node("Player")
	player.facing = Vector2.LEFT
	SceneFade.change_to("res://scenes/cabin.tscn")

	var cabin_scene: PackedScene = load("res://scenes/cabin.tscn")
	var cabin := cabin_scene.instantiate()
	tree().root.add_child(cabin)
	var arrived: CharacterBody2D = cabin.get_node("Player")
	assert_eq(arrived.facing, Vector2.LEFT, "the cabin still faces left")
	assert_true(arrived.get_node("Body").flip_h, "left is a flip of the side pose")
	assert_true(arrived.position.x > 480.0, "walking left arrives on the east side")
	player_script.carried_facing = Vector2.ZERO
	forest.queue_free()
	cabin.queue_free()


func test_walking_into_the_south_exit_leaves_the_village() -> void:
	var village := await in_tree(load("res://scenes/village.tscn"))
	if village == null:
		assert_true(false, "village scene loaded")
		return

	var player := village.get_node_or_null("Player")
	var trigger := village.get_node_or_null("SouthExitTrigger")
	assert_true(player != null, "the village has a Player")
	assert_true(trigger != null, "the village has a SouthExitTrigger")
	if player == null or trigger == null:
		village.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(village._leaving, "walking onto the south trigger starts the exit")
	village.queue_free()


func test_the_forest_is_a_tall_path_and_starts_by_the_way_back() -> void:
	var packed: PackedScene = load("res://scenes/forest.tscn")
	var forest := packed.instantiate()
	var size: Vector2 = forest.get_meta("area_size")
	var player: Node2D = forest.get_node("Player")
	assert_eq(size, Vector2(960, 1080), "the forest is 1.5 by 3 design screens")
	assert_true(player.position.y < 64.0, "the player starts just inside the north edge, by the way back")
	assert_true(player.position.x > 432.0 and player.position.x < 544.0, "the player starts on the path")
	var rects: Array[Rect2] = forest.path_rects()
	var min_x := 9999.0
	var max_x := 0.0
	var left_high := false
	var left_low := false
	var spine_xs: Array[float] = []
	for rect in rects:
		min_x = minf(min_x, rect.position.x)
		max_x = maxf(max_x, rect.end.x)
		if rect.position.x < 150.0 and rect.position.y < 400.0:
			left_high = true
		if rect.position.x < 150.0 and rect.position.y > 700.0:
			left_low = true
		if rect.position.x > 300.0 and rect.end.x < 620.0 and rect.size.y > 80.0:
			spine_xs.append(rect.position.x)
	assert_true(left_high and left_low, "two separate forks leave the path to the left")
	assert_true(max_x > 800.0, "one fork leaves the path to the right")
	assert_true(min_x < 120.0, "the left forks reach into the woods")
	var spine_spread := 0.0
	if spine_xs.size() >= 2:
		spine_spread = spine_xs.max() - spine_xs.min()
	assert_true(spine_spread > 80.0, "the main path is not one straight line")
	forest.free()


func test_walking_into_the_north_exit_returns_to_the_village() -> void:
	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest scene loaded")
		return

	var player := forest.get_node_or_null("Player")
	var trigger := forest.get_node_or_null("NorthExitTrigger")
	assert_true(player != null, "the forest has a Player")
	assert_true(trigger != null, "the forest has a NorthExitTrigger")
	if player == null or trigger == null:
		forest.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(forest._leaving, "walking onto the north trigger starts the return")
	var village_script: Script = load("res://scripts/village.gd")
	assert_eq(village_script.return_spawn, village_script.FOREST_RETURN, "the village spawn is just inside the south edge")
	forest.queue_free()
	await physics_frames(1)

	var village := await in_tree(load("res://scenes/village.tscn"))
	if village == null:
		assert_true(false, "village scene loaded for the return")
		return
	var back: Vector2 = village.get_node("Player").position
	assert_eq(back, village_script.FOREST_RETURN, "walking up from the forest lands near the south of the village")
	assert_true(back.distance_to(village.get_node("SouthExitTrigger").position) < 40.0, "the return stands just inside the south exit")
	village.queue_free()


func test_the_upper_left_fork_enters_the_cabin() -> void:
	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest scene loaded")
		return

	var player := forest.get_node_or_null("Player")
	var trigger := forest.get_node_or_null("CabinExitTrigger")
	assert_true(player != null, "the forest has a Player")
	assert_true(trigger != null, "the upper-left fork has a CabinExitTrigger")
	if player == null or trigger == null:
		forest.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(forest._leaving, "walking onto the upper-left fork starts the cabin exit")
	forest.queue_free()


func test_the_cabin_is_one_fixed_screen_and_the_right_side_returns() -> void:
	var packed: PackedScene = load("res://scenes/cabin.tscn")
	var cabin := packed.instantiate()
	assert_eq(cabin.get_meta("area_size"), Vector2(640, 360), "the cabin is one design screen")
	assert_true(cabin.find_child("Camera2D", true, false) == null, "the cabin does not scroll")
	assert_true(cabin.get_node_or_null("SawMill") != null, "the yard has a saw mill")
	assert_true(cabin.get_node_or_null("Sawhorse") != null, "the yard has a sawhorse")
	assert_true(cabin.get_node_or_null("Lumber") != null, "the yard has a lumber pile")
	assert_true(cabin.get_node_or_null("Assembly") != null, "the yard has a place to assemble lumber")
	var start: Vector2 = cabin.get_node("Player").position
	var door := cabin.get_node("RightExitTrigger")
	assert_true(start.x > 480.0, "coming from the forest (west) places the player on the east side")
	assert_true(start.distance_to(door.position) < 40.0, "the player starts just inside the right-hand exit")
	cabin.free()

	var live := await in_tree(load("res://scenes/cabin.tscn"))
	if live == null:
		assert_true(false, "cabin scene loaded")
		return

	var player := live.get_node_or_null("Player")
	var trigger := live.get_node_or_null("RightExitTrigger")
	assert_true(player != null, "the cabin has a Player")
	assert_true(trigger != null, "the cabin has a RightExitTrigger")
	if player == null or trigger == null:
		live.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(live._leaving, "walking off the right side starts the return")
	var forest_script: Script = load("res://scripts/forest.gd")
	assert_eq(forest_script.return_spawn, forest_script.CABIN_RETURN, "the return lands on the upper-left fork")
	live.queue_free()

	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest scene loaded for the return")
		return
	var back: Vector2 = forest.get_node("Player").position
	assert_eq(back, forest_script.CABIN_RETURN, "the forest drops the player on the fork they left")
	assert_true(back.distance_to(forest.get_node("CabinExitTrigger").position) < 40.0, "the return stands just inside the cabin fork")
	forest.queue_free()


func test_the_cabin_door_enters_the_interior() -> void:
	var yard := await in_tree(load("res://scenes/cabin.tscn"))
	if yard == null:
		assert_true(false, "cabin yard loaded")
		return

	var player := yard.get_node_or_null("Player")
	var trigger := yard.get_node_or_null("DoorExitTrigger")
	assert_true(player != null, "the yard has a Player")
	assert_true(trigger != null, "the cabin has a door")
	if player == null or trigger == null:
		yard.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(yard._leaving, "walking into the door starts the interior")
	yard.queue_free()


func test_the_interior_is_one_screen_and_the_door_returns_outside() -> void:
	var packed: PackedScene = load("res://scenes/cabin_interior.tscn")
	var inside := packed.instantiate()
	assert_eq(inside.get_meta("area_size"), Vector2(640, 360), "the interior is one design screen")
	assert_true(inside.find_child("Camera2D", true, false) == null, "the interior does not scroll")
	var start: Vector2 = inside.get_node("Player").position
	assert_true(start.y > 240.0, "coming in the south door places the player near the bottom")
	assert_true(start.distance_to(inside.get_node("DoorExitTrigger").position) < 40.0, "the player starts just inside the door")
	inside.free()

	var live := await in_tree(load("res://scenes/cabin_interior.tscn"))
	if live == null:
		assert_true(false, "cabin interior loaded")
		return

	var player := live.get_node_or_null("Player")
	var trigger := live.get_node_or_null("DoorExitTrigger")
	assert_true(player != null, "the interior has a Player")
	assert_true(trigger != null, "the interior has a door")
	if player == null or trigger == null:
		live.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(live._leaving, "walking out the door starts the return")
	var yard_script: Script = load("res://scripts/cabin.gd")
	assert_eq(yard_script.return_spawn, yard_script.DOOR_RETURN, "the return stands outside the door")
	live.queue_free()

	var yard := await in_tree(load("res://scenes/cabin.tscn"))
	if yard == null:
		assert_true(false, "cabin yard loaded for the return")
		return
	var back: Vector2 = yard.get_node("Player").position
	assert_eq(back, yard_script.DOOR_RETURN, "the yard drops the player outside the door")
	assert_true(back.distance_to(yard.get_node("DoorExitTrigger").position) < 40.0, "the return stands just outside the door")
	yard.queue_free()


func test_the_right_fork_enters_the_river() -> void:
	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest scene loaded")
		return

	var player := forest.get_node_or_null("Player")
	var trigger := forest.get_node_or_null("RiverExitTrigger")
	assert_true(player != null, "the forest has a Player")
	assert_true(trigger != null, "the right fork has a RiverExitTrigger")
	if player == null or trigger == null:
		forest.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(forest._leaving, "walking onto the right fork starts the river exit")
	forest.queue_free()


func test_the_river_is_a_wide_screen_and_the_left_side_returns() -> void:
	var packed: PackedScene = load("res://scenes/river.tscn")
	var river := packed.instantiate()
	assert_eq(river.get_meta("area_size"), Vector2(960, 360), "the river is 1.5 viewports wide and one tall")
	assert_true(river.get_node_or_null("Player/Camera2D") != null, "the wide scene has a camera")
	assert_true(river.get_node_or_null("Bridge") != null, "a bridge crosses the water")
	assert_true(river.get_node_or_null("Channel") != null, "a river runs through the scene")
	assert_true(river.get_node_or_null("Waterfall") != null, "a waterfall feeds the river")
	var start: Vector2 = river.get_node("Player").position
	assert_true(start.x > 32.0 and start.x < 64.0, "the player starts just inside the left-hand exit")
	river.free()

	var live := await in_tree(load("res://scenes/river.tscn"))
	if live == null:
		assert_true(false, "river scene loaded")
		return

	var player := live.get_node_or_null("Player")
	var trigger := live.get_node_or_null("LeftExitTrigger")
	assert_true(player != null, "the river has a Player")
	assert_true(trigger != null, "the river has a LeftExitTrigger")
	if player == null or trigger == null:
		live.queue_free()
		return

	player.position = trigger.position
	await physics_frames(2)

	assert_true(live._leaving, "walking off the left side starts the return")
	var forest_script: Script = load("res://scripts/forest.gd")
	assert_eq(forest_script.return_spawn, forest_script.RIVER_RETURN, "the return lands on the right fork")
	live.queue_free()

	var forest := await in_tree(load("res://scenes/forest.tscn"))
	if forest == null:
		assert_true(false, "forest scene loaded for the return")
		return
	var back: Vector2 = forest.get_node("Player").position
	assert_eq(back, forest_script.RIVER_RETURN, "the forest drops the player on the fork they left")
	assert_true(back.distance_to(forest.get_node("RiverExitTrigger").position) < 40.0, "the return stands just inside the river fork")
	forest.queue_free()


func test_the_south_exit_ignores_everything_that_is_not_the_player() -> void:
	var village := await in_tree(load("res://scenes/village.tscn"))
	if village == null:
		assert_true(false, "village scene loaded")
		return

	var trigger := village.get_node_or_null("SouthExitTrigger")
	if trigger == null:
		assert_true(false, "the village has a SouthExitTrigger")
		village.queue_free()
		return

	var stray := CharacterBody2D.new()
	stray.collision_layer = 2
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 8)
	shape.shape = box
	stray.add_child(shape)
	village.add_child(stray)
	stray.position = trigger.position
	await physics_frames(2)

	assert_false(village._leaving, "only the player triggers the exit")
	village.queue_free()


func test_every_exit_trigger_can_actually_detect_the_player() -> void:
	## collision_mask 1 parses, boots, and never fires. This is the check
	## that would have caught it.
	for path in [
		"res://scenes/village.tscn",
		"res://scenes/forest.tscn",
		"res://scenes/cabin.tscn",
		"res://scenes/cabin_interior.tscn",
		"res://scenes/house_west_interior.tscn",
		"res://scenes/river.tscn",
		"res://scenes/village_green.tscn",
		"res://scenes/inn.tscn",
		"res://scenes/overlook.tscn",
		"res://scenes/meadow.tscn",
		"res://scenes/glade.tscn",
		"res://scenes/lakeside.tscn",
	]:
		var packed: PackedScene = load(path)
		assert_true(packed != null, "%s loads" % path)
		if packed == null:
			continue
		var scene := packed.instantiate()
		for child in scene.get_children():
			if not (child is Area2D):
				continue
			if not child.name.to_lower().contains("exit"):
				continue
			assert_true(
				child.collision_mask & 2 != 0,
				"%s in %s watches the player's layer" % [child.name, path]
			)
		scene.free()


func test_arrival_footprints_and_visible_trigger_bounds() -> void:
	## Query the intended point, even if physics would push Leaf out on tick one.
	const Keeper = preload("res://scripts/keeper.gd")
	Keeper.reset()
	for file in DirAccess.get_files_at("res://scenes"):
		if not file.ends_with(".tscn") or file in ["main.tscn", "player.tscn"]:
			continue
		var scene: Node = load("res://scenes/" + file).instantiate()
		var player := scene.get_node_or_null("Player") as CharacterBody2D
		if player == null:
			scene.free()
			continue
		var arrivals := {"authored start": player.position}
		var constants: Dictionary = scene.get_script().get_script_constant_map()
		for key in constants:
			if str(key).ends_with("_RETURN") or key == "HOME":
				arrivals[key] = constants[key]
		tree().root.add_child(scene)
		await physics_frames(2)
		var feet: CollisionShape2D = player.get_node("CollisionShape2D")
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = feet.shape
		query.exclude = [player.get_rid()]
		query.collision_mask = player.collision_mask
		var space := player.get_world_2d().direct_space_state
		for key in arrivals:
			var label := "%s %s at %s" % [file, key, arrivals[key]]
			var origin := player.global_transform
			origin.origin = scene.to_global(arrivals[key])
			query.transform = origin * feet.transform
			assert_true(space.intersect_shape(query, 1).is_empty(), label + " clears solids")
			for area in scene.get_children():
				if area is Area2D and area.collision_mask & player.collision_layer:
					var hit: CollisionShape2D = area.get_node("CollisionShape2D")
					assert_false(feet.shape.collide(query.transform, hit.shape, hit.global_transform), label + " clears " + str(area.name))
		for area in scene.get_children():
			if area is Area2D and area.collision_mask & player.collision_layer:
				var marker := area.get_node_or_null("Visible") as ColorRect
				var label := file + " " + str(area.name)
				assert_true(marker != null and marker.is_visible_in_tree(), label + " shows its trigger")
				if marker:
					var hit: CollisionShape2D = area.get_node("CollisionShape2D")
					assert_eq(marker.get_global_rect(), hit.global_transform * hit.shape.get_rect(), label + " matches its hit box")
		scene.free()


func test_walk_from_each_forest_arrival_back_to_its_exit() -> void:
	const Forest = preload("res://scripts/forest.gd")
	const Keeper = preload("res://scripts/keeper.gd")
	var input := tree().root.get_node("InputSource")
	var routes := {
		"CabinExitTrigger": [Forest.CABIN_RETURN, Vector2.LEFT],
		"GladeExitTrigger": [Forest.GLADE_RETURN, Vector2.LEFT],
		"RiverExitTrigger": [Forest.RIVER_RETURN, Vector2.RIGHT],
		"MeadowExitTrigger": [Forest.MEADOW_RETURN, Vector2.DOWN],
		"ClearingExitTrigger": [Forest.CLEARING_RETURN, Vector2.UP],
		"NorthExitTrigger": [Vector2.ZERO, Vector2.UP],
	}
	Keeper.reset()
	for id in routes:
		if id == "ClearingExitTrigger":
			Keeper.felled.append_array(["large_1", "large_2"])
		Forest.return_spawn = routes[id][0]
		var forest = await in_tree(load("res://scenes/forest.tscn"))
		await physics_frames(2)
		assert_false(forest._leaving, id + " does not trigger on arrival")
		input.set_touch_vector(routes[id][1])
		for tick in 90:
			await physics_frames()
			if forest._leaving:
				break
		input.set_touch_vector(Vector2.ZERO)
		assert_true(forest._leaving and forest.get_node(id).overlaps_body(forest.get_node("Player")), id + " reached by walking")
		forest.free()
	var village: Script = load("res://scripts/village.gd")
	village.return_spawn = Vector2.ZERO
	var player: Script = load("res://scripts/player.gd")
	player.carried_facing = Vector2.ZERO
	Keeper.reset()


func test_main_scene_distinguishes_new_game_from_forest_return() -> void:
	# Adding cabin as an ordinary child skips its main-scene startup branch.
	var cabin_path := "res://scenes/cabin.tscn"
	var yard: Script = load("res://scripts/cabin.gd")
	var forest_script: Script = load("res://scripts/forest.gd")
	yard.return_spawn = Vector2.ZERO
	forest_script.return_spawn = Vector2.ZERO
	assert_eq(tree().change_scene_to_file(cabin_path), OK, "load the real starting scene")
	await tree().scene_changed
	await physics_frames(2)
	assert_eq(tree().current_scene.get_node("Player").position, Vector2(300, 160), "fresh start at home")
	assert_eq(tree().change_scene_to_file("res://scenes/forest.tscn"), OK, "enter forest")
	await tree().scene_changed
	var forest := tree().current_scene
	forest.get_node("Player").position = forest_script.CABIN_RETURN
	var input := tree().root.get_node("InputSource")
	input.set_touch_vector(Vector2.LEFT)
	for tick in 12:
		await physics_frames()
		if forest.get("_leaving"):
			break
	input.set_touch_vector(Vector2.ZERO)
	assert_true(forest.get("_leaving"), "walk onto the cabin exit")
	assert_eq(tree().change_scene_to_file(cabin_path), OK, "load the yard as current scene")
	await tree().scene_changed
	await physics_frames(2)
	var player := tree().current_scene.get_node("Player")
	assert_eq(player.position, Vector2(596, 180), "forest arrival stays by the east path")
	assert_eq(player.facing, Vector2.LEFT, "Leaf faces into the yard")
	assert_false(tree().current_scene.get("_leaving"), "arrival does not bounce")
	tree().unload_current_scene()
	await physics_frames()
