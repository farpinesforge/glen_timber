extends CanvasLayer

## The bottom-left thumb stick. It lives on Leaf, so every place has it.
## A mouse drag stands in for a thumb. Movement goes through InputSource.


const STICK_RADIUS := 36.0

var _base: ColorRect
var _knob: ColorRect
var _dragging: bool = false
var _origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 30
	_base = ColorRect.new()
	_base.name = "StickBase"
	_base.anchor_top = 1.0
	_base.anchor_bottom = 1.0
	_base.offset_left = 16.0
	_base.offset_top = -104.0
	_base.offset_right = 104.0
	_base.offset_bottom = -16.0
	_base.color = Color(1, 1, 1, 0.18)
	_base.gui_input.connect(_on_stick_input)
	add_child(_base)

	_knob = ColorRect.new()
	_knob.name = "Knob"
	_knob.position = Vector2(28, 28)
	_knob.size = Vector2(32, 32)
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.color = Color(0.239, 0.494, 0.651, 0.85)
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
