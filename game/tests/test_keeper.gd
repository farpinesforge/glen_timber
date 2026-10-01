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


func test_the_thumb_stick_comes_with_leaf() -> void:
	var yard = await _yard()
	assert_true(yard.get_node_or_null("Player/Stick/StickBase") != null, "the yard has the thumb stick")
	assert_true(yard.get_node_or_null("Player/Use/UseButton") != null, "the right thumb has Use")
	var line: Label = yard.get_node("Player/Message/Panel/Line")
	assert_eq(line.text, "WASD or stick to walk. Space to use.", "the hint sits in the message panel")
	var backing = yard.get_node("Player/Message/Panel").get_theme_stylebox("panel")
	assert_eq(backing.bg_color, Color("#3a2a20", 0.88), "the message has a dark backing")
	_stand(yard, "axe")
	yard._refresh_prompt()
	assert_eq(line.text, "Take the rusty axe", "the action replaces the hint")
	assert_false(yard.get_node("Player/CarryHud/Plate").visible, "empty hands leave the carry panel hidden")
	yard.queue_free()
	for path in ["res://scenes/village.tscn", "res://scenes/forest.tscn", "res://scenes/inn.tscn"]:
		var place = await in_tree(load(path))
		assert_true(place.get_node_or_null("Player/Stick/StickBase") != null, path + " has the thumb stick")
		assert_true(place.get_node_or_null("Player/Use/UseButton") != null, path + " has Use")
		assert_eq(place.get_node_or_null("HUD/StickBase"), null, path + " does not draw a second stick")
		assert_eq(place.get_node_or_null("HUD/Hint"), null, path + " does not draw a second message")
		place.queue_free()


func test_the_things_on_the_ground_are_their_pictures() -> void:
	var yard = await _yard()
	assert_true(_picture(yard, "Axe").ends_with("axe_rusty.png"), "the axe on the ground is its picture")
	assert_true(_picture(yard, "Stones").ends_with("stones.png"), "the stones on the ground are their picture")
	assert_true(_picture(yard, "Iron").ends_with("iron.png"), "the iron on the ground is its picture")
	yard.queue_free()


func test_the_corner_shows_what_he_is_carrying() -> void:
	var yard = await _yard()
	assert_eq(yard.get_node_or_null("Player/CarryHud/Plate/Bar/Axe"), null, "empty hands show nothing")
	_stand(yard, "axe")
	yard.try_use()
	assert_true(_carried(yard, "Axe").ends_with("axe_rusty.png"), "the rusty axe is in the corner")
	assert_false(yard.get_node("Axe").visible, "the axe is no longer on the ground")
	_stand(yard, "stones")
	yard.try_use()
	_stand(yard, "iron")
	yard.try_use()
	assert_true(_carried(yard, "Stones").ends_with("stones.png"), "the stones are in the corner")
	assert_true(_carried(yard, "Iron").ends_with("iron.png"), "the iron is in the corner")
	_stand(yard, "forge")
	yard.try_use()
	assert_true(_carried(yard, "Axe").ends_with("axe_restored.png"), "the restored axe replaces the rusty one")
	assert_eq(yard.get_node_or_null("Player/CarryHud/Plate/Bar/Stones"), null, "spent stones leave the corner")
	assert_eq(yard.get_node_or_null("Player/CarryHud/Plate/Bar/Iron"), null, "spent iron leaves the corner")
	for id in ["small_1", "small_2", "small_3"]:
		_stand(yard, id)
		yard.try_use()
	assert_eq(_count(yard, "Logs"), "3", "three logs show their count")
	_stand(yard, "saw")
	yard.try_use()
	assert_eq(_count(yard, "Logs"), "2", "sawing spends a log")
	assert_eq(_count(yard, "Boards"), "3", "boards show their count")
	yard.queue_free()


func _picture(yard, node_name: String) -> String:
	return str(yard.get_node(node_name).texture.resource_path)


func _carried(yard, id: String) -> String:
	var node = yard.get_node("Player/CarryHud/Plate/Bar/" + id)
	if node is TextureRect:
		return str(node.texture.resource_path)
	return str(node.get_child(0).texture.resource_path)


func _count(yard, id: String) -> String:
	return yard.get_node("Player/CarryHud/Plate/Bar/" + id + "/Count").text


func _stand(yard, id: String) -> void:
	yard.get_node("Player").position = yard.work_position(id)
