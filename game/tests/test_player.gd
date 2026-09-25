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


func test_cardinals_pick_the_matching_idle_pose() -> void:
	var player = _player()
	assert_eq(player.pose_from_facing(Vector2.DOWN), player.POSE_DOWN, "south is front")
	assert_eq(player.pose_from_facing(Vector2.UP), player.POSE_UP, "north is back")
	assert_eq(player.pose_from_facing(Vector2.RIGHT), player.POSE_SIDE, "east is side")
	assert_eq(player.pose_from_facing(Vector2.LEFT), player.POSE_SIDE, "west is side")


func test_diagonals_use_three_quarter_poses() -> void:
	var player = _player()
	assert_eq(player.pose_from_facing(Vector2(1, 1)), player.POSE_THREE_QUARTER_TOWARD, "down-right")
	assert_eq(player.pose_from_facing(Vector2(-1, -1)), player.POSE_THREE_QUARTER_AWAY, "up-left")


func test_left_hemisphere_flips_the_side_views() -> void:
	var player = _player()
	assert_false(player.flip_from_facing(Vector2.RIGHT), "right is the painted side")
	assert_true(player.flip_from_facing(Vector2.LEFT), "left is a flip")
	assert_true(player.flip_from_facing(Vector2(-1, 1)), "down-left flips")
	assert_false(player.flip_from_facing(Vector2(1, -1)), "up-right does not flip")


func test_facing_sheet_is_five_even_cells() -> void:
	var tex: Texture2D = load("res://assets/sprites/player_facing.png")
	assert_true(tex != null, "player_facing.png imports")
	if tex == null:
		return
	assert_eq(tex.get_width(), 160, "five 32px cells")
	assert_eq(tex.get_height(), 48, "2× the 16×24 bible cell")
