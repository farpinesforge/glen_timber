extends Node2D

## East of the river, once the bridge is in. 960×360. A handful of log
## cabins on a quiet shore. The first cabin opens because you arrived.
## The second opens when the stone hammer sets the stones already in
## its wall. The dock's planks are already here. The wood hammer puts
## them back, and the boat tied there is a door across the lake.


const RIVER_SCENE := "res://scenes/river.tscn"
const HUT_SCENE := "res://scenes/hut_interior.tscn"
const HUT_B_SCENE := "res://scenes/hut_b_interior.tscn"
const ISLAND_SCENE := "res://scenes/island.tscn"
const HUT_RETURN := Vector2(128, 176)
const HUT_B_RETURN := Vector2(324, 168)
const BOAT_RETURN := Vector2(640, 210)
const REACH := 48.0
const DOCK_BROKEN := Color("#5c4030")
const DOCK_FIXED := Color(0.545098, 0.368627, 0.235294, 1)

const Keeper = preload("res://scripts/keeper.gd")

static var return_spawn := Vector2.ZERO

var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	_apply_return_spawn()
	_show_dock()
	$LeftExitTrigger.body_entered.connect(_on_left_exit_body_entered)
	$HutDoorA.body_entered.connect(_on_hut_door_body_entered)
	$HutDoorB.body_entered.connect(_on_hut_b_door_body_entered)
	$BoatExitTrigger.body_entered.connect(_on_boat_exit_body_entered)
	_refresh_prompt()


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	if id == "hut_b":
		return $HutDoorB.position
	return Vector2(680, 260)


func action_prompt() -> String:
	match _job():
		"dock":
			if not Keeper.has_wood_hammer:
				return "The wood hammer repairs this dock."
			return "Put the dock planks back."
		"hut_b":
			if not Keeper.has_stone_hammer:
				return "The stone hammer is on the island."
			return "Set the stones in this wall."
	return ""


func try_use() -> void:
	match _job():
		"dock":
			if not Keeper.has_wood_hammer or Keeper.dock_repaired:
				return
			Keeper.dock_repaired = true
			_show_dock()
		"hut_b":
			if not Keeper.has_stone_hammer or Keeper.hut_b_open:
				return
			Keeper.hut_b_open = true
	_sync_carry()


func _job() -> String:
	var best := ""
	var best_distance := REACH
	var player := $Player as Node2D
	if not Keeper.dock_repaired:
		var dock_distance := player.position.distance_to(work_position("dock"))
		if dock_distance <= best_distance:
			best = "dock"
			best_distance = dock_distance
	if not Keeper.hut_b_open:
		var hut_distance := player.position.distance_to(work_position("hut_b"))
		if hut_distance <= best_distance:
			best = "hut_b"
	return best


func _show_dock() -> void:
	var dock := get_node_or_null("Dock") as ColorRect
	if dock == null:
		return
	if Keeper.dock_repaired:
		dock.color = DOCK_FIXED
	else:
		dock.color = DOCK_BROKEN


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 360))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


func _refresh_prompt() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line(action_prompt())


func _sync_carry() -> void:
	var hud := get_node_or_null("Player/CarryHud")
	if hud != null and hud.has_method("refresh"):
		hud.refresh()


func _on_left_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	var river: Script = load("res://scripts/river.gd")
	river.return_spawn = river.LAKESIDE_RETURN
	if not SceneFade.change_to(RIVER_SCENE):
		return
	_leaving = true


func _on_hut_door_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not SceneFade.change_to(HUT_SCENE):
		return
	_leaving = true


func _on_hut_b_door_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not Keeper.hut_b_open:
		return
	if not SceneFade.change_to(HUT_B_SCENE):
		return
	_leaving = true


func _on_boat_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not Keeper.dock_repaired:
		return
	if not SceneFade.change_to(ISLAND_SCENE):
		return
	_leaving = true
