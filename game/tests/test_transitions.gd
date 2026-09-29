extends "res://tests/case.gd"

## Walking between areas, tested by actually walking.
##
## These need frames. A trigger's `body_entered` does not fire during the
## call that adds the node; it fires when physics next ticks. Reading the
## script only proves the code is written, not that the collision matches.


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
	assert_true(player.position.y < 200.0, "the player starts near the north edge, by the way back")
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
	forest.queue_free()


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
	var start: Vector2 = cabin.get_node("Player").position
	assert_true(start.x < 560.0, "the player does not start on the right-hand exit")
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
	assert_true(back.distance_to(forest.get_node("CabinExitTrigger").position) > 40.0, "the return does not stand on the cabin door")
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
	for path in ["res://scenes/village.tscn", "res://scenes/forest.tscn", "res://scenes/cabin.tscn"]:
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
