extends RefCounted

## The one line shown when Leaf is not standing at something he can use.
## It names the next step already in the progression. It is not a list,
## and it does not add a step.


const Keeper = preload("res://scripts/keeper.gd")

const CONTROLS := "WASD or stick to walk. Space to use."


static func line() -> String:
	var next := _next()
	if next == "":
		return CONTROLS
	return next


static func _next() -> String:
	if Keeper.axe == "none":
		return "The rusty axe is by the forge."
	if Keeper.axe == "rusty":
		if not Keeper.has_stones and not Keeper.has_iron:
			return "Stones and old iron are by the forge."
		if not Keeper.has_stones:
			return "The stones are by the forge."
		if not Keeper.has_iron:
			return "The old iron is by the forge."
		return "Stand at the forge to restore the axe."
	if not Keeper.east_door_open:
		if Keeper.boards < 9:
			if Keeper.logs > 0:
				return "Saw a small log. Three boards each."
			return "Cut the small trees in the yard."
		if not Keeper.has_wood_hammer:
			return "The wood hammer is in the west cottage."
		return "Nine boards fix the east cottage door."
	if Keeper.axe == "restored":
		if not Keeper.has_better_iron:
			return "Better iron is inside the east cottage."
		return "Bring that iron back to the forge."
	if not Keeper.clearing_walk:
		if Keeper.boards < 12:
			if Keeper.large_logs > 0:
				return "A large log saws into 6 boards."
			if Keeper.logs > 0:
				return "Saw logs. The walk needs 12 boards."
			if _large_trees_left() == 1:
				return "One large tree still blocks the clearing."
			if _large_trees_left() > 0:
				return "Two large trees block the clearing."
			return "The clearing walk needs 12 boards."
		if not Keeper.has_wood_hammer:
			return "The wood hammer is in the west cottage."
		return "Twelve boards lay the walk in the clearing."
	if not Keeper.center_door_open:
		if not Keeper.has_wood_hammer:
			return "The wood hammer is in the west cottage."
		if not Keeper.has_building_stone:
			return "Building stone lies past the walk."
		return "That stone fixes the center cottage."
	if not Keeper.saw_fitted:
		if not Keeper.has_blade:
			return "The saw blade is in the center cottage."
		return "Fit the blade on the sawhorse."
	if not Keeper.chapel_open:
		if Keeper.timbers < 1 and Keeper.trunks > 0:
			return "Saw a long trunk into timber."
		if Keeper.timbers < 1 and Keeper.trunks_gone.size() < 2:
			return "Long trunks are past the clearing walk."
		if not Keeper.has_wood_hammer:
			return "The wood hammer is in the west cottage."
		return "One timber shores the chapel door."
	if Keeper.straps < 2:
		if Keeper.has_rough_iron:
			return "The forge makes two straps from that iron."
		return "Rough iron is inside the chapel."
	if not Keeper.bridge_repaired:
		if not Keeper.has_wood_hammer:
			return "The wood hammer is in the west cottage."
		if Keeper.timbers < 1 and Keeper.trunks > 0:
			return "Saw the last trunk for the bridge."
		if Keeper.timbers < 1:
			return "The bridge still needs a timber."
		return "Timber and straps repair the river bridge."
	if not Keeper.dock_repaired:
		if not Keeper.has_wood_hammer:
			return "The wood hammer is in the west cottage."
		return "The wood hammer repairs the lakeside dock."
	if not Keeper.has_stone_hammer:
		return "The stone hammer is on the island."
	if not Keeper.chapel_restored:
		if not Keeper.has_building_stone:
			return "The chapel wall needs the island's stone."
		return "Set the chapel wall with the stone hammer."
	if not Keeper.hut_b_open:
		return "The stone hammer opens the second cabin."
	return ""


static func _large_trees_left() -> int:
	var left := 2
	for id in ["large_1", "large_2"]:
		if id in Keeper.felled:
			left -= 1
	return left
