extends CanvasLayer

## On-screen stick (left) and attack button (right).
## Mouse-drag on desktop stands in for a thumb so we can judge the layout
## without an iPhone in hand. Both paths feed InputSource.

const STICK_RADIUS := 36.0

var _dragging: bool = false
var _origin: Vector2 = Vector2.ZERO

@onready var _base: ColorRect = $StickBase
@onready var _knob: ColorRect = $StickBase/Knob
@onready var _attack: ColorRect = $AttackButton


func _ready() -> void:
	_base.gui_input.connect(_on_stick_input)
	_attack.gui_input.connect(_on_attack_input)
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


func _on_attack_input(event: InputEvent) -> void:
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
	InputSource.set_touch_vector(Vector2.ZERO)
	InputSource.set_touch_attack(false)
