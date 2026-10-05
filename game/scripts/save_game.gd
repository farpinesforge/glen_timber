extends Node

## Loads the save before the first place appears, writes it when the facts
## change, and writes it again when the app is paused or the window closes.
## Headless runs, including the suite, leave the file alone.


const Keeper = preload("res://scripts/keeper.gd")

var _sig := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	Keeper.load_game()
	_sig = Keeper.signature()


func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sig := Keeper.signature()
	if sig == _sig:
		return
	_sig = sig
	Keeper.save_current(get_tree())


func _notification(what: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Keeper.save_current(get_tree())
		_sig = Keeper.signature()
