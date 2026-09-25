extends "res://tests/case.gd"


func test_bible_colours_are_the_ones_in_code() -> void:
	var palette = load("res://scripts/palette.gd")
	assert_eq(palette.PLAYER.to_html(false), "3d7ea6", "player matches the bible")
	assert_eq(palette.ENEMY.to_html(false), "c44536", "goblin matches the bible")
	assert_eq(palette.SWORD.to_html(false), "f4d35e", "sword matches the bible")
	assert_eq(palette.FLOOR.to_html(false), "4a9c5c", "floor matches the bible")
	assert_eq(palette.WALL.to_html(false), "6b5344", "wall matches the bible")
