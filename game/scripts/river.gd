extends Node2D

## East of the forest. 960×360, one and a half viewports wide and one tall.
## A path runs left to right. The bridge is out until the wood hammer,
## one timber, and two straps go in. Until then the channel blocks the
## far bank. The lakeside is that far bank. Walking off the left edge
## returns to the forest.


const FOREST_SCENE := "res://scenes/forest.tscn"
const LAKESIDE_SCENE := "res://scenes/lakeside.tscn"
const LAKESIDE_RETURN := Vector2(916, 206)
const REACH := 48.0
const WOOD := Color("#8b5e3c")

const Keeper = preload("res://scripts/keeper.gd")

static var return_spawn := Vector2.ZERO

var _leaving: bool = false
var _gap: StaticBody2D
var _stub: ColorRect


func _ready() -> void:
	_lock_camera()
	_apply_return_spawn()
	_build_bridge()
	$LeftExitTrigger.body_entered.connect(_on_left_exit_body_entered)
	$RightExitTrigger.body_entered.connect(_on_right_exit_body_entered)
	_refresh_prompt()
	_sync_carry()


func _process(delta: float) -> void:
	for child in $Flow.get_children():
		var streak := child as ColorRect
		if streak == null:
			continue
		var speed := 72.0 if streak.name.begins_with("Fall") else 36.0
		var height := streak.offset_bottom - streak.offset_top
		streak.offset_top += speed * delta
		streak.offset_bottom = streak.offset_top + height
		if streak.offset_top > 360.0:
			streak.offset_top = -height
			streak.offset_bottom = 0.0
	_refresh_prompt()
	if InputSource.is_attack_just_pressed():
		try_use()


func work_position(id: String) -> Vector2:
	if id == "bridge":
		return Vector2(390, 196)
	return Vector2.ZERO


func action_prompt() -> String:
	if Keeper.bridge_repaired:
		return ""
	if $Player.position.distance_to(work_position("bridge")) > REACH:
		return ""
	if not Keeper.has_wood_hammer:
		return "The wood hammer is in the west cottage."
	if Keeper.timbers < 1 and Keeper.straps < 2:
		return "Need a timber and both straps."
	if Keeper.timbers < 1:
		return "Need one timber for the bridge."
	if Keeper.straps < 2:
		return "Need both iron straps."
	return "Repair the bridge with both."


func try_use() -> void:
	if Keeper.bridge_repaired:
		return
	if $Player.position.distance_to(work_position("bridge")) > REACH:
		return
	if not Keeper.has_wood_hammer or Keeper.timbers < 1 or Keeper.straps < 2:
		return
	Keeper.timbers -= 1
	Keeper.straps = 0
	Keeper.bridge_repaired = true
	_finish_bridge()
	_sync_carry()


func _build_bridge() -> void:
	if Keeper.bridge_repaired:
		return
	$Bridge.offset_right = 420.0
	_stub = ColorRect.new()
	_stub.name = "BridgeStub"
	_stub.offset_left = 500.0
	_stub.offset_top = 152.0
	_stub.offset_right = 528.0
	_stub.offset_bottom = 232.0
	_stub.color = WOOD
	_stub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stub)
	_gap = StaticBody2D.new()
	_gap.name = "Gap"
	_gap.position = Vector2(408, 156)
	_gap.collision_layer = 1
	_gap.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(96, 72)
	shape.shape = box
	shape.position = box.size * 0.5
	_gap.add_child(shape)
	add_child(_gap)


func _finish_bridge() -> void:
	$Bridge.offset_right = 528.0
	if _stub != null and is_instance_valid(_stub):
		_stub.visible = false
	if _gap != null and is_instance_valid(_gap):
		_gap.collision_layer = 0
		for child in _gap.get_children():
			if child is CollisionShape2D:
				(child as CollisionShape2D).disabled = true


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
	var forest: Script = load("res://scripts/forest.gd")
	forest.return_spawn = forest.RIVER_RETURN
	if not SceneFade.change_to(FOREST_SCENE):
		return
	_leaving = true


func _on_right_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not SceneFade.change_to(LAKESIDE_SCENE):
		return
	_leaving = true
