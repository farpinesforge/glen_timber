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
	for path in ["res://scenes/village.tscn", "res://scenes/forest.tscn"]:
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
