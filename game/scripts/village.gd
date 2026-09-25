extends Node2D

## Village v1: the painting is the map. 640×360 is the design view;
## iPhones fill the screen and usually show a bit more width.
## The carpenter walks, the camera follows, the rest scrolls into view.
##
## Collision is the CollisionTiles TileMapLayer (16×16). Edit it in Godot:
## select CollisionTiles, stamp or right-click-erase the magenta tile, save.
## The paint is hidden while playing unless show_collision_paint is on.

const MAP := Vector2(1024, 384)
const TILE := 16
const GRID := Vector2i(64, 24)
const WALL := 16.0

@export var show_collision_paint: bool = false


func _ready() -> void:
	_lock_camera()
	_build_bounds()
	_hide_collision_paint()
	var view := get_viewport().get_visible_rect().size
	print("Village v1. WASD or stick to walk. View %dx%d (design 640x360)." % [int(view.x), int(view.y)])


func camera_limits() -> Rect2:
	return Rect2(Vector2.ZERO, MAP)


func collider_rects() -> Array[Rect2]:
	## Map-edge walls only. Buildings, water, and fences live on CollisionTiles.
	return [
		Rect2(-WALL, 0.0, WALL, MAP.y),
		Rect2(MAP.x, 0.0, WALL, MAP.y),
		Rect2(0.0, -WALL, MAP.x, WALL),
		Rect2(0.0, MAP.y, MAP.x, WALL),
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
