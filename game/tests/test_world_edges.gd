extends "res://tests/case.gd"

const Keeper = preload("res://scripts/keeper.gd")
const Forest = preload("res://scripts/forest.gd")
const Player = preload("res://scripts/player.gd")


func test_walk_off_center_through_each_open_lane() -> void:
	# These approaches slipped between a solid and its exit. Start outside
	# the trigger, walk normally, and stop the instant the departure fires.
	var routes := [
		["chapel_interior", "BackExitTrigger", Vector2(270, 62), Vector2.UP],
		["chapel_interior", "BackExitTrigger", Vector2(370, 62), Vector2.UP],
		["clearing", "SouthExitTrigger", Vector2(260, 306), Vector2.DOWN],
		["clearing", "SouthExitTrigger", Vector2(380, 306), Vector2.DOWN],
		["glade", "RightExitTrigger", Vector2(586, 156), Vector2.RIGHT],
		["meadow", "NorthExitTrigger", Vector2(546, 56), Vector2.UP],
		["river", "RightExitTrigger", Vector2(902, 169), Vector2.RIGHT],
	]
	var input := tree().root.get_node("InputSource")
	Keeper.reset()
	Keeper.bridge_repaired = true
	Keeper.chapel_restored = true
	for route in routes:
		var scene = await in_tree(load("res://scenes/%s.tscn" % route[0]))
		var player: CharacterBody2D = scene.get_node("Player")
		var exit_area: Area2D = scene.get_node(route[1])
		player.position = route[2]
		await physics_frames(2)
		var label := "%s from %s" % [route[0], route[2]]
		assert_eq(player.position, route[2], label + " starts clear of solids")
		assert_false(scene._leaving, label + " starts outside the exit")
		input.set_touch_vector(route[3])
		for tick in 40:
			await physics_frames()
			if scene._leaving:
				break
		input.set_touch_vector(Vector2.ZERO)
		assert_true(scene._leaving and exit_area.overlaps_body(player), label + " catches Leaf")
		assert_true(Rect2(Vector2.ZERO, scene.get_meta("area_size")).has_point(player.position), label + " stays inside the map")
		scene.free()
		Forest.return_spawn = Vector2.ZERO
		Player.carried_facing = Vector2.ZERO
	Keeper.reset()


func test_perimeters_have_no_unguarded_lanes() -> void:
	# Sample each pixel along the perimeter using the actual physics world.
	# Movement from an already embedded starting point is not a valid route.
	Keeper.reset()
	Keeper.bridge_repaired = true
	Keeper.chapel_restored = true
	for file in DirAccess.get_files_at("res://scenes"):
		if not file.ends_with(".tscn") or file in ["main.tscn", "player.tscn"]:
			continue
		var scene = await in_tree(load("res://scenes/" + file))
		await physics_frames()
		var bounds: Rect2
		if scene.has_meta("area_size"):
			bounds = Rect2(Vector2.ZERO, scene.get_meta("area_size"))
		else:
			bounds = scene.camera_limits()
		for normal in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_check_side(scene, bounds, normal)
		scene.free()
	Keeper.reset()


func _check_side(scene: Node2D, bounds: Rect2, normal: Vector2) -> void:
	var player: CharacterBody2D = scene.get_node("Player")
	var feet: CollisionShape2D = player.get_node("CollisionShape2D")
	var space := player.get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.exclude = [player.get_rid()]
	query.collision_mask = player.collision_mask
	var along := normal.orthogonal().abs()
	var corner := bounds.position + bounds.size * normal.clamp(Vector2.ZERO, Vector2.ONE)
	var motion := normal * 48.0
	var exits: Array[CollisionShape2D] = []
	for area in scene.get_children():
		if area is Area2D and area.monitoring and area.collision_mask & player.collision_layer:
			var shape: CollisionShape2D = area.get_node("CollisionShape2D")
			if not shape.disabled:
				exits.append(shape)
	for i in int(bounds.size.dot(along)):
		var start := Transform2D(0, corner + along * i - motion)
		query.transform = start * feet.transform
		if not bounds.encloses(query.transform * feet.shape.get_rect()):
			continue
		if not space.intersect_shape(query, 1).is_empty():
			continue
		if player.test_move(start, motion):
			continue
		var guarded := false
		for exit_shape in exits:
			if feet.shape.collide_with_motion(query.transform, motion, exit_shape.shape, exit_shape.global_transform, Vector2.ZERO):
				guarded = true
				break
		assert_true(guarded, "%s can escape from %s toward %s without a trigger" % [scene.name, start.origin, normal])
		if not guarded:
			return
