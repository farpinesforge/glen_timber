extends "res://tests/case.gd"

const Keeper = preload("res://scripts/keeper.gd")


func _yard():
	Keeper.reset()
	return await in_tree(load("res://scenes/cabin.tscn"))


func test_a_loaded_yard_keeps_the_forest_arrival_until_the_game_starts() -> void:
	var yard = await _yard()
	var arrived: Vector2 = yard.get_node("Player").position
	assert_true(arrived.x > 480.0, "a loaded yard still arrives from the forest on the east side")
	assert_eq(Keeper.axe, "none", "he starts with empty hands")
	yard.queue_free()


func test_the_forge_restores_the_axe_and_wakes_up() -> void:
	var yard = await _yard()
	_stand(yard, "axe")
	assert_eq(yard.action_prompt(), "Take the rusty axe", "the axe is lying there")
	yard.try_use()
	_stand(yard, "stones")
	yard.try_use()
	_stand(yard, "iron")
	yard.try_use()
	_stand(yard, "forge")
	assert_eq(yard.action_prompt(), "Restore the axe", "the forge can take the scraps")
	yard.try_use()
	assert_eq(Keeper.axe, "restored", "the axe is restored")
	assert_true(Keeper.forge_lit, "the forge is lit")
	assert_false(Keeper.has_stones, "the stones are spent")
	assert_false(Keeper.has_iron, "the iron is spent")
	assert_eq(yard.get_node("Forge").get_child(1).color, Color("#e0c36a"), "the forge mouth turns gold")
	yard.queue_free()


func test_a_rusty_axe_cannot_cut() -> void:
	var yard = await _yard()
	_stand(yard, "axe")
	yard.try_use()
	_stand(yard, "small_1")
	assert_eq(yard.action_prompt(), "The axe is too rusty", "a rusty axe does not cut")
	yard.try_use()
	assert_eq(Keeper.logs, 0, "no log was cut")
	yard.queue_free()


func test_three_small_trees_become_boards_and_stay_down() -> void:
	var yard = await _yard()
	Keeper.axe = "restored"
	for id in ["small_1", "small_2", "small_3"]:
		_stand(yard, id)
		assert_eq(yard.action_prompt(), "Chop", id)
		yard.try_use()
	assert_eq(Keeper.logs, 3, "three trees, three logs")
	_stand(yard, "saw")
	yard.try_use()
	assert_eq(Keeper.logs, 2, "one log is sawn")
	assert_eq(Keeper.boards, 3, "a small log is three boards")
	yard.queue_free()

	var again = await in_tree(load("res://scenes/cabin.tscn"))
	assert_eq(again.work_position("small_1"), Vector2.ZERO, "a felled tree is not back")
	assert_eq(Keeper.boards, 3, "the boards survived leaving the yard")
	again.queue_free()


func _stand(yard, id: String) -> void:
	yard.get_node("Player").position = yard.work_position(id)
