extends CanvasLayer

## The bottom-left thumb stick. It lives on Leaf, so every place has it.
## A mouse drag stands in for a thumb. Movement goes through InputSource.
## The ring and the knob are pictures. The travel is unchanged.


const UiStyle = preload("res://scripts/ui_style.gd")
const STICK_RADIUS := 36.0
const RING := preload("res://assets/ui/stick_ring.png")
const KNOB := preload("res://assets/ui/stick_knob.png")

var _base: TextureRect
var _knob: TextureRect
var _dragging: bool = false
var _origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 30
	_base = TextureRect.new()
	_base.name = "StickBase"
	_base.texture = RING
	_base.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_base.stretch_mode = TextureRect.STRETCH_SCALE
	_base.anchor_top = 1.0
	_base.anchor_bottom = 1.0
	_base.offset_left = 16.0
	_base.offset_top = -104.0
	_base.offset_right = 104.0
	_base.offset_bottom = -16.0
	_base.modulate.a = UiStyle.CONTROL_ALPHA
	_base.gui_input.connect(_on_stick_input)
	add_child(_base)

	_knob = TextureRect.new()
	_knob.name = "Knob"
	_knob.texture = KNOB
	_knob.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_knob.stretch_mode = TextureRect.STRETCH_SCALE
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.position = Vector2(30, 30)
	_knob.size = Vector2(28, 28)
	_base.add_child(_knob)
	_origin = _knob.position


func _on_stick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_dragging = event.pressed
		if not event.pressed:
			_reset_stick()
		else:
			_aim_stick(event.position)
	elif event is InputEventScreenDrag:
		_aim_stick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_aim_stick(event.position)
		else:
			_reset_stick()
	elif event is InputEventMouseMotion and _dragging:
		_aim_stick(event.position)


func _aim_stick(local_pos: Vector2) -> void:
	var centre := _base.size * 0.5
	var offset := local_pos - centre
	if offset.length() > STICK_RADIUS:
		offset = offset.normalized() * STICK_RADIUS
	_knob.position = centre + offset - _knob.size * 0.5
	InputSource.set_touch_vector(offset)


func _reset_stick() -> void:
	_dragging = false
	_knob.position = _origin
	InputSource.set_touch_vector(Vector2.ZERO)


func _exit_tree() -> void:
	InputSource.set_touch_vector(Vector2.ZERO)
