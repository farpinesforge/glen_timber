extends CanvasLayer

## The top-right corner. Pictures of what Leaf is carrying, and a count
## beside logs and boards. Nothing here is selected. The one Use button
## still decides the action.


const ICON := Vector2(32, 32)
const CREAM := Color("#f3ead4")

const Keeper = preload("res://scripts/keeper.gd")
const AXE_RUSTY := preload("res://assets/sprites/items/tools/axe_rusty.png")
const AXE_RESTORED := preload("res://assets/sprites/items/tools/axe_restored.png")
const STONES := preload("res://assets/sprites/items/materials/stones.png")
const IRON := preload("res://assets/sprites/items/materials/iron.png")
const LOG := preload("res://assets/sprites/items/materials/log.png")
const BOARDS := preload("res://assets/sprites/items/materials/boards.png")

var _bar: HBoxContainer
var _shown := ""


func _ready() -> void:
	layer = 20
	_bar = HBoxContainer.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.alignment = BoxContainer.ALIGNMENT_END
	_bar.add_theme_constant_override("separation", 12)
	_bar.anchor_left = 1.0
	_bar.anchor_right = 1.0
	_bar.offset_left = -340.0
	_bar.offset_top = 8.0
	_bar.offset_right = -12.0
	_bar.offset_bottom = 40.0
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_bar)
	refresh()


func _process(_delta: float) -> void:
	if _held() == _shown:
		return
	refresh()


func refresh() -> void:
	_shown = _held()
	for child in _bar.get_children():
		_bar.remove_child(child)
		child.free()
	if Keeper.axe == "rusty":
		_add_picture("Axe", AXE_RUSTY)
	elif Keeper.axe == "restored":
		_add_picture("Axe", AXE_RESTORED)
	if Keeper.has_stones:
		_add_picture("Stones", STONES)
	if Keeper.has_iron:
		_add_picture("Iron", IRON)
	if Keeper.logs > 0:
		_add_stack("Logs", LOG, Keeper.logs)
	if Keeper.boards > 0:
		_add_stack("Boards", BOARDS, Keeper.boards)


func _held() -> String:
	return "%s|%s|%s|%d|%d" % [
		Keeper.axe, Keeper.has_stones, Keeper.has_iron, Keeper.logs, Keeper.boards
	]


func _add_picture(id: String, texture: Texture2D) -> void:
	var icon := _icon(texture)
	icon.name = id
	_bar.add_child(icon)


func _add_stack(id: String, texture: Texture2D, amount: int) -> void:
	var row := HBoxContainer.new()
	row.name = id
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	row.add_child(_icon(texture))
	var count := Label.new()
	count.name = "Count"
	count.text = str(amount)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_color_override("font_color", CREAM)
	count.add_theme_font_size_override("font_size", 16)
	row.add_child(count)
	_bar.add_child(row)


func _icon(texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
