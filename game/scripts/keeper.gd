extends RefCounted

## What Leaf remembers while the game is open.
##
## Static on purpose. Changing scene reloads the place, and these fields
## have to still be true. Quitting the game clears them. There is no save
## file here. Nothing here is a level, a coin, or a tool that wears out.
##
## Three kinds of fact, and no fourth:
## - A tool that stays: `axe` ("none", "rusty", "restored", "improved"),
##   `has_wood_hammer`, `has_stone_hammer`. Using one does not spend it.
## - A stack, or one finite lump: the counts (`logs`, `large_logs`,
##   `boards`, `trunks`, `timbers`, `straps`) and the bools that flip off
##   when spent (`has_stones`, `has_iron`, `has_better_iron`,
##   `has_building_stone`, `has_blade`, `has_rough_iron`).
##   `has_building_stone` is the one stack he can carry. The clearing pile
##   and the island pile both use it, because the first is spent before
##   the second exists.
## - A specific thing in the world: a tree id in `felled`, a trunk id in
##   `trunks_gone`, or one bool per repair (`east_door_open` and the rest).
##   Those ids are unique across the whole game.
##
## A place rebuilds from these fields in `_ready`. Hiding a node only in
## the live scene brings it back on the next visit. Tests call `reset()`
## because one Godot process keeps the statics.


static var axe := "none"  # none, rusty, restored, improved
static var has_wood_hammer := false
static var has_stone_hammer := false
static var has_stones := false
static var has_iron := false
static var has_better_iron := false
static var logs := 0
static var large_logs := 0
static var boards := 0
static var forge_lit := false
static var east_door_open := false
static var has_building_stone := false
static var clearing_walk := false
static var center_door_open := false
static var has_blade := false
static var saw_fitted := false
static var trunks := 0
static var timbers := 0
static var chapel_open := false
static var has_rough_iron := false
static var straps := 0
static var bridge_repaired := false
static var dock_repaired := false
static var chapel_restored := false
static var hut_b_open := false
static var felled: Array[String] = []
static var trunks_gone: Array[String] = []


static func reset() -> void:
	axe = "none"
	has_wood_hammer = false
	has_stone_hammer = false
	has_stones = false
	has_iron = false
	has_better_iron = false
	logs = 0
	large_logs = 0
	boards = 0
	forge_lit = false
	east_door_open = false
	has_building_stone = false
	clearing_walk = false
	center_door_open = false
	has_blade = false
	saw_fitted = false
	trunks = 0
	timbers = 0
	chapel_open = false
	has_rough_iron = false
	straps = 0
	bridge_repaired = false
	dock_repaired = false
	chapel_restored = false
	hut_b_open = false
	felled.clear()
	trunks_gone.clear()


static func carrying() -> String:
	var parts: PackedStringArray = []
	if axe == "rusty":
		parts.append("rusty axe")
	elif axe == "restored" or axe == "improved":
		parts.append("axe")
	if has_wood_hammer:
		parts.append("wood hammer")
	if has_stone_hammer:
		parts.append("stone hammer")
	if has_stones:
		parts.append("stones")
	if has_iron:
		parts.append("old iron")
	if has_better_iron:
		parts.append("better iron")
	if has_building_stone:
		parts.append("stone")
	if has_blade:
		parts.append("saw blade")
	if has_rough_iron:
		parts.append("rough iron")
	var carried_logs := logs + large_logs
	if carried_logs > 0:
		parts.append("logs %d" % carried_logs)
	if trunks > 0:
		parts.append("trunks %d" % trunks)
	if boards > 0:
		parts.append("boards %d" % boards)
	if timbers > 0:
		parts.append("timbers %d" % timbers)
	if straps > 0:
		parts.append("straps %d" % straps)
	return ", ".join(parts)
