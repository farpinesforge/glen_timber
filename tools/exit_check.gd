extends Node

## Installed only in a disposable project by prepare_exit_check.py.
const Keeper = preload("res://scripts/keeper.gd")
const ROUTES := [
	["forest", Vector2(128, 260), Vector2.LEFT, "cabin", Vector2(596, 180)],
	["clearing", Vector2(260, 306), Vector2.DOWN, "forest", Vector2(650, 268)],
	["glade", Vector2(586, 156), Vector2.RIGHT, "forest", Vector2(132, 815)],
	["meadow", Vector2(546, 56), Vector2.UP, "forest", Vector2(365, 922)],
	["river", Vector2(902, 169), Vector2.RIGHT, "lakeside", Vector2(44, 196)],
	["chapel_interior", Vector2(270, 62), Vector2.UP, "chapel_garden", Vector2(320, 280)],
]

func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("glen-exits-"):
		push_error("Refusing to run outside a staged project")
		get_tree().quit(1)
		return
	call_deferred("_run")


func _run() -> void:
	print("Exit check output ", OS.get_user_data_dir())
	Keeper.bridge_repaired = true
	Keeper.chapel_restored = true
	Keeper.felled.append_array(["large_1", "large_2"])
	for size in [Vector2i(640, 360), Vector2i(1280, 590)]:
		get_window().size = size
		for route in ROUTES:
			if not await _cross(route, size.x):
				push_error("Exit check failed for %s at %s" % [route[0], size])
				get_tree().quit(1)
				return
	print("EXIT CHECK PASSED")
	get_tree().quit()


func _cross(route: Array, width: int) -> bool:
	var tree := get_tree()
	if tree.change_scene_to_file("res://scenes/%s.tscn" % route[0]) != OK:
		return false
	await tree.scene_changed
	var scene := tree.current_scene
	var player: CharacterBody2D = scene.get_node("Player")
	player.position = route[1]
	if player.has_node("Camera2D"):
		player.get_node("Camera2D").reset_smoothing()
	await tree.physics_frame
	await tree.physics_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	if frame.save_png("user://%s-%d.png" % [route[0], width]) != OK:
		return false
	if player.position != route[1] or scene.get("_leaving"):
		return false
	InputSource.set_touch_vector(route[2])
	for tick in 40:
		await tree.physics_frame
		if tree.current_scene != scene or scene.get("_leaving"):
			break
	InputSource.set_touch_vector(Vector2.ZERO)
	# Include both real fades and enough idle frames to catch a bounce.
	await tree.create_timer(1.0).timeout
	var next := tree.current_scene
	if next == null or next.scene_file_path != "res://scenes/%s.tscn" % route[3]:
		return false
	var arrival := next.get_node("Player")
	print(route[0], " -> ", next.name, " ", arrival.position, " facing ", arrival.facing)
	return not next.get("_leaving") and arrival.facing == route[2] and arrival.position == route[4]
