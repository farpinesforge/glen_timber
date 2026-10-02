extends RefCounted

## What Leaf is carrying, and which small trees are already down.
##
## Static on purpose: a scene change reloads the yard, and the logs have to
## come with him. Nothing here is a level, a coin, or a tool that wears out.


static var axe := "none"  # none, rusty, restored, improved
static var has_stones := false
static var has_iron := false
static var has_better_iron := false
static var logs := 0
static var large_logs := 0
static var boards := 0
static var forge_lit := false
static var east_door_open := false
static var felled: Array[String] = []


static func reset() -> void:
	axe = "none"
	has_stones = false
	has_iron = false
	has_better_iron = false
	logs = 0
	large_logs = 0
	boards = 0
	forge_lit = false
	east_door_open = false
	felled.clear()


static func carrying() -> String:
	var parts: PackedStringArray = []
	if axe == "rusty":
		parts.append("rusty axe")
	elif axe == "restored" or axe == "improved":
		parts.append("axe")
	if has_stones:
		parts.append("stones")
	if has_iron:
		parts.append("old iron")
	if has_better_iron:
		parts.append("better iron")
	var carried_logs := logs + large_logs
	if carried_logs > 0:
		parts.append("logs %d" % carried_logs)
	if boards > 0:
		parts.append("boards %d" % boards)
	return ", ".join(parts)
