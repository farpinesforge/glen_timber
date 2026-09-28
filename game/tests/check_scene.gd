extends SceneTree

## Scene smoke check. Proves a scene is playable, not merely parseable.
##
##     godot --headless --path game --script res://tests/check_scene.gd -- res://scenes/forest.tscn
##
## The boot check only loads the main scene, so a broken side scene passes it.
## Every failure below is one that shipped as "done" at least once.

const PLAYER_LAYER := 2
const DESIGN_SIZE := Vector2(640, 360)
const TRIGGER_NAMES := ["trigger", "exit", "entrance", "door", "interact"]
const SCENE_PATH := "\"(res://[^\"]+\\.tscn)\""

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Usage: --script res://tests/check_scene.gd -- res://scenes/<name>.tscn")
		quit(2)
		return

	for path in args:
		_check_scene(path)

	print("")
	if failures.is_empty():
		print("SCENE CHECK PASSED: %d of %d passed." % [checks, checks])
		quit(0)
	else:
		print("SCENE CHECK FAILED: %d of %d failed." % [failures.size(), checks])
		quit(1)


func _ok(label: String) -> void:
	checks += 1
	print("  PASS  %s" % label)


func _fail(label: String, detail: String) -> void:
	checks += 1
	failures.append(label)
	print("  FAIL  %s" % label)
	print("        %s" % detail)


func _check_scene(path: String) -> void:
	print("%s" % path)

	if not ResourceLoader.exists(path):
		_fail("scene exists", "%s is not in the project" % path)
		return

	var packed := load(path) as PackedScene
	if packed == null:
		_fail("scene loads", "%s did not load as a PackedScene" % path)
		return
	_ok("scene loads")

	var scene := packed.instantiate()
	if scene == null:
		_fail("scene instantiates", "instantiate() returned null")
		return
	_ok("scene instantiates")

	root.add_child(scene)

	_check_scene_paths(scene, path)
	var player := _find_player(scene)
	if player != null:
		_check_camera(scene, player)
		_check_player_inside_area(scene, player)
		_check_player_clear_of_triggers(scene, player)
	_check_triggers(scene)

	scene.queue_free()


func _find_player(scene: Node) -> Node2D:
	for node in _walk(scene):
		if node is CharacterBody2D and node.collision_layer & PLAYER_LAYER:
			return node
	return null


func _check_camera(scene: Node, player: Node2D) -> void:
	## A scene bigger than one screen needs a camera, or the view never moves
	## to the player and the scene renders as empty background. A fixed
	## single-screen room is already fully visible and does not need one.
	var area := _play_area(scene)
	if area.size.x <= DESIGN_SIZE.x and area.size.y <= DESIGN_SIZE.y:
		return

	var cameras: Array[Node] = []
	for node in _walk(scene):
		if node is Camera2D and node.enabled:
			cameras.append(node)

	if cameras.is_empty():
		_fail(
			"a camera follows the player",
			"no enabled Camera2D in this scene, so the view never moves to the "
			+ "player and the scene renders as empty background"
		)
		return

	for camera in cameras:
		if player == camera or player.is_ancestor_of(camera):
			_ok("a camera follows the player")
			return
	_fail(
		"a camera follows the player",
		"the only camera is not under the player, so the view does not follow it"
	)


func _play_area(scene: Node) -> Rect2:
	if scene.has_meta("area_size"):
		return Rect2(Vector2.ZERO, scene.get_meta("area_size"))
	if scene.has_method("camera_limits"):
		return scene.camera_limits()
	return Rect2()


func _check_player_inside_area(scene: Node, player: Node2D) -> void:
	## A player parked outside the play area is invisible on load.
	var area := _play_area(scene)
	if area.size == Vector2.ZERO:
		return
	if area.has_point(player.position):
		_ok("the player starts inside the play area")
		return
	_fail(
		"the player starts inside the play area",
		"player is at %s, outside %s, so it is off screen on load" % [player.position, area]
	)


func _check_player_clear_of_triggers(scene: Node, player: Node2D) -> void:
	## A player who spawns on an exit is sent straight back out. Two areas
	## that do this to each other bounce the player between them forever.
	for node in _walk(scene):
		if not (node is Area2D) or node.owner != scene:
			continue
		if not _looks_like_a_trigger(node.name):
			continue
		var shape := _rect_of(node)
		if shape == Rect2():
			continue
		var label := "the player does not start on %s" % node.name
		if shape.has_point(player.position):
			_fail(
				label,
				"the player spawns inside %s at %s, so entering this scene "
					% [node.name, player.position]
				+ "fires the exit immediately"
			)
		else:
			_ok(label)


func _rect_of(area: Area2D) -> Rect2:
	for child in area.get_children():
		if not (child is CollisionShape2D):
			continue
		var box := child.shape as RectangleShape2D
		if box == null:
			continue
		var centre: Vector2 = area.position + child.position
		return Rect2(centre - box.size * 0.5, box.size)
	return Rect2()


func _check_triggers(scene: Node) -> void:
	## An Area2D that must notice the player needs the player's layer in its mask.
	for node in _walk(scene):
		if not (node is Area2D) or node.owner != scene:
			continue
		if not _looks_like_a_trigger(node.name):
			continue
		var label := "%s can detect the player" % node.name
		if node.collision_mask & PLAYER_LAYER:
			_ok(label)
		else:
			_fail(
				label,
				"collision_mask is %d. The player body is layer %d, so body_entered never fires."
					% [node.collision_mask, PLAYER_LAYER]
			)


func _check_scene_paths(scene: Node, path: String) -> void:
	## A transition to a scene that does not exist fails only when walked into.
	var script: Script = scene.get_script()
	if script == null:
		return
	var source: String = script.resource_path
	if source.is_empty() or not FileAccess.file_exists(source):
		return
	var text := FileAccess.get_file_as_string(source)
	var finder := RegEx.new()
	finder.compile(SCENE_PATH)
	for found in finder.search_all(text):
		var target := found.get_string(1)
		var label := "%s exists" % target
		if ResourceLoader.exists(target):
			_ok(label)
		else:
			_fail(label, "%s loads a scene that is not in the project" % source)


func _looks_like_a_trigger(name: String) -> bool:
	var lowered := name.to_lower()
	for word in TRIGGER_NAMES:
		if lowered.contains(word):
			return true
	return false


func _walk(node: Node) -> Array[Node]:
	var found: Array[Node] = [node]
	for child in node.get_children():
		found.append_array(_walk(child))
	return found
