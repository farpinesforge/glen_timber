extends RefCounted

## Base class for headless tests.
##
## Subclass it with `extends "res://tests/case.gd"`, add methods whose names
## start with `test_`, and call the assertion helpers. `run_tests.gd` discovers
## and runs them. This file is deliberately not named `test_*` so the runner
## does not try to execute the base class itself.
##
## A test may `await`. Nothing physical happens inside the runner's first
## call, so a signal such as `body_entered` will not have fired yet. To test
## real behaviour, add the scene to the tree and let frames run:
##
##     func test_walking_south_leaves_the_village() -> void:
##         var village := await in_tree(load("res://scenes/village.tscn"))
##         village.get_node("Player").position = Vector2(512, 384)
##         await physics_frames(2)
##         assert_true(..., "the exit fired")
##
## Autoloads such as `InputSource` ARE available under `godot --script`.

var failures: Array[String] = []
var assertions: int = 0


func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func physics_frames(count: int = 1) -> void:
	## Let the physics server tick. Signals fire between frames, not inside
	## the call that set them up.
	for _i in count:
		await tree().physics_frame


func in_tree(packed: PackedScene) -> Node:
	## Instantiate a scene, put it in the tree, and let _ready settle.
	var scene := packed.instantiate()
	tree().root.add_child(scene)
	await physics_frames(1)
	return scene


func assert_true(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append("expected true: %s" % message)


func assert_false(condition: bool, message: String) -> void:
	assert_true(not condition, message)


func assert_eq(actual, expected, message: String) -> void:
	assertions += 1
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func assert_almost_eq(actual: float, expected: float, message: String, tolerance: float = 0.001) -> void:
	assertions += 1
	if absf(actual - expected) > tolerance:
		failures.append("%s: expected ~%f, got %f" % [message, expected, actual])
