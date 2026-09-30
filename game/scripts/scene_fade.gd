extends CanvasLayer

## A short fade around every scene change.
##
## The screen goes black, the scene swaps, then the picture comes back.
## The whole thing is under a second. InputSource ignores movement and
## buttons until the fade-in finishes, so a held key cannot walk the new
## scene during the cut. Headless tests skip the wait.


const FADE_OUT := 0.22
const FADE_IN := 0.28

var _busy: bool = false
var _cover: ColorRect


func _ready() -> void:
	layer = 100
	_cover = ColorRect.new()
	_cover.color = Color(0, 0, 0, 0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)


func change_to(path: String) -> void:
	if _busy:
		return
	if DisplayServer.get_name() == "headless":
		get_tree().call_deferred("change_scene_to_file", path)
		return
	_busy = true
	InputSource.set_blocked(true)
	_play(path)


func _play(path: String) -> void:
	var fade_out := create_tween()
	fade_out.tween_property(_cover, "color:a", 1.0, FADE_OUT)
	await fade_out.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var fade_in := create_tween()
	fade_in.tween_property(_cover, "color:a", 0.0, FADE_IN)
	await fade_in.finished
	_busy = false
	InputSource.set_blocked(false)
