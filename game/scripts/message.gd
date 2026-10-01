extends CanvasLayer

## The top-left line. One message at a time, on a dark panel, so cream
## text stays readable over grass, sky, and the village painting.
## An empty line falls back to the walk hint. Later, one line of speech
## uses this same panel.


const HINT := "WASD or stick to walk. Space to use."
const INK := Color("#3a2a20", 0.88)
const CREAM := Color("#f3ead4")
const MAX_WIDTH := 280.0

var _label: Label


func _ready() -> void:
	layer = 20
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(12, 8)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _backing())
	add_child(panel)

	_label = Label.new()
	_label.name = "Line"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override("font_color", CREAM)
	_label.add_theme_font_size_override("font_size", 14)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_label)
	set_line("")


func set_line(text: String) -> void:
	var line := text if text != "" else HINT
	if _label.text == line:
		return
	_label.text = line
	var font := _label.get_theme_default_font()
	var font_size := _label.get_theme_default_font_size()
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_label.custom_minimum_size = Vector2(minf(width, MAX_WIDTH), 0)


func _backing() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box
