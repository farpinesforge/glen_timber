extends Node

## The single place gameplay code reads input from.
##
## Registered as the `InputSource` autoload. Gameplay never calls `Input`
## directly, so the same player script works with a keyboard on desktop and
## with an on-screen joystick on a phone. Touch UI feeds this node through
## `set_touch_vector()` and `set_touch_attack()`.

var _touch_vector: Vector2 = Vector2.ZERO
var _touch_attack: bool = false
var _touch_attack_consumed: bool = true
var _blocked: bool = false


## SceneFade sets this for the brief black fade. Held keys and the stick
## both read as idle until the new scene has faded in.
func set_blocked(blocked: bool) -> void:
	_blocked = blocked
	if blocked:
		_touch_vector = Vector2.ZERO
		_touch_attack = false
		_touch_attack_consumed = true


## Normalised movement direction, or Vector2.ZERO when idle.
func get_move_vector() -> Vector2:
	if _blocked:
		return Vector2.ZERO
	if _touch_vector != Vector2.ZERO:
		return _touch_vector.normalized()

	var keyboard := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	return keyboard.normalized() if keyboard.length() > 0.0 else Vector2.ZERO


## True on the frame the attack button is first pressed.
func is_attack_just_pressed() -> bool:
	if _blocked:
		return false
	if _touch_attack and not _touch_attack_consumed:
		_touch_attack_consumed = true
		return true
	return Input.is_action_just_pressed("attack")


## Called by the touch joystick each frame. Pass Vector2.ZERO when released.
func set_touch_vector(direction: Vector2) -> void:
	_touch_vector = direction


## Called by the touch attack button.
func set_touch_attack(pressed: bool) -> void:
	if pressed and not _touch_attack:
		_touch_attack_consumed = false
	_touch_attack = pressed
