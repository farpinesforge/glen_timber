extends CanvasLayer

## The bottom-right button, under the right thumb, in every place.
## It does not choose a tool. The place he is standing in decides what
## the press means. Space does the same thing.


const UiStyle = preload("res://scripts/ui_style.gd")
const PLATE := preload("res://assets/ui/use_plate.png")
const PLATE_DOWN := preload("res://assets/ui/use_plate_down.png")

var _button: TextureRect
var _caption: Label


func _ready() -> void:
	layer = 30
	_button = TextureRect.new()
	_button.name = "UseButton"
	_button.texture = PLATE
	_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_button.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_button.stretch_mode = TextureRect.STRETCH_SCALE
	_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -104.0
	_button.offset_top = -64.0
	_button.offset_right = -16.0
	_button.offset_bottom = -16.0
	_button.modulate.a = UiStyle.CONTROL_ALPHA
	_button.gui_input.connect(_on_use)
	add_child(_button)

	_caption = Label.new()
	_caption.name = "Caption"
	_caption.text = "Use"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiStyle.apply(_caption, UiStyle.INK_SOLID)
	_button.add_child(_caption)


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
		_button.texture = PLATE_DOWN
		_caption.offset_top = 2.0
		_caption.offset_bottom = 2.0
		InputSource.set_touch_attack(true)
	elif released:
		_button.texture = PLATE
		_caption.offset_top = 0.0
		_caption.offset_bottom = 0.0
		InputSource.set_touch_attack(false)


func _exit_tree() -> void:
	InputSource.set_touch_attack(false)
