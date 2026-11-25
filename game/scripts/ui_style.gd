extends RefCounted

## Shared HUD colours, the pixel font, and the wood-edged panel.
## The stick, the Use plate, and this font are pictures in assets/ui/.


const INK := Color("#3a2a20", 0.88)
const INK_SOLID := Color("#3a2a20")
const CREAM := Color("#f3ead4")
const WOOD := Color("#8b5e3c")
const GOLD := Color("#e0c36a")
## The stick and the Use plate sit over the ground, so they stay partly see-through.
const CONTROL_ALPHA := 0.6

const CELL_W := 12
const CELL_H := 16
const COLUMNS := 16
const FIRST := 32
const GLYPHS := 95
const FONT_SIZE := 16
const ASCENT := 14.0
const DESCENT := 2.0

static var _font: FontFile


static func font() -> FontFile:
	if _font == null:
		_font = _make_font()
	return _font


static func apply(label: Label, color: Color) -> void:
	label.add_theme_font_override("font", font())
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 0)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func panel(edge: Color, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK
	box.anti_aliasing = false
	box.set_border_width_all(2)
	box.border_color = edge
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


static func _make_font() -> FontFile:
	var face := FontFile.new()
	face.font_name = "Oak"
	face.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	face.hinting = TextServer.HINTING_NONE
	face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	face.generate_mipmaps = false
	face.oversampling = 1.0
	face.fixed_size = FONT_SIZE
	face.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_DISABLE
	var texture := load("res://assets/ui/font.png") as Texture2D
	var image := texture.get_image() if texture != null else null
	if image == null:
		push_error("HUD font failed to load")
		return face
	var size := Vector2i(FONT_SIZE, 0)
	face.set_cache_ascent(0, FONT_SIZE, ASCENT)
	face.set_cache_descent(0, FONT_SIZE, DESCENT)
	face.set_texture_image(0, size, 0, image)
	for i in GLYPHS:
		var code := FIRST + i
		var column := i % COLUMNS
		var row := int(i / COLUMNS)
		face.set_glyph_texture_idx(0, size, code, 0)
		face.set_glyph_uv_rect(0, size, code, Rect2(column * CELL_W, row * CELL_H, CELL_W, CELL_H))
		face.set_glyph_size(0, size, code, Vector2(CELL_W, CELL_H))
		face.set_glyph_offset(0, size, code, Vector2(0, -ASCENT))
		face.set_glyph_advance(0, FONT_SIZE, code, Vector2(CELL_W, 0))
	return face
