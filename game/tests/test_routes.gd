extends "res://tests/case.gd"

## Search the live physics space. This sampling grid is only for tests.
## Sweeps between samples catch thin obstacles. Stop at transition areas so
## an apparent route cannot require walking through another active doorway.
const Keeper = preload("res://scripts/keeper.gd")
const STEP := 8


# Independent expectations. Never derive these from the scene handlers.
const LINKS := {
	"cabin": {"RightExitTrigger": "forest", "DoorExitTrigger": "cabin_interior"},
	"cabin_interior": {"DoorExitTrigger": "cabin"},
	"chapel_garden": {"DoorExitTrigger": "chapel_interior"},
	"chapel_interior": {"DoorExitTrigger": "glade", "BackExitTrigger": "chapel_garden"},
	"clearing": {"SouthExitTrigger": "forest"},
	"forest": {
		"NorthExitTrigger": "village", "CabinExitTrigger": "cabin",
		"RiverExitTrigger": "river", "MeadowExitTrigger": "meadow",
		"GladeExitTrigger": "glade", "ClearingExitTrigger": "clearing",
	},
	"glade": {"ChapelDoor": "chapel_interior", "RightExitTrigger": "forest"},
	"house_center_interior": {"DoorExitTrigger": "village"},
	"house_east_interior": {"DoorExitTrigger": "village"},
	"house_west_interior": {"DoorExitTrigger": "village"},
	"hut_b_interior": {"DoorExitTrigger": "lakeside"},
	"hut_interior": {"DoorExitTrigger": "lakeside"},
	"inn": {"DoorExitTrigger": "village_green"},
	"island": {"DoorExitTrigger": "lakeside"},
	"lakeside": {
		"HutDoorA": "hut_interior", "HutDoorB": "hut_b_interior",
		"LeftExitTrigger": "river", "BoatExitTrigger": "island",
	},
	"meadow": {"NorthExitTrigger": "forest"},
	"overlook": {"SouthExitTrigger": "village_green"},
	"river": {"LeftExitTrigger": "forest", "RightExitTrigger": "lakeside"},
	"village": {
		"SouthExitTrigger": "forest", "NorthExitTrigger": "village_green",
		"HouseDoorWest": "house_west_interior", "HouseDoorCenter": "house_center_interior",
		"HouseDoorEast": "house_east_interior",
	},
	"village_green": {"SouthExitTrigger": "village", "NorthExitTrigger": "overlook", "DoorExitTrigger": "inn"},
}


func test_restored_world_has_a_route_to_every_exit() -> void:
	Keeper.reset()
	Keeper.felled.append_array(["small_1", "small_2", "small_3", "large_1", "large_2"])
	Keeper.east_door_open = true
	Keeper.center_door_open = true
	Keeper.clearing_walk = true
	Keeper.chapel_open = true
	Keeper.bridge_repaired = true
	Keeper.dock_repaired = true
	Keeper.chapel_restored = true
	Keeper.hut_b_open = true
	var saved := Keeper.signature()
	Keeper.reset()
	assert_true(Keeper.restore_text(saved), "restore the open routes from in-memory facts")
	var files := DirAccess.get_files_at("res://scenes")
	for file in files:
		if file.ends_with(".tscn") and file not in ["main.tscn", "player.tscn"]:
			assert_true(LINKS.has(file.get_basename()), file + " needs expected destinations")
	for place in LINKS:
		var path := "res://scenes/%s.tscn" % place
		assert_true(files.has(place + ".tscn"), path + " exists")
		if not files.has(place + ".tscn"):
			continue
		var packed: PackedScene = load(path)
		var scene := await in_tree(packed)
		await physics_frames()
		var targets := _exits(scene)
		var reached := _reachable(scene, targets)
		scene.free()
		for id in targets:
			assert_true(LINKS[place].has(id), "%s/%s needs a destination" % [place, id])
		for id in LINKS[place]:
			var label := "%s/%s" % [place, id]
			assert_true(reached.has(id), label + " needs a walkable approach")
			if reached.has(id):
				await _walk_last_step(packed, reached[id], LINKS[place][id], label)
	Keeper.reset()


func _walk_last_step(packed: PackedScene, approach: Array, destination: String, label: String) -> void:
	# Recreate the scene for each exit so earlier departures cannot lock it.
	var scene := await in_tree(packed)
	var input := tree().root.get_node("InputSource")
	var fade := tree().root.get_node("SceneFade")
	var requests: Array[String] = []
	var observe := func(path: String): requests.append(path)
	fade.headless_transition.connect(observe)
	var player: CharacterBody2D = scene.get_node("Player")
	player.position = approach[0]
	await physics_frames(2)
	assert_eq(player.position, approach[0], label + " approach stays clear")
	assert_true(requests.is_empty(), label + " starts outside the trigger")
	input.set_touch_vector(approach[1])
	for tick in 8:
		await physics_frames()
		if not requests.is_empty():
			break
	input.set_touch_vector(Vector2.ZERO)
	fade.headless_transition.disconnect(observe)
	assert_eq(requests, ["res://scenes/%s.tscn" % destination], label + " requested destination")
	scene.free()
	# Consume the actual pending return, just as the scene swap would.
	for path in requests:
		if ResourceLoader.exists(path):
			var arrived := await in_tree(load(path))
			var initial: Vector2 = arrived.get_node("Player").position
			await physics_frames(2)
			assert_eq(arrived.get_node("Player").position, initial, label + " arrival stays still")
			assert_false(arrived.get("_leaving"), label + " does not bounce")
			arrived.free()


func test_closed_crossings_have_no_thin_bypass() -> void:
	# The coarse route search can miss a lane narrower than its sample step.
	# Sweep every pixel including the seams between the gate and its banks.
	Keeper.reset()
	for entry in [
		["river", Vector2(378, 150), Vector2.DOWN, 90, Vector2(160, 0)],
		["clearing", Vector2(260, 208), Vector2.RIGHT, 120, Vector2(0, -100)],
		["chapel_interior", Vector2(244, 64), Vector2.RIGHT, 152, Vector2(0, -66)],
		["forest", Vector2(592, 252), Vector2.RIGHT, 112, Vector2(0, -124)],
	]:
		var scene := await in_tree(load("res://scenes/%s.tscn" % entry[0]))
		await physics_frames()
		var player: CharacterBody2D = scene.get_node("Player")
		for offset in range(entry[3] + 1):
			var at: Vector2 = entry[1] + entry[2] * offset
			var blocked := player.test_move(Transform2D(0, at), entry[4])
			assert_true(blocked, "%s has an open lane from %s before repair" % [entry[0], at])
			if not blocked:
				break
		scene.free()



func test_physical_gates_hold_until_the_last_requirement() -> void:
	Keeper.reset()
	for file in ["river", "clearing", "chapel_interior", "forest"]:
		var scene = await in_tree(load("res://scenes/%s.tscn" % file))
		await physics_frames()
		var goal: Vector2
		match file:
			"river": goal = Vector2(560, 196)
			"clearing": goal = Vector2(320, 104)
			"chapel_interior": goal = Vector2(320, 12)
			"forest": goal = Vector2(650, 144)
		# Only the checkpoint matters here. Treat exits as walkable to give
		# a potential bypass every chance of getting through the blocker.
		assert_false(_can_reach(scene, goal), file + " cannot bypass the unfinished crossing")
		if file == "forest":
			Keeper.axe = "improved"
			var player := scene.get_node("Player")
			player.position = scene.work_position("large_1")
			scene.try_use()
			await physics_frames(2)
			assert_eq(Keeper.large_logs, 1, "exactly one blocker removed")
			assert_false(_can_reach(scene, goal), "one tree still blocks the spur")
			player.position = scene.work_position("large_2")
			scene.try_use()
			await physics_frames(2)
			assert_true(_can_reach(scene, goal), "both trees gone opens the spur")
		scene.free()
	Keeper.reset()


func _can_reach(scene: Node2D, point: Vector2) -> bool:
	return _reachable(scene, {"goal": Rect2(point - Vector2(4, 4), Vector2(8, 8))}).has("goal")


func _exits(scene: Node2D) -> Dictionary:
	var targets := {}
	for area in scene.get_children():
		if not area is Area2D:
			continue
		var hit: CollisionShape2D = area.get_node("CollisionShape2D")
		var label := "%s/%s" % [scene.name, area.name]
		assert_true(area.monitoring and area.collision_mask & 2 and not hit.disabled, label + " detects Leaf")
		assert_false(area.body_entered.get_connections().is_empty(), label + " handles entry")
		targets[area.name] = hit.global_transform * hit.shape.get_rect()
	return targets


func _reachable(scene: Node2D, targets: Dictionary) -> Dictionary:
	var player: CharacterBody2D = scene.get_node("Player")
	var feet: CollisionShape2D = player.get_node("CollisionShape2D")
	var local_rect := feet.transform * feet.shape.get_rect()
	var bounds: Rect2
	if scene.has_meta("area_size"):
		bounds = Rect2(Vector2.ZERO, scene.get_meta("area_size"))
	else:
		bounds = scene.camera_limits()
	var todo: Array[Vector2] = [player.global_position]
	var visited := {}
	visited[player.global_position] = [player.global_position, Vector2.ZERO]
	var reached := {}
	while not todo.is_empty() and reached.size() < targets.size():
		var at: Vector2 = todo.pop_back()
		var footprint := Rect2(at + local_rect.position, local_rect.size)
		var leaving := false
		for id in targets:
			if footprint.intersects(targets[id], true):
				reached[id] = visited[at]
				leaving = true
		if leaving:
			continue
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var motion: Vector2 = direction * STEP
			var next := at + motion
			if visited.has(next) or not bounds.encloses(Rect2(next + local_rect.position, local_rect.size)):
				continue
			if not player.test_move(Transform2D(0, at), motion):
				visited[next] = [at, direction]
				todo.append(next)
	return reached
