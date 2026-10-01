extends CanvasLayer

## The gold button on the right, where a scene still has one.
## The thumb stick is on the player, so every place has the same one.

@onready var _attack: ColorRect = get_node_or_null("AttackButton")


func _ready() -> void:
	if _attack != null:
		_attack.gui_input.connect(_on_attack_input)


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
	InputSource.set_touch_attack(false)
