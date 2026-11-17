extends RefCounted

## Leaf and the props he can walk in front of or behind share one sort.
## His feet are his origin. A tree is two pieces of the same picture: the
## trunk sorts at the top of the stump, so his legs stay in front of it,
## and the crown sorts at the bottom of the leaves, so the canopy covers
## him once he steps behind that line. A cottage, a crate, or a bush is
## one piece, sorted at its feet. Ground, water, and the village painting
## stay behind him.


# First row that is only trunk. The leaves that hang beside the trunk
# stay with the crown.
const SPLIT := {
	"res://assets/sprites/props/tree_round.png": 44,
	"res://assets/sprites/props/tree_great.png": 57,
	"res://assets/sprites/props/tree_pine.png": 62,
}

# The crown's line sits a little south of that row, the trunk's a little
# north, so there is a band where he is in front of the stump and behind
# the leaves.
const CROWN_SOUTH := 6.0
const TRUNK_NORTH := 4.0

const SKIP_GROUPS: Array[String] = ["Flow", "Paths", "Colliders", "Walls", "HUD", "Trees"]


static func prepare(scene: Node2D) -> void:
	if scene.has_meta(&"depth_sorted"):
		return
	scene.set_meta(&"depth_sorted", true)
	scene.y_sort_enabled = true
	var player := scene.get_node_or_null("Player") as CanvasItem
	if player != null:
		player.z_index = 0
	_anchor_groups(scene)
	_dress_loose(scene)
	_dress_sprites(scene)


static func _anchor_groups(node: Node) -> void:
	for child in node.get_children():
		if _leave_alone(child):
			continue
		if child is Node2D and _is_prop_group(child):
			_anchor_group(child as Node2D)
		elif child is Node2D:
			_anchor_groups(child)


static func _is_prop_group(node: Node) -> bool:
	if node is Area2D or String(node.name) in SKIP_GROUPS:
		return false
	var plain := 0
	var nested := 0
	for child in node.get_children():
		if child is CollisionShape2D:
			continue
		if child is Control:
			var picture := child as CanvasItem
			if picture.z_index < 0 or picture.material != null:
				continue
			plain += 1
		elif child is Node2D:
			nested += 1
	# A folder of other nodes (the woods, the path) is not one object.
	return plain > 0 and nested == 0


static func _anchor_group(node: Node2D) -> void:
	if node.has_meta(&"feet_anchored"):
		return
	var bottom := 0.0
	var found := false
	for child in node.get_children():
		if child is Control and (child as CanvasItem).z_index >= 0 and (child as CanvasItem).material == null:
			var foot := _bounds(child as Control).end.y
			if not found or foot > bottom:
				bottom = foot
				found = true
	if not found or bottom <= 0.5:
		return
	# Move the origin to the feet and shift every child back, including the
	# collision shape, so the picture and the solid stay where they were.
	node.position.y += bottom
	for child in node.get_children():
		if child is Node2D or child is Control:
			child.position.y -= bottom
	node.y_sort_enabled = false
	node.set_meta(&"feet_anchored", true)
	var parent := node.get_parent()
	if parent is Node2D:
		_sort_chain(parent as Node2D)


static func _dress_loose(node: Node) -> void:
	var rects: Array[ColorRect] = []
	_collect_rects(node, rects)
	for rect in rects:
		if _should_wrap(rect):
			_wrap_rect(rect)


static func _should_wrap(rect: ColorRect) -> bool:
	if rect.z_index < 0 or rect.z_index >= 2:
		return false
	if rect.material != null or _is_ground_picture(String(rect.name)):
		return false
	if rect.get_parent() is Area2D or _under_anchored(rect) or _under_ui(rect):
		return false
	var bounds := _bounds(rect)
	if bounds.size.y < 1.0:
		return false
	# A field-sized rectangle is ground, even if its name is not.
	if bounds.size.y > 180.0 and bounds.size.x > 300.0:
		return false
	return true


static func _wrap_rect(rect: ColorRect) -> void:
	var parent := rect.get_parent()
	if parent == null:
		return
	var bounds := _bounds(rect)
	var pivot := Node2D.new()
	pivot.name = rect.name
	pivot.position = Vector2(bounds.position.x, bounds.end.y)
	rect.name = "Picture"
	rect.z_index = 0
	parent.remove_child(rect)
	parent.add_child(pivot)
	pivot.add_child(rect)
	rect.position = Vector2(0.0, -bounds.size.y)
	rect.set_meta(&"feet_anchored", true)
	if parent is Node2D:
		_sort_chain(parent as Node2D)


static func _dress_sprites(node: Node) -> void:
	var sprites: Array[Sprite2D] = []
	_collect_sprites(node, sprites)
	for sprite in sprites:
		if _is_backdrop(sprite):
			sprite.z_index = -2
			continue
		var split := _split_row(sprite)
		if split < 0 or sprite.has_meta(&"depth_split"):
			continue
		_split_tree(sprite, split)


static func _split_tree(sprite: Sprite2D, split: int) -> void:
	var parent := sprite.get_parent() as Node2D
	if parent == null or sprite.texture == null:
		return
	var width := sprite.texture.get_width()
	var height := sprite.texture.get_height()
	var origin := sprite.position
	var split_y := origin.y + float(split)
	var crown := _piece(sprite, Rect2(0, 0, width, split), origin, split_y + CROWN_SOUTH)
	crown.name = "Crown"
	var trunk := _piece(sprite, Rect2(0, split, width, height - split), origin + Vector2(0, split), split_y - TRUNK_NORTH)
	trunk.name = "Trunk"
	parent.add_child(crown)
	parent.add_child(trunk)
	sprite.visible = false
	sprite.set_meta(&"depth_split", true)
	_sort_chain(parent)


static func _piece(src: Sprite2D, region: Rect2, draw_at: Vector2, sort_y: float) -> Node2D:
	var pivot := Node2D.new()
	pivot.position = Vector2(draw_at.x, sort_y)
	var part := Sprite2D.new()
	part.name = "Sprite"
	part.texture = src.texture
	part.centered = false
	part.flip_h = src.flip_h
	part.flip_v = src.flip_v
	part.region_enabled = true
	part.region_rect = region
	part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	part.position = Vector2(0.0, draw_at.y - sort_y)
	pivot.add_child(part)
	return pivot


static func _split_row(sprite: Sprite2D) -> int:
	if sprite.texture == null:
		return -1
	var path := String(sprite.texture.resource_path)
	if not SPLIT.has(path):
		return -1
	return int(SPLIT[path])


static func _is_backdrop(sprite: Sprite2D) -> bool:
	if sprite.texture == null:
		return false
	return String(sprite.texture.resource_path).contains("/backgrounds/")


static func _is_ground_picture(node_name: String) -> bool:
	var lowered := node_name.to_lower()
	if lowered.begins_with("path") or lowered.begins_with("flower") or lowered.begins_with("fall") or lowered.begins_with("streak") or lowered.begins_with("water") or lowered.begins_with("bridge"):
		return true
	return lowered in [
		"ground", "floor", "dock", "boat", "lake", "channel", "waterfall",
		"sky", "shore", "pool", "crack", "planks", "trench", "opening",
		"assembly", "northernarea", "visible",
	]


static func _bounds(control: Control) -> Rect2:
	if control.size.x >= 1.0 and control.size.y >= 1.0:
		return Rect2(control.position, control.size)
	return Rect2(
		control.offset_left,
		control.offset_top,
		control.offset_right - control.offset_left,
		control.offset_bottom - control.offset_top
	)


static func _sort_chain(node: Node2D) -> void:
	var current: Node = node
	while current is Node2D and current.name != "Player":
		(current as Node2D).y_sort_enabled = true
		current = current.get_parent()


static func _collect_rects(node: Node, into: Array[ColorRect]) -> void:
	for child in node.get_children():
		if _leave_alone(child):
			continue
		if child is ColorRect:
			into.append(child as ColorRect)
		_collect_rects(child, into)


static func _collect_sprites(node: Node, into: Array[Sprite2D]) -> void:
	for child in node.get_children():
		if _leave_alone(child):
			continue
		if child is Sprite2D:
			into.append(child as Sprite2D)
		_collect_sprites(child, into)


static func _leave_alone(node: Node) -> bool:
	return node.name == "Player" or node is CanvasLayer or node is TileMapLayer


static func _under_anchored(node: Node) -> bool:
	var current := node.get_parent()
	while current != null:
		if current.has_meta(&"feet_anchored"):
			return true
		current = current.get_parent()
	return false


static func _under_ui(node: Node) -> bool:
	var current := node
	while current != null:
		if current is CanvasLayer or current.name == "Player":
			return true
		current = current.get_parent()
	return false
