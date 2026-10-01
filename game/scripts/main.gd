extends Node2D

## The first playable room: a Zelda-sized screen, walls, one hero, one goblin.

const WALL_THICKNESS := 16.0
const ROOM := Vector2(640, 360)


func _ready() -> void:
	_paint_floor()
	_build_walls()
	var goblin := get_node_or_null("Goblin")
	if goblin and goblin.has_signal("died"):
		goblin.died.connect(_on_goblin_died)
	print("Game booted. First room ready. WASD move, Space attack — or use the on-screen stick.")


func _paint_floor() -> void:
	$Floor.color = Palette.FLOOR
	$Floor.size = ROOM


func _build_walls() -> void:
	var rects := [
		Rect2(0, 0, ROOM.x, WALL_THICKNESS),
		Rect2(0, ROOM.y - WALL_THICKNESS, ROOM.x, WALL_THICKNESS),
		Rect2(0, 0, WALL_THICKNESS, ROOM.y),
		Rect2(ROOM.x - WALL_THICKNESS, 0, WALL_THICKNESS, ROOM.y),
		Rect2(300, 150, 48, 48),
	]
	for rect in rects:
		_add_wall(rect)


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position

	var visual := ColorRect.new()
	visual.color = Palette.WALL
	visual.size = rect.size
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(visual)

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.size * 0.5
	body.add_child(shape)

	$Walls.add_child(body)


func _on_goblin_died() -> void:
	var message := get_node_or_null("Player/Message")
	if message != null and message.has_method("set_line"):
		message.set_line("The goblin falls. That's the first room.")
	print("Goblin defeated.")
