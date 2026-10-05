extends RefCounted

## What Leaf remembers.
##
## Static on purpose. Changing scene reloads the place, and these fields
## have to still be true. The same facts, plus the scene and the position,
## are written to user://savegame.save. Nothing here is a level, a coin,
## or a tool that wears out.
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
## because one Godot process keeps the statics. Headless runs do not read
## or write the save. A new fact has to be added to `reset()`, `snapshot()`,
## and `_apply()`, or quitting will drop it.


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
## Where to put him on the next real launch. Empty until a save is read.
static var resume_scene := ""
static var resume_position := Vector2.ZERO
static var has_resume := false
static var resume_applied := false

const SAVE_PATH := "user://savegame.save"
const SAVE_VERSION := 1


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
	resume_scene = ""
	resume_position = Vector2.ZERO
	has_resume = false
	resume_applied = false


static func snapshot() -> Dictionary:
	var down: Array = []
	for id in felled:
		down.append(id)
	var gone: Array = []
	for id in trunks_gone:
		gone.append(id)
	return {
		"version": SAVE_VERSION,
		"axe": axe,
		"has_wood_hammer": has_wood_hammer,
		"has_stone_hammer": has_stone_hammer,
		"has_stones": has_stones,
		"has_iron": has_iron,
		"has_better_iron": has_better_iron,
		"logs": logs,
		"large_logs": large_logs,
		"boards": boards,
		"forge_lit": forge_lit,
		"east_door_open": east_door_open,
		"has_building_stone": has_building_stone,
		"clearing_walk": clearing_walk,
		"center_door_open": center_door_open,
		"has_blade": has_blade,
		"saw_fitted": saw_fitted,
		"trunks": trunks,
		"timbers": timbers,
		"chapel_open": chapel_open,
		"has_rough_iron": has_rough_iron,
		"straps": straps,
		"bridge_repaired": bridge_repaired,
		"dock_repaired": dock_repaired,
		"chapel_restored": chapel_restored,
		"hut_b_open": hut_b_open,
		"felled": down,
		"trunks_gone": gone,
	}


static func signature() -> String:
	return JSON.stringify(snapshot())


static func load_game() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	restore_text(file.get_as_text())


static func restore_text(text: String) -> bool:
	var body := text.strip_edges()
	if not body.begins_with("{"):
		return false
	var parsed = JSON.parse_string(body)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data := parsed as Dictionary
	if not data.has("axe"):
		return false
	_apply(data)
	resume_scene = str(data.get("scene", ""))
	resume_position = Vector2(float(data.get("pos_x", 0.0)), float(data.get("pos_y", 0.0)))
	has_resume = resume_scene != ""
	resume_applied = false
	return true


static func save_current(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if tree == null or tree.current_scene == null:
		return
	var scene_path := String(tree.current_scene.scene_file_path)
	if scene_path == "":
		return
	var pos := Vector2.ZERO
	var body := tree.get_first_node_in_group("player") as Node2D
	if body != null:
		pos = body.position
	var data := snapshot()
	data["scene"] = scene_path
	data["pos_x"] = pos.x
	data["pos_y"] = pos.y
	_write(data)


static func _apply(data: Dictionary) -> void:
	reset()
	axe = str(data.get("axe", "none"))
	has_wood_hammer = bool(data.get("has_wood_hammer", false))
	has_stone_hammer = bool(data.get("has_stone_hammer", false))
	has_stones = bool(data.get("has_stones", false))
	has_iron = bool(data.get("has_iron", false))
	has_better_iron = bool(data.get("has_better_iron", false))
	logs = int(data.get("logs", 0))
	large_logs = int(data.get("large_logs", 0))
	boards = int(data.get("boards", 0))
	forge_lit = bool(data.get("forge_lit", false))
	east_door_open = bool(data.get("east_door_open", false))
	has_building_stone = bool(data.get("has_building_stone", false))
	clearing_walk = bool(data.get("clearing_walk", false))
	center_door_open = bool(data.get("center_door_open", false))
	has_blade = bool(data.get("has_blade", false))
	saw_fitted = bool(data.get("saw_fitted", false))
	trunks = int(data.get("trunks", 0))
	timbers = int(data.get("timbers", 0))
	chapel_open = bool(data.get("chapel_open", false))
	has_rough_iron = bool(data.get("has_rough_iron", false))
	straps = int(data.get("straps", 0))
	bridge_repaired = bool(data.get("bridge_repaired", false))
	dock_repaired = bool(data.get("dock_repaired", false))
	chapel_restored = bool(data.get("chapel_restored", false))
	hut_b_open = bool(data.get("hut_b_open", false))
	_fill_ids(felled, data.get("felled", []))
	_fill_ids(trunks_gone, data.get("trunks_gone", []))


static func _fill_ids(into: Array[String], raw) -> void:
	into.clear()
	if raw is Array:
		for id in raw:
			into.append(str(id))


static func _write(data: Dictionary) -> void:
	var tmp := "savegame.save.tmp"
	var file := FileAccess.open("user://" + tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	if dir.file_exists("savegame.save"):
		dir.remove("savegame.save")
	dir.rename(tmp, "savegame.save")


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
