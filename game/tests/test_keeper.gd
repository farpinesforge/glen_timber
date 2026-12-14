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
	assert_eq(yard.action_prompt(), "Restore the axe with these.", "the forge can take the scraps")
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
	assert_eq(yard.action_prompt(), "Restore it at the forge first.", "a rusty axe does not cut")
	yard.try_use()
	assert_eq(Keeper.logs, 0, "no log was cut")
	yard.queue_free()


func test_three_small_trees_become_boards_and_stay_down() -> void:
	var yard = await _yard()
	Keeper.axe = "restored"
	for id in ["small_1", "small_2", "small_3"]:
		_stand(yard, id)
		assert_eq(yard.action_prompt(), "Chop for a small log.", id)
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
	assert_eq(line.text, "The rusty axe is by the forge.", "the hint names the first step")
	var backing = yard.get_node("Player/Message/Panel").get_theme_stylebox("panel")
	assert_eq(backing.bg_color, Color("#3a2a20", 0.88), "the message has a dark backing")
	assert_eq(backing.border_color, Color("#8b5e3c"), "the hint has a wood edge")
	assert_eq(line.get_theme_font("font").font_name, "Oak", "the message uses the pixel font")
	assert_true(
		line.get_theme_font("font").get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 200.0,
		"the hint has a width"
	)
	var stick: TextureRect = yard.get_node("Player/Stick/StickBase")
	assert_true(str(stick.texture.resource_path).ends_with("stick_ring.png"), "the stick is a stone ring")
	var knob: TextureRect = yard.get_node("Player/Stick/StickBase/Knob")
	assert_true(str(knob.texture.resource_path).ends_with("stick_knob.png"), "the knob is gold")
	var use: TextureRect = yard.get_node("Player/Use/UseButton")
	assert_true(str(use.texture.resource_path).ends_with("use_plate.png"), "Use is a gold plate")
	assert_eq(use.get_node("Caption").text, "Use", "the plate says Use")
	assert_almost_eq(stick.modulate.a, 0.6, "the stick is partly see-through")
	assert_almost_eq(use.modulate.a, 0.6, "Use is partly see-through")
	_stand(yard, "axe")
	yard._refresh_prompt()
	assert_eq(line.text, "Take the rusty axe", "the action replaces the hint")
	assert_eq(
		yard.get_node("Player/Message/Panel").get_theme_stylebox("panel").border_color,
		Color("#e0c36a"),
		"an action turns the edge gold"
	)
	assert_false(yard.get_node("Player/CarryHud/Plate").visible, "empty hands leave the carry panel hidden")
	_stand(yard, "axe")
	yard.try_use()
	yard.get_node("Player").position = Vector2(80, 280)
	yard._refresh_prompt()
	assert_eq(line.text, "Stones and old iron are by the forge.", "taking the axe names the scraps next")
	assert_eq(
		yard.get_node("Player/Message/Panel").get_theme_stylebox("panel").border_color,
		Color("#8b5e3c"),
		"a next step keeps the wood edge"
	)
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
	assert_true(yard.get_node("Player/CarryHud/Plate/Bar/Axe/Slot") != null, "the axe sits in a wood slot")
	var plate = yard.get_node("Player/CarryHud/Plate").get_theme_stylebox("panel")
	assert_eq(plate.bg_color, Color("#3a2a20", 0.88), "the carry row keeps the dark backing")
	assert_eq(plate.border_color, Color("#8b5e3c"), "the carry row has a wood edge")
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
	Keeper.has_wood_hammer = true
	Keeper.boards = 8
	var village = await in_tree(load("res://scenes/village.tscn"))
	var player = village.get_node("Player")
	player.position = village.work_position("east_door")
	await physics_frames(2)
	assert_false(village._leaving, "a shut door does not open when he walks into it")
	assert_eq(village.action_prompt(), "Need 9 boards from the yard trees.", "eight boards are not enough")
	village.try_use()
	assert_false(Keeper.east_door_open, "the door stays shut")
	Keeper.boards = 9
	assert_eq(village.action_prompt(), "Fix the door with 9 boards.", "nine boards fix the east cottage")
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
	assert_eq(interior.action_prompt(), "Take the better iron.", "the iron can be taken")
	interior.try_use()
	assert_true(Keeper.has_better_iron, "he is carrying the better iron")
	assert_false(interior.get_node("Iron").visible, "the iron is no longer on the floor")
	interior.queue_free()

	Keeper.axe = "restored"
	Keeper.forge_lit = true
	var yard = await in_tree(load("res://scenes/cabin.tscn"))
	_stand(yard, "forge")
	assert_eq(yard.action_prompt(), "Improve the axe with this iron.", "the forge can take the better iron")
	yard.try_use()
	assert_eq(Keeper.axe, "improved", "the axe is improved once")
	assert_false(Keeper.has_better_iron, "the better iron is spent")
	assert_true(_carried(yard, "Axe").ends_with("axe_improved.png"), "the improved axe has its own picture")
	_stand(yard, "small_1")
	assert_eq(yard.action_prompt(), "Chop for a small log.", "the improved axe still cuts a small tree")
	yard.try_use()
	assert_eq(Keeper.logs, 1, "the small tree still becomes a log")
	yard.queue_free()


func test_two_larger_trees_block_the_clearing_until_the_axe_is_improved() -> void:
	Keeper.reset()
	var forest = await in_tree(load("res://scenes/forest.tscn"))
	var player = forest.get_node("Player")
	player.position = forest.work_position("large_1")
	assert_eq(forest.action_prompt(), "An axe from the yard cuts this.", "the larger trees need an axe")
	Keeper.axe = "restored"
	forest._refresh_prompt()
	assert_eq(forest.action_prompt(), "Improve the axe before this tree.", "the restored axe cannot cut them")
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
	assert_eq(forest.action_prompt(), "Chop for a large log.", "the improved axe can cut the first tree")
	forest.try_use()
	player.position = forest.work_position("large_2")
	forest.try_use()
	assert_true(forest.path_is_open(), "both trees are down")
	assert_eq(Keeper.large_logs, 2, "two large trees, two logs")
	assert_true(_carried(forest, "LargeLogs").ends_with("large_log.png"), "a large log has its own picture")
	assert_eq(_count(forest, "LargeLogs"), "2", "large logs are counted apart from small ones")
	assert_eq(forest.get_node_or_null("Player/CarryHud/Plate/Bar/Logs"), null, "small logs are not the large ones")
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


func test_the_bridge_is_built_from_the_clearing_the_chapel_and_the_forge() -> void:
	Keeper.reset()
	Keeper.has_wood_hammer = true
	Keeper.boards = 11
	var clearing = await in_tree(load("res://scenes/clearing.tscn"))
	var player = clearing.get_node("Player")
	player.position = Vector2(320, 220)
	assert_true(player.test_move(player.global_transform, Vector2(0, -90)), "the gap blocks the far side")
	player.position = clearing.work_position("walk")
	assert_eq(clearing.action_prompt(), "Need 12 boards from the large trees.", "eleven boards are not a walk")
	clearing.try_use()
	assert_false(Keeper.clearing_walk, "the gap stays open")
	Keeper.boards = 12
	assert_eq(clearing.action_prompt(), "Lay the walk with 12 boards.", "twelve boards lay the walk")
	clearing.try_use()
	assert_true(Keeper.clearing_walk, "the walk is laid")
	assert_eq(Keeper.boards, 0, "the walk spends the boards")
	await physics_frames(2)
	player.position = Vector2(320, 220)
	assert_false(player.test_move(player.global_transform, Vector2(0, -90)), "the walk crosses the gap")
	player.position = clearing.work_position("stone")
	assert_eq(clearing.action_prompt(), "Take the building stone.", "the stone can be taken")
	clearing.try_use()
	assert_true(Keeper.has_building_stone, "he is carrying the building stone")
	player.position = clearing.work_position("trunk_1")
	clearing.try_use()
	player.position = clearing.work_position("trunk_2")
	clearing.try_use()
	assert_eq(Keeper.trunks, 2, "both long trunks come with him")
	clearing.queue_free()

	var village = await in_tree(load("res://scenes/village.tscn"))
	player = village.get_node("Player")
	player.position = village.work_position("center_door")
	await physics_frames(2)
	assert_false(village._leaving, "a shut center door does not open when he walks into it")
	assert_eq(village.action_prompt(), "Fix the door with that stone.", "the stone fixes the center cottage")
	village.try_use()
	assert_true(Keeper.center_door_open, "the center door is open")
	assert_false(Keeper.has_building_stone, "the stone is spent")
	player.position = village.work_position("center_door") + Vector2(0, 80)
	await physics_frames(1)
	player.position = village.work_position("center_door")
	await physics_frames(2)
	assert_true(village._leaving, "the open center door leads inside")
	village.queue_free()

	var interior = await in_tree(load("res://scenes/house_center_interior.tscn"))
	assert_eq(interior.get_meta("area_size"), Vector2(640, 360), "the center cottage is one screen")
	assert_true(str(interior.get_node("Blade").texture.resource_path).ends_with("saw_blade.png"), "the blade is its picture")
	interior.get_node("Player").position = interior.work_position("blade")
	assert_eq(interior.action_prompt(), "Take the saw blade.", "the blade can be taken")
	interior.try_use()
	assert_true(Keeper.has_blade, "he is carrying the saw blade")
	assert_false(interior.get_node("Blade").visible, "the blade is no longer on the table")
	interior.get_node("Player").position = interior.get_node("DoorExitTrigger").position
	await physics_frames(2)
	var village_script: Script = load("res://scripts/village.gd")
	assert_eq(village_script.return_spawn, village_script.HOUSE_CENTER_RETURN, "the return stands outside the center door")
	interior.queue_free()
	var returned = await in_tree(load("res://scenes/village.tscn"))
	await physics_frames(2)
	assert_eq(returned.get_node("Player").position, village_script.HOUSE_CENTER_RETURN, "center return stays still without collision recovery")
	assert_false(returned.get_node("HouseDoorCenter").overlaps_body(returned.get_node("Player")), "the center return is clear of the door")
	assert_false(returned._leaving, "standing outside the center door does not lock the village")
	returned.queue_free()

	var yard = await in_tree(load("res://scenes/cabin.tscn"))
	_stand(yard, "saw")
	assert_eq(yard.action_prompt(), "Fit the saw blade.", "the saw can take the blade")
	yard.try_use()
	assert_true(Keeper.saw_fitted, "the blade is fitted once")
	assert_false(Keeper.has_blade, "the blade is no longer carried")
	assert_eq(yard.get_node("Sawhorse/Beam").color, Color("#e0c36a"), "the fitted saw shows gold")
	assert_eq(yard.action_prompt(), "Saw this trunk into timber.", "a long trunk can be sawn")
	yard.try_use()
	yard.try_use()
	assert_eq(Keeper.trunks, 0, "both trunks are sawn")
	assert_eq(Keeper.timbers, 2, "each trunk is one bridge timber")
	Keeper.logs = 1
	assert_eq(yard.action_prompt(), "Saw this log into 3 boards.", "an ordinary log still saws")
	yard.try_use()
	assert_eq(Keeper.boards, 3, "a small log is still three boards")
	yard.queue_free()

	var glade = await in_tree(load("res://scenes/glade.tscn"))
	player = glade.get_node("Player")
	player.position = glade.work_position("chapel")
	await physics_frames(2)
	assert_false(glade._leaving, "a shut chapel does not open when he walks into it")
	Keeper.timbers = 0
	glade._refresh_prompt()
	assert_eq(glade.action_prompt(), "Need a timber from the sawhorse.", "the chapel frame needs a timber")
	glade.try_use()
	assert_false(Keeper.chapel_open, "the chapel stays shut")
	Keeper.timbers = 2
	glade._refresh_prompt()
	assert_eq(glade.action_prompt(), "Shore the door with a timber.", "one timber shores the frame")
	glade.try_use()
	assert_true(Keeper.chapel_open, "the chapel is open")
	assert_eq(Keeper.timbers, 1, "one timber is left for the bridge")
	player.position = glade.work_position("chapel") + Vector2(0, 80)
	await physics_frames(1)
	player.position = glade.work_position("chapel")
	await physics_frames(2)
	assert_true(glade._leaving, "the open chapel leads inside")
	glade.queue_free()

	var chapel = await in_tree(load("res://scenes/chapel_interior.tscn"))
	assert_true(str(chapel.get_node("Iron").texture.resource_path).ends_with("iron.png"), "the rough iron is the iron picture")
	chapel.get_node("Player").position = chapel.work_position("iron")
	assert_eq(chapel.action_prompt(), "Take the rough iron.", "the iron can be taken")
	chapel.try_use()
	assert_true(Keeper.has_rough_iron, "he is carrying the rough iron")
	chapel.queue_free()

	yard = await in_tree(load("res://scenes/cabin.tscn"))
	_stand(yard, "forge")
	assert_eq(yard.action_prompt(), "Forge two straps from this iron.", "the forge can take the rough iron")
	var axe_before: String = Keeper.axe
	yard.try_use()
	assert_eq(Keeper.straps, 2, "the iron becomes two straps")
	assert_false(Keeper.has_rough_iron, "the rough iron is spent")
	assert_eq(Keeper.axe, axe_before, "forging the straps does not change the axe")
	yard.queue_free()

	var river = await in_tree(load("res://scenes/river.tscn"))
	player = river.get_node("Player")
	player.position = river.work_position("bridge")
	Keeper.timbers = 0
	Keeper.straps = 0
	river._refresh_prompt()
	assert_eq(river.action_prompt(), "Need a timber and both straps.", "the bridge asks for both")
	player.position = Vector2(360, 196)
	assert_true(player.test_move(player.global_transform, Vector2(80, 0)), "the channel is blocked")
	Keeper.timbers = 1
	river._refresh_prompt()
	player.position = river.work_position("bridge")
	assert_eq(river.action_prompt(), "Need both iron straps.", "straps are the missing piece")
	Keeper.timbers = 0
	Keeper.straps = 2
	river._refresh_prompt()
	assert_eq(river.action_prompt(), "Need one timber for the bridge.", "a timber is the missing piece")
	Keeper.timbers = 1
	river._refresh_prompt()
	assert_eq(river.action_prompt(), "Repair the bridge with both.", "both pieces repair the bridge")
	river.try_use()
	assert_true(Keeper.bridge_repaired, "the bridge is in")
	assert_eq(Keeper.timbers, 0, "the last timber is spent")
	assert_eq(Keeper.straps, 0, "the straps are spent")
	await physics_frames(2)
	player.position = Vector2(360, 196)
	assert_false(player.test_move(player.global_transform, Vector2(80, 0)), "the channel is open")
	player.position = river.get_node("RightExitTrigger").position
	await physics_frames(2)
	assert_true(river._leaving, "the far bank is the lakeside")
	river.queue_free()

	var shore = await in_tree(load("res://scenes/lakeside.tscn"))
	player = shore.get_node("Player")
	player.position = shore.get_node("HutDoorB").position
	await physics_frames(2)
	assert_false(shore._leaving, "the second cabin stays shut")
	player.position = shore.get_node("HutDoorB").position + Vector2(0, 80)
	await physics_frames(1)
	player.position = shore.get_node("HutDoorA").position
	await physics_frames(2)
	assert_true(shore._leaving, "the first cabin opens")
	shore.queue_free()

	var hut = await in_tree(load("res://scenes/hut_interior.tscn"))
	assert_eq(hut.get_meta("area_size"), Vector2(640, 360), "the cabin is one screen")
	hut.get_node("Player").position = hut.get_node("DoorExitTrigger").position
	await physics_frames(2)
	var shore_script: Script = load("res://scripts/lakeside.gd")
	assert_eq(shore_script.return_spawn, shore_script.HUT_RETURN, "the return stands outside the open cabin")
	hut.queue_free()


func test_the_wood_hammer_comes_before_repairs_and_the_boat_brings_the_stone_hammer() -> void:
	Keeper.reset()
	Keeper.boards = 9
	Keeper.has_building_stone = true
	Keeper.timbers = 1
	Keeper.straps = 2
	var village = await in_tree(load("res://scenes/village.tscn"))
	var player = village.get_node("Player")
	player.position = village.work_position("east_door")
	assert_eq(village.action_prompt(), "The wood hammer is in the west cottage.", "the east door needs the hammer before the boards")
	village.try_use()
	assert_false(Keeper.east_door_open, "boards alone do not open the east door")
	assert_eq(Keeper.boards, 9, "the boards stay in hand")
	player.position = village.work_position("center_door")
	assert_eq(village.action_prompt(), "The wood hammer is in the west cottage.", "the center door needs the hammer before the stone")
	village.try_use()
	assert_false(Keeper.center_door_open, "stone alone does not open the center door")
	village.queue_free()

	var clearing = await in_tree(load("res://scenes/clearing.tscn"))
	clearing.get_node("Player").position = clearing.work_position("walk")
	assert_eq(clearing.action_prompt(), "The wood hammer is in the west cottage.", "the walk needs the hammer before the boards")
	clearing.try_use()
	assert_false(Keeper.clearing_walk, "boards alone do not lay the walk")
	clearing.queue_free()

	var glade = await in_tree(load("res://scenes/glade.tscn"))
	glade.get_node("Player").position = glade.work_position("chapel")
	assert_eq(glade.action_prompt(), "The wood hammer is in the west cottage.", "the chapel frame needs the hammer before the timber")
	glade.try_use()
	assert_false(Keeper.chapel_open, "a timber alone does not shore the chapel")
	glade.queue_free()

	var river = await in_tree(load("res://scenes/river.tscn"))
	river.get_node("Player").position = river.work_position("bridge")
	assert_eq(river.action_prompt(), "The wood hammer is in the west cottage.", "the bridge needs the hammer before the timber and straps")
	river.try_use()
	assert_false(Keeper.bridge_repaired, "the pieces alone do not repair the bridge")
	river.queue_free()

	var shore = await in_tree(load("res://scenes/lakeside.tscn"))
	player = shore.get_node("Player")
	player.position = shore.work_position("dock")
	assert_eq(shore.get_node("Dock").color, Color("#5c4030"), "the dock starts broken")
	assert_true(shore.get_node_or_null("Boat") != null, "a boat is already tied there")
	assert_eq(shore.action_prompt(), "The wood hammer repairs this dock.", "the dock needs the wood hammer")
	shore.try_use()
	assert_false(Keeper.dock_repaired, "the dock stays broken")
	await physics_frames(2)
	assert_false(shore._leaving, "the boat stays tied until the dock is repaired")
	shore.queue_free()

	var west = await in_tree(load("res://scenes/house_west_interior.tscn"))
	player = west.get_node("Player")
	player.position = west.work_position("hammer")
	assert_eq(west.action_prompt(), "Take the wood hammer.", "the wood hammer is on the desk")
	west.try_use()
	assert_true(Keeper.has_wood_hammer, "he is carrying the wood hammer")
	assert_false(west.get_node("WoodHammer").visible, "the hammer leaves the desk")
	assert_true(_carried(west, "WoodHammer").ends_with("wood_hammer.png"), "the wood hammer shows in the corner")
	west.queue_free()

	shore = await in_tree(load("res://scenes/lakeside.tscn"))
	player = shore.get_node("Player")
	player.position = shore.work_position("dock")
	assert_eq(shore.action_prompt(), "Put the dock planks back.", "the planks are already there")
	shore.try_use()
	assert_true(Keeper.dock_repaired, "the wood hammer repairs the dock")
	assert_eq(Keeper.boards, 9, "the dock spends no boards")
	assert_eq(shore.get_node("Dock").color, Color(0.545098, 0.368627, 0.235294, 1), "the repaired dock is wood again")
	player.position = shore.work_position("dock") + Vector2(-80, 0)
	await physics_frames(1)
	player.position = shore.get_node("BoatExitTrigger").position
	await physics_frames(2)
	assert_true(shore._leaving, "the repaired dock is the way across")
	shore.queue_free()

	Keeper.has_building_stone = false
	var island = await in_tree(load("res://scenes/island.tscn"))
	assert_eq(island.get_meta("area_size"), Vector2(640, 360), "the island is one screen")
	player = island.get_node("Player")
	player.position = island.work_position("hammer")
	assert_eq(island.action_prompt(), "Take the stone hammer.", "the stone hammer is on the island")
	island.try_use()
	assert_true(Keeper.has_stone_hammer, "he is carrying the stone hammer")
	assert_true(Keeper.has_wood_hammer, "the wood hammer stays in hand")
	assert_false(island.get_node("StoneHammer").visible, "the stone hammer leaves the ground")
	assert_true(_carried(island, "StoneHammer").ends_with("stone_hammer.png"), "the stone hammer shows in the corner")
	player.position = island.work_position("stone")
	assert_eq(island.action_prompt(), "Take the building stone.", "one stack of stone is with the hammer")
	island.try_use()
	assert_true(Keeper.has_building_stone, "he is carrying the island's stone")
	player.position = island.get_node("DoorExitTrigger").position
	await physics_frames(2)
	var shore_script: Script = load("res://scripts/lakeside.gd")
	assert_eq(shore_script.return_spawn, shore_script.BOAT_RETURN, "the boat returns beside the dock")
	island.queue_free()

	var chapel = await in_tree(load("res://scenes/chapel_interior.tscn"))
	player = chapel.get_node("Player")
	player.position = chapel.work_position("wall")
	Keeper.has_stone_hammer = false
	assert_eq(chapel.action_prompt(), "Need the stone hammer.", "the wall needs the stone hammer")
	Keeper.has_stone_hammer = true
	Keeper.has_building_stone = false
	assert_eq(chapel.action_prompt(), "Need the stone from the island.", "the wall needs the island's stone")
	Keeper.has_building_stone = true
	assert_eq(chapel.action_prompt(), "Set the cracked wall.", "hammer and stone set the wall")
	chapel.try_use()
	assert_true(Keeper.chapel_restored, "the chapel wall is set")
	assert_false(Keeper.has_building_stone, "the island's stone is spent")
	assert_true(Keeper.has_stone_hammer, "the stone hammer stays in hand")
	assert_true(Keeper.has_wood_hammer, "the wood hammer is not the stone hammer")
	player.position = chapel.get_node("BackExitTrigger").position
	await physics_frames(2)
	assert_true(chapel._leaving, "the set wall opens the way out the back")
	chapel.queue_free()

	var garden = await in_tree(load("res://scenes/chapel_garden.tscn"))
	assert_eq(garden.get_meta("area_size"), Vector2(640, 360), "the garden is one screen")
	garden.get_node("Player").position = garden.get_node("DoorExitTrigger").position
	await physics_frames(2)
	var chapel_script: Script = load("res://scripts/chapel_interior.gd")
	assert_eq(chapel_script.return_spawn, chapel_script.GARDEN_RETURN, "the garden returns inside the chapel")
	garden.queue_free()

	shore = await in_tree(load("res://scenes/lakeside.tscn"))
	player = shore.get_node("Player")
	player.position = shore.work_position("hut_b")
	Keeper.has_stone_hammer = false
	assert_eq(shore.action_prompt(), "The stone hammer is on the island.", "the second cabin needs the stone hammer")
	shore.try_use()
	assert_false(Keeper.hut_b_open, "the cabin stays shut")
	Keeper.has_stone_hammer = true
	assert_eq(shore.action_prompt(), "Set the stones in this wall.", "the stones are already in the wall")
	shore.try_use()
	assert_true(Keeper.hut_b_open, "the stone hammer sets the second cabin")
	player.position = shore.work_position("hut_b") + Vector2(0, 80)
	await physics_frames(1)
	player.position = shore.get_node("HutDoorB").position
	await physics_frames(2)
	assert_true(shore._leaving, "the second cabin opens")
	shore.queue_free()

	var hut = await in_tree(load("res://scenes/hut_b_interior.tscn"))
	assert_eq(hut.get_meta("area_size"), Vector2(640, 360), "the second cabin is one screen")
	hut.get_node("Player").position = hut.get_node("DoorExitTrigger").position
	await physics_frames(2)
	assert_eq(shore_script.return_spawn, shore_script.HUT_B_RETURN, "the return stands outside the second cabin")
	hut.queue_free()


func test_a_save_roundtrip_keeps_the_work_and_the_place() -> void:
	Keeper.reset()
	Keeper.axe = "improved"
	assert_false(Keeper.restore_text("nope"), "a broken save is left alone")
	assert_eq(Keeper.axe, "improved", "a broken save does not wipe the axe")
	Keeper.has_wood_hammer = true
	Keeper.boards = 4
	Keeper.felled.append("small_1")
	Keeper.felled.append("large_2")
	Keeper.east_door_open = true
	var data := Keeper.snapshot()
	assert_false(data.has("scene"), "walking is not one of the facts that rewrite the file")
	data["scene"] = "res://scenes/glade.tscn"
	data["pos_x"] = 140.0
	data["pos_y"] = 190.0
	var text := JSON.stringify(data)
	Keeper.reset()
	assert_true(Keeper.restore_text(text), "the save text loads")
	assert_eq(Keeper.axe, "improved", "the axe rank comes back")
	assert_true(Keeper.has_wood_hammer, "the wood hammer comes back")
	assert_eq(Keeper.boards, 4, "the board count comes back")
	assert_true(Keeper.felled.has("small_1") and Keeper.felled.has("large_2"), "the felled trees come back")
	assert_true(Keeper.east_door_open, "the east door stays open")
	assert_eq(Keeper.resume_scene, "res://scenes/glade.tscn", "he returns to the glade")
	assert_eq(Keeper.resume_position, Vector2(140, 190), "he returns to where he stood")
	assert_true(Keeper.has_resume, "the next launch uses that place")
	assert_true(Keeper.restore_text('{"axe":"rusty"}'), "an older save still loads")
	assert_eq(Keeper.axe, "rusty", "the older save keeps the axe")
	assert_false(Keeper.has_wood_hammer, "a missing tool stays absent")
	assert_eq(Keeper.boards, 0, "a missing count stays empty")
	assert_false(Keeper.has_resume, "an older save with no place starts fresh")
	Keeper.reset()


func test_yard_trunks_block_only_until_cut_and_stumps_stay_put() -> void:
	var yard = await _yard()
	var player: CharacterBody2D = yard.get_node("Player")
	var feet := [Vector2(514, 98), Vector2(562, 142), Vector2(510, 182)]
	for foot in feet:
		var across := Transform2D(0, foot + Vector2(-20, -6))
		var behind := Transform2D(0, foot + Vector2(-20, -22))
		var step := Vector2(40, 0)
		assert_true(player.test_move(across, step), "the trunk blocks at %s" % foot)
		assert_false(player.test_move(behind, step), "Leaf can walk behind %s" % foot)
		player.position = foot + Vector2(0, 10)
		Keeper.axe = "rusty"
		yard.try_use()
		assert_true(player.test_move(across, step), "a failed chop leaves the trunk solid")
		Keeper.axe = "restored"
		yard.try_use()
		await physics_frames(2)
		assert_false(player.test_move(across, step), "no invisible trunk after cutting %s" % foot)
		_check_stump(yard, foot)
	assert_eq(Keeper.logs, 3, "one log per tree")
	yard.queue_free()
	var again = await in_tree(load("res://scenes/cabin.tscn"))
	for foot in feet:
		_check_stump(again, foot)
		assert_false(again.get_node("Player").test_move(Transform2D(0, foot + Vector2(-20, -6)), Vector2(40, 0)), "the stump remains passable")
	again.queue_free()


func _check_stump(yard: Node, foot: Vector2) -> void:
	for child in yard.get_children():
		if child is Sprite2D and child.texture == yard.STUMP_ROUND and child.visible:
			if child.global_position + yard.STUMP_FEET == foot:
				return
	assert_true(false, "stump sits at the original tree foot %s" % foot)
