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


func test_the_east_door_takes_nine_boards_and_the_iron_improves_the_axe() -> void:
	Keeper.reset()
	Keeper.boards = 8
	var village = await in_tree(load("res://scenes/village.tscn"))
	var player = village.get_node("Player")
	player.position = village.work_position("east_door")
	await physics_frames(2)
	assert_false(village._leaving, "a shut door does not open when he walks into it")
	assert_eq(village.action_prompt(), "Need 9 boards", "eight boards are not enough")
	village.try_use()
	assert_false(Keeper.east_door_open, "the door stays shut")
	Keeper.boards = 9
	assert_eq(village.action_prompt(), "Fix the door", "nine boards fix the east cottage")
	village.try_use()
	assert_true(Keeper.east_door_open, "the east door is open")
	assert_eq(Keeper.boards, 0, "the repair spends the boards")
	player.position = village.work_position("east_door") + Vector2(0, 80)
	await physics_frames(1)
	player.position = village.work_position("east_door")
	await physics_frames(2)
	assert_true(village._leaving, "the open door leads inside")
	village.queue_free()

	var interior = await in_tree(load("res://scenes/house_east_interior.tscn"))
	assert_eq(interior.get_meta("area_size"), Vector2(640, 360), "the east cottage is one screen")
	assert_true(str(interior.get_node("Iron").texture.resource_path).ends_with("iron.png"), "the better iron is the iron picture")
	interior.get_node("Player").position = interior.work_position("iron")
	assert_eq(interior.action_prompt(), "Take the iron", "the iron can be taken")
	interior.try_use()
	assert_true(Keeper.has_better_iron, "he is carrying the better iron")
	assert_false(interior.get_node("Iron").visible, "the iron is no longer on the floor")
	interior.queue_free()

	Keeper.axe = "restored"
	Keeper.forge_lit = true
	var yard = await in_tree(load("res://scenes/cabin.tscn"))
	_stand(yard, "forge")
	assert_eq(yard.action_prompt(), "Improve the axe", "the forge can take the better iron")
	yard.try_use()
	assert_eq(Keeper.axe, "improved", "the axe is improved once")
	assert_false(Keeper.has_better_iron, "the better iron is spent")
	assert_true(_carried(yard, "Axe").ends_with("axe_restored.png"), "the improved axe keeps the restored picture")
	_stand(yard, "small_1")
	assert_eq(yard.action_prompt(), "Chop", "the improved axe still cuts a small tree")
	yard.try_use()
	assert_eq(Keeper.logs, 1, "the small tree still becomes a log")
	yard.queue_free()


func test_two_larger_trees_block_the_clearing_until_the_axe_is_improved() -> void:
	Keeper.reset()
	var forest = await in_tree(load("res://scenes/forest.tscn"))
	var player = forest.get_node("Player")
	player.position = forest.work_position("large_1")
	assert_eq(forest.action_prompt(), "Need an axe", "the larger trees need an axe")
	Keeper.axe = "restored"
	forest._refresh_prompt()
	assert_eq(forest.action_prompt(), "The axe is too small", "the restored axe cannot cut them")
	forest.try_use()
	assert_eq(Keeper.large_logs, 0, "a restored axe takes no large log")
	assert_false(forest.path_is_open(), "both trees are still standing")
	player.position = Vector2(650, 268)
	assert_true(player.test_move(player.global_transform, Vector2(0, -118)), "the trees block the spur")
	player.position = forest.get_node("ClearingExitTrigger").position + Vector2(0, 50)
	await physics_frames(1)
	player.position = forest.get_node("ClearingExitTrigger").position
	await physics_frames(2)
	assert_false(forest._leaving, "the clearing stays shut")
	Keeper.axe = "improved"
	player.position = forest.work_position("large_1")
	forest._refresh_prompt()
	assert_eq(forest.action_prompt(), "Chop", "the improved axe can cut the first tree")
	forest.try_use()
	player.position = forest.work_position("large_2")
	forest.try_use()
	assert_true(forest.path_is_open(), "both trees are down")
	assert_eq(Keeper.large_logs, 2, "two large trees, two logs")
	await physics_frames(2)
	player.position = Vector2(650, 268)
	assert_false(player.test_move(player.global_transform, Vector2(0, -118)), "the spur is open")
	player.position = forest.get_node("ClearingExitTrigger").position + Vector2(0, 50)
	await physics_frames(1)
	player.position = forest.get_node("ClearingExitTrigger").position
	await physics_frames(2)
	assert_true(forest._leaving, "the open spur enters the clearing")
	forest.queue_free()

	var yard = await in_tree(load("res://scenes/cabin.tscn"))
	_stand(yard, "saw")
	yard.try_use()
	assert_eq(Keeper.large_logs, 1, "one large log is sawn")
	assert_eq(Keeper.boards, 6, "a large log is six boards")
	yard.queue_free()

	var clearing = await in_tree(load("res://scenes/clearing.tscn"))
	assert_eq(clearing.get_meta("area_size"), Vector2(640, 360), "the clearing is one screen")
	clearing.get_node("Player").position = clearing.get_node("SouthExitTrigger").position
	await physics_frames(2)
	assert_true(clearing._leaving, "the south edge returns to the forest")
	var forest_script: Script = load("res://scripts/forest.gd")
	assert_eq(forest_script.return_spawn, forest_script.CLEARING_RETURN, "the return stands on the spur")
	clearing.queue_free()
