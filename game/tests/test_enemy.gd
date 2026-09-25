extends "res://tests/case.gd"


func _goblin():
	return load("res://scripts/enemy.gd").new()


func test_goblin_starts_alive() -> void:
	var goblin = _goblin()
	assert_false(goblin.is_dead(), "fresh goblin has hp")
	assert_eq(goblin.hp, 1, "one-hit goblin as the bible specifies")


func test_one_hit_kills() -> void:
	var goblin = _goblin()
	goblin.take_damage(1)
	assert_true(goblin.is_dead(), "one point of damage is enough")


func test_zero_damage_does_not_kill() -> void:
	var goblin = _goblin()
	goblin.take_damage(0)
	assert_false(goblin.is_dead(), "a graze of 0 leaves it standing")
