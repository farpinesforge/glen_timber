extends "res://tests/case.gd"


func _player():
	return load("res://scripts/player.gd").new()


func test_speed_defaults_to_a_walkable_value() -> void:
	var player = _player()
	assert_almost_eq(player.speed, 120.0, "default speed is exported and sane")


func test_idle_keeps_current_facing() -> void:
	var player = _player()
	var kept: Vector2 = player.facing_from_move(Vector2.ZERO, Vector2.LEFT)
	assert_eq(kept, Vector2.LEFT, "no input does not reset facing")


func test_move_updates_facing() -> void:
	var player = _player()
	var facing: Vector2 = player.facing_from_move(Vector2.RIGHT, Vector2.DOWN)
	assert_eq(facing, Vector2.RIGHT, "walking right faces right")


func test_diagonal_facing_is_normalised() -> void:
	var player = _player()
	var facing: Vector2 = player.facing_from_move(Vector2(1, 1), Vector2.DOWN)
	assert_almost_eq(facing.length(), 1.0, "diagonal facing is a unit vector")


func test_sword_reaches_in_the_facing_direction() -> void:
	var player = _player()
	var offset: Vector2 = player.sword_offset(Vector2.RIGHT, 18.0)
	assert_eq(offset, Vector2(18, 0), "sword extends to the right")
