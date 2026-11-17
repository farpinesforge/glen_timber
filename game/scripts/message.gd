extends CanvasLayer

## The top-left line. One message at a time, on a dark panel, so cream
## text stays readable over grass, sky, and the village painting.
## An empty line falls back to the walk hint. Later, one line of speech
## uses this same panel. With nothing in reach, the line names the next
## step. An action turns the wood edge gold.


const UiStyle = preload("res://scripts/ui_style.gd")
const Guide = preload("res://scripts/guide.gd")

const MAX_WIDTH := 280.0

var _label: Label
var _box: StyleBoxFlat
var _acting := false


func _ready() -> void:
	layer = 20
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(12, 8)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = UiStyle.panel(UiStyle.WOOD, 12, 8)
	panel.add_theme_stylebox_override("panel", _box)
	add_child(panel)

	_label = Label.new()
	_label.name = "Line"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyle.apply(_label, UiStyle.CREAM)
	panel.add_child(_label)
	set_line("")


func set_line(text: String) -> void:
	var acting := text != ""
	var line := text if acting else Guide.line()
	if _label.text == line and _acting == acting:
		return
	_acting = acting
	_label.text = line
	_box.border_color = UiStyle.GOLD if acting else UiStyle.WOOD
	var width := _label.get_theme_font("font").get_string_size(
		line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE
	).x
	_label.custom_minimum_size = Vector2(minf(width, MAX_WIDTH), 0)
