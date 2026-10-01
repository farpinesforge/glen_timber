extends CanvasLayer

## The bottom-right button, under the right thumb, in every place.
## It does not choose a tool. The place he is standing in decides what
## the press means. Space does the same thing.


const GOLD := Color("#e0c36a", 0.9)
const INK := Color("#3a2a20")


func _ready() -> void:
	layer = 30
	var button := ColorRect.new()
	button.name = "UseButton"
	button.color = GOLD
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -88.0
	button.offset_top = -56.0
	button.offset_right = -16.0
	button.offset_bottom = -16.0
	button.gui_input.connect(_on_use)
	add_child(button)

	var caption := Label.new()
	caption.text = "Use"
	caption.position = Vector2(22, 10)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_color_override("font_color", INK)
	caption.add_theme_font_size_override("font_size", 14)
	button.add_child(caption)


func _on_use(event: InputEvent) -> void:
	var pressed := false
	var released := false
	if event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
	if pressed:
		InputSource.set_touch_attack(true)
	elif released:
		InputSource.set_touch_attack(false)


func _exit_tree() -> void:
	InputSource.set_touch_attack(false)
