extends CanvasLayer

## The top-right corner. Pictures of what Leaf is carrying, and a count
## beside logs and boards. Nothing here is selected. The one Use button
## still decides the action.


const ICON := Vector2(32, 32)
const CREAM := Color("#f3ead4")
const INK := Color("#3a2a20", 0.88)

const Keeper = preload("res://scripts/keeper.gd")
const AXE_RUSTY := preload("res://assets/sprites/items/tools/axe_rusty.png")
const AXE_RESTORED := preload("res://assets/sprites/items/tools/axe_restored.png")
const STONES := preload("res://assets/sprites/items/materials/stones.png")
const BUILDING_STONE := preload("res://assets/sprites/items/materials/building_stone.png")
const IRON := preload("res://assets/sprites/items/materials/iron.png")
const LOG := preload("res://assets/sprites/items/materials/log.png")
const TRUNK := preload("res://assets/sprites/items/materials/trunk.png")
const BOARDS := preload("res://assets/sprites/items/materials/boards.png")
const TIMBER := preload("res://assets/sprites/items/materials/timber.png")
const STRAPS := preload("res://assets/sprites/items/materials/straps.png")
const BLADE := preload("res://assets/sprites/items/tools/saw_blade.png")
const WOOD_HAMMER := preload("res://assets/sprites/items/tools/wood_hammer.png")
const STONE_HAMMER := preload("res://assets/sprites/items/tools/stone_hammer.png")

var _plate: PanelContainer
var _bar: HBoxContainer
var _shown := ""


func _ready() -> void:
	layer = 20
	_plate = PanelContainer.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.anchor_left = 1.0
	_plate.anchor_right = 1.0
	_plate.offset_left = -12.0
	_plate.offset_top = 8.0
	_plate.offset_right = -12.0
	_plate.offset_bottom = 8.0
	_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_plate.grow_vertical = Control.GROW_DIRECTION_END
	var backing := StyleBoxFlat.new()
	backing.bg_color = INK
	backing.content_margin_left = 8
	backing.content_margin_right = 8
	backing.content_margin_top = 4
	backing.content_margin_bottom = 4
	_plate.add_theme_stylebox_override("panel", backing)
	add_child(_plate)

	_bar = HBoxContainer.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.alignment = BoxContainer.ALIGNMENT_END
	_bar.add_theme_constant_override("separation", 12)
	_plate.add_child(_bar)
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
	elif Keeper.axe == "restored" or Keeper.axe == "improved":
		_add_picture("Axe", AXE_RESTORED)
	if Keeper.has_wood_hammer:
		_add_picture("WoodHammer", WOOD_HAMMER)
	if Keeper.has_stone_hammer:
		_add_picture("StoneHammer", STONE_HAMMER)
	if Keeper.has_stones:
		_add_picture("Stones", STONES)
	if Keeper.has_building_stone:
		_add_picture("Stone", BUILDING_STONE)
	if Keeper.has_iron or Keeper.has_better_iron or Keeper.has_rough_iron:
		_add_picture("Iron", IRON)
	if Keeper.has_blade:
		_add_picture("Blade", BLADE)
	var carried_logs := Keeper.logs + Keeper.large_logs
	if carried_logs > 0:
		_add_stack("Logs", LOG, carried_logs)
	if Keeper.trunks > 0:
		_add_stack("Trunks", TRUNK, Keeper.trunks)
	if Keeper.boards > 0:
		_add_stack("Boards", BOARDS, Keeper.boards)
	if Keeper.timbers > 0:
		_add_stack("Timbers", TIMBER, Keeper.timbers)
	if Keeper.straps > 0:
		_add_stack("Straps", STRAPS, Keeper.straps)
	_plate.visible = _bar.get_child_count() > 0


func _held() -> String:
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s|%d|%d|%d|%d|%d|%d" % [
		Keeper.axe,
		Keeper.has_wood_hammer,
		Keeper.has_stone_hammer,
		Keeper.has_stones,
		Keeper.has_building_stone,
		Keeper.has_iron,
		Keeper.has_better_iron,
		Keeper.has_rough_iron,
		Keeper.has_blade,
		Keeper.logs,
		Keeper.large_logs,
		Keeper.boards,
		Keeper.trunks,
		Keeper.timbers,
		Keeper.straps,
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
