extends Node2D

## Village v1: the painting is the map. 640×360 is the design view;
## iPhones fill the screen and usually show a bit more width.
## The carpenter walks, the camera follows, the rest scrolls into view.
##
## Collision is the CollisionTiles TileMapLayer (16×16). Edit it in Godot:
## select CollisionTiles, stamp or right-click-erase the magenta tile, save.
## The paint is hidden while playing unless show_collision_paint is on.
##
## HouseDoorWest leads to the house interior. HouseDoorEast opens after nine
## boards. HouseDoorCenter opens after the clearing's stone. Nobody lives
## there yet.

const MAP_ORIGIN := Vector2(0, -192)
const MAP := Vector2(1024, 576)
const TILE := 16
const GRID := Vector2i(64, 36)
const WALL := 16.0
const NORTHERN_AREA := Rect2(0, -192, 1024, 192)
const NORTHERN_ROUTE := Rect2(432, -192, 160, 192)
const GREEN_RETURN := Vector2(512, -162)
const FOREST_RETURN := Vector2(454, 362)
const HOUSE_WEST_RETURN := Vector2(192, 188)
const HOUSE_EAST_RETURN := Vector2(832, 186)
const HOUSE_CENTER_RETURN := Vector2(560, 168)
const EAST_SCENE := "res://scenes/house_east_interior.tscn"
const CENTER_SCENE := "res://scenes/house_center_interior.tscn"
const EAST_BOARDS := 9
const REACH := 48.0

const Keeper = preload("res://scripts/keeper.gd")

static var return_spawn := Vector2.ZERO

@export var show_collision_paint: bool = false
var _leaving: bool = false


func _ready() -> void:
	_lock_camera()
	_build_bounds()
	_hide_collision_paint()
	_apply_return_spawn()
	$SouthExitTrigger.body_entered.connect(_on_south_exit_body_entered)
	$NorthExitTrigger.body_entered.connect(_on_north_exit_body_entered)
	$HouseDoorWest.body_entered.connect(_on_house_door_west_body_entered)
	$HouseDoorEast.body_entered.connect(_on_house_door_east_body_entered)
	$HouseDoorCenter.body_entered.connect(_on_house_door_center_body_entered)
	var view := get_viewport().get_visible_rect().size
	print("Village v1. WASD or stick to walk. View %dx%d (design 640x360)." % [int(view.x), int(view.y)])


func _process(_delta: float) -> void:
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	if id == "east_door":
		return $HouseDoorEast.position
	if id == "center_door":
		return $HouseDoorCenter.position
	return Vector2.ZERO


func action_prompt() -> String:
	match _repair_target():
		"east":
			if not Keeper.has_wood_hammer:
				return "The wood hammer is in the west cottage."
			if Keeper.boards < EAST_BOARDS:
				return "Need 9 boards from the yard trees."
			return "Fix the door with 9 boards."
		"center":
			if not Keeper.has_wood_hammer:
				return "The wood hammer is in the west cottage."
			if not Keeper.has_building_stone:
				return "Need the stone from the clearing."
			return "Fix the door with that stone."
	return ""


func try_use() -> void:
	match _repair_target():
		"east":
			if not Keeper.has_wood_hammer or Keeper.boards < EAST_BOARDS:
				return
			Keeper.boards -= EAST_BOARDS
			Keeper.east_door_open = true
		"center":
			if not Keeper.has_wood_hammer or not Keeper.has_building_stone:
				return
			Keeper.has_building_stone = false
			Keeper.center_door_open = true
	_sync_carry()


func _repair_target() -> String:
	var best := ""
	var best_distance := REACH
	var player := $Player as Node2D
	if not Keeper.east_door_open:
		var east_distance := player.position.distance_to(($HouseDoorEast as Node2D).position)
		if east_distance <= best_distance:
			best = "east"
			best_distance = east_distance
	if not Keeper.center_door_open:
		var center_distance := player.position.distance_to(($HouseDoorCenter as Node2D).position)
		if center_distance <= best_distance:
			best = "center"
	return best


func _refresh_prompt() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line(action_prompt())


func _sync_carry() -> void:
	var hud := get_node_or_null("Player/CarryHud")
	if hud != null and hud.has_method("refresh"):
		hud.refresh()


func _apply_return_spawn() -> void:
	if return_spawn == Vector2.ZERO:
		return
	$Player.position = return_spawn
	return_spawn = Vector2.ZERO


func _on_south_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	# Freeing the player inside body_entered removes a physics body mid-callback.
	if not SceneFade.change_to("res://scenes/forest.tscn"):
		return
	_leaving = true


func _on_north_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not SceneFade.change_to("res://scenes/village_green.tscn"):
		return
	_leaving = true


func _on_house_door_west_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not SceneFade.change_to("res://scenes/house_west_interior.tscn"):
		return
	_leaving = true


func _on_house_door_east_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving or not Keeper.east_door_open:
		return
	if not SceneFade.change_to(EAST_SCENE):
		return
	_leaving = true


func _on_house_door_center_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving or not Keeper.center_door_open:
		return
	if not SceneFade.change_to(CENTER_SCENE):
		return
	_leaving = true


func camera_limits() -> Rect2:
	return Rect2(MAP_ORIGIN, MAP)


func farmer_home_marker() -> Rect2:
	return Rect2(704, -144, 192, 112)


func northern_route_is_walkable() -> bool:
	## Check an actual player-sized route against CollisionTiles and edge walls.
	## This intentionally requires the scene to be in the physics tree.
	if not is_inside_tree():
		return false
	var player := $Player as CharacterBody2D
	var original_position := player.global_position
	var x := NORTHERN_ROUTE.position.x + 8.0
	while x <= NORTHERN_ROUTE.end.x - 8.0:
		player.global_position = Vector2(x, 160.0)
		var route_motion := Vector2(0.0, -320.0)
		if not player.test_move(player.global_transform, route_motion):
			player.global_position = original_position
			return true
		x += TILE
	player.global_position = original_position
	return false


func collider_rects() -> Array[Rect2]:
	## Map-edge walls only. Buildings, water, and fences live on CollisionTiles.
	## The north wall leaves a gap on NORTHERN_ROUTE so the green is reachable.
	var gate_left := NORTHERN_ROUTE.position.x
	var gate_right := NORTHERN_ROUTE.end.x
	return [
		Rect2(MAP_ORIGIN.x - WALL, MAP_ORIGIN.y, WALL, MAP.y),
		Rect2(MAP_ORIGIN.x + MAP.x, MAP_ORIGIN.y, WALL, MAP.y),
		Rect2(MAP_ORIGIN.x, MAP_ORIGIN.y - WALL, gate_left - MAP_ORIGIN.x, WALL),
		Rect2(gate_right, MAP_ORIGIN.y - WALL, MAP_ORIGIN.x + MAP.x - gate_right, WALL),
		Rect2(MAP_ORIGIN.x, MAP_ORIGIN.y + MAP.y, MAP.x, WALL),
	]


func _lock_camera() -> void:
	var cam := $Player/Camera2D as Camera2D
	var limits := camera_limits()
	cam.limit_left = int(limits.position.x)
	cam.limit_top = int(limits.position.y)
	cam.limit_right = int(limits.end.x)
	cam.limit_bottom = int(limits.end.y)
	cam.make_current()


func _hide_collision_paint() -> void:
	var tiles := $CollisionTiles as TileMapLayer
	tiles.modulate.a = 0.45 if show_collision_paint else 0.0


func _build_bounds() -> void:
	for rect in collider_rects():
		_add_invisible_wall(rect)


func _add_invisible_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.size * 0.5
	body.add_child(shape)

	$Colliders.add_child(body)
