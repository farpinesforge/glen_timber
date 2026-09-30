extends "res://tests/case.gd"

## Tests for the input abstraction. This is the layer that makes the same
## gameplay code work with a keyboard and with a phone touchscreen, so it is
## worth having covered from the start.

func _make_source():
	return load("res://scripts/input_source.gd").new()


func test_idle_by_default() -> void:
	var source = _make_source()
	assert_eq(source.get_move_vector(), Vector2.ZERO, "no input means no movement")


func test_touch_vector_is_used() -> void:
	var source = _make_source()
	source.set_touch_vector(Vector2(1, 0))
	assert_eq(source.get_move_vector(), Vector2.RIGHT, "touch input drives movement")


func test_touch_vector_is_normalised() -> void:
	var source = _make_source()
	source.set_touch_vector(Vector2(3, 4))
	assert_almost_eq(source.get_move_vector().length(), 1.0, "direction is a unit vector")


func test_releasing_touch_returns_to_idle() -> void:
	var source = _make_source()
	source.set_touch_vector(Vector2(0, 1))
	source.set_touch_vector(Vector2.ZERO)
	assert_eq(source.get_move_vector(), Vector2.ZERO, "released joystick means idle")


func test_blocked_input_is_ignored() -> void:
	var source = _make_source()
	source.set_touch_vector(Vector2(1, 0))
	source.set_touch_attack(true)
	source.set_blocked(true)
	assert_eq(source.get_move_vector(), Vector2.ZERO, "a fade ignores the stick")
	assert_false(source.is_attack_just_pressed(), "a fade ignores the attack button")


func test_touch_attack_fires_once_per_press() -> void:
	var source = _make_source()
	source.set_touch_attack(true)
	assert_true(source.is_attack_just_pressed(), "first read after press fires")
	assert_false(source.is_attack_just_pressed(), "held button does not refire")
