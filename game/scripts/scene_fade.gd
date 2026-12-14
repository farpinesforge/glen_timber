extends CanvasLayer

## A short fade around every scene change.
##
## The screen goes black, the scene swaps, then the picture comes back.
## The whole thing is under a second. InputSource ignores movement and
## buttons until the fade-in finishes, so a held key cannot walk the new
## scene during the cut. Headless tests skip the wait.


## Headless runs skip the swap. Let integration tests verify the actual
## destination passed by the handler, even when two doors look identical.
signal headless_transition(path: String)

const FADE_OUT := 0.22
const FADE_IN := 0.28

const Keeper = preload("res://scripts/keeper.gd")

var _busy: bool = false
var _cover: ColorRect


func _ready() -> void:
	layer = 100
	_cover = ColorRect.new()
	_cover.color = Color(0, 0, 0, 0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)


func cover() -> void:
	if _cover != null:
		_cover.color.a = 1.0


func uncover() -> void:
	if _cover != null:
		_cover.color.a = 0.0


func change_to(path: String, covered: bool = false) -> bool:
	## False when a fade is already running. Callers must not treat that as
	## a departure, or the scene they are standing in stays locked.
	## covered skips the fade-out. The resume at launch uses it so the yard
	## does not flash before the saved place.
	if _busy:
		return false
	_carry_player_facing()
	if DisplayServer.get_name() == "headless":
		headless_transition.emit(path)
		# Tests load the destination themselves. Swapping the scene here
		# would consume return_spawn before that load.
		return true
	_busy = true
	InputSource.set_blocked(true)
	_play(path, covered)
	return true


func _carry_player_facing() -> void:
	var body := get_tree().get_first_node_in_group("player")
	if body == null:
		return
	var direction: Vector2 = body.get("facing")
	if direction == Vector2.ZERO:
		return
	var player_script: Script = load("res://scripts/player.gd")
	player_script.carried_facing = direction


func _play(path: String, covered: bool) -> void:
	if covered:
		_cover.color.a = 1.0
	else:
		var fade_out := create_tween()
		fade_out.tween_property(_cover, "color:a", 1.0, FADE_OUT)
		await fade_out.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path:
		await get_tree().process_frame
	Keeper.save_current(get_tree())
	var fade_in := create_tween()
	fade_in.tween_property(_cover, "color:a", 0.0, FADE_IN)
	await fade_in.finished
	_busy = false
	InputSource.set_blocked(false)
