extends SceneTree

## Headless test runner.
##
##     godot --headless --path game --script res://tests/run_tests.gd
##
## Discovers every `res://tests/test_*.gd`, instantiates it, and runs each
## method whose name starts with `test_`. Exits non-zero and prints
## "TESTS FAILED" if anything fails, which is what the studio's QA agent
## checks for.
##
## A test may `await` (see `case.gd`). The suite runs as a coroutine that the
## main loop resumes each frame, so a test can let physics tick and watch a
## signal such as `body_entered` actually fire. Nothing fires inside
## `_initialize`, so a test that never awaits can only inspect state.

const Case = preload("res://tests/case.gd")
const TEST_DIR := "res://tests"
const TIMEOUT_SECONDS := 120.0

# A GDScript runtime error can abort a method and return control to callv
# exactly like a successful return. Observe Godot's error stream as well.
class TestErrors extends Logger:
	var _messages: Array[String] = []
	var _mutex := Mutex.new()

	func _log_error(_fn: String, file: String, line: int, code: String, reason: String,
			_notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == Logger.ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_messages.append("%s:%d %s %s" % [file, line, code, reason])
		_mutex.unlock()

	func take() -> Array[String]:
		_mutex.lock()
		var result := _messages
		_messages = []
		_mutex.unlock()
		return result


var _deadline_us := 0
var _running := ""


func _initialize() -> void:
	_deadline_us = Time.get_ticks_usec() + int(TIMEOUT_SECONDS * 1_000_000)
	# Fire and forget: the suite parks on its first await and the main loop
	# resumes it. Awaiting it here would deadlock, because _initialize runs
	# before the first frame.
	_run_suite()


func _process(_delta: float) -> bool:
	if Time.get_ticks_usec() > _deadline_us:
		print("")
		print("TESTS FAILED: timed out after %ds waiting on %s." % [int(TIMEOUT_SECONDS), _running])
		print("A test awaited something that never happened.")
		quit(1)
		return true
	return false


func _run_suite() -> void:
	var files := _discover()
	if files.is_empty():
		print("TESTS FAILED: no test files found in %s." % TEST_DIR)
		quit(1)
		return

	var errors := TestErrors.new()
	OS.add_logger(errors)
	var total := 0
	var failed := 0

	for path in files:
		var script := load(path) as Script
		if script == null or not script.can_instantiate():
			print("  FAIL  %s: could not load script" % path)
			for message in errors.take():
				print("        ", message)
			failed += 1
			total += 1
			continue

		var before := total
		var instance = script.new()
		if not instance is Case:
			print("  FAIL  %s: must extend res://tests/case.gd" % path)
			total += 1
			failed += 1
			continue
		for method in instance.get_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue

			total += 1
			_running = "%s::%s" % [path.get_file(), name]
			instance.failures.clear()
			instance.assertions = 0
			await instance.callv(name, [])

			instance.failures.append_array(errors.take())
			if instance.assertions == 0:
				instance.failures.append("No assertions ran")
			if instance.failures.is_empty():
				print("  PASS  %s::%s" % [path.get_file(), name])
			else:
				failed += 1
				print("  FAIL  %s::%s" % [path.get_file(), name])
				for failure in instance.failures:
					print("        %s" % failure)

		if total == before:
			print("  FAIL  %s: no test methods discovered" % path)
			total += 1
			failed += 1

	OS.remove_logger(errors)
	print("")
	if failed > 0:
		print("TESTS FAILED: %d of %d failed." % [failed, total])
		quit(1)
	else:
		print("TESTS PASSED: %d of %d passed." % [total, total])
		quit(0)


func _discover() -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(TEST_DIR)
	if dir == null:
		return found

	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.begins_with("test_") and entry.ends_with(".gd"):
			found.append("%s/%s" % [TEST_DIR, entry])
		entry = dir.get_next()
	dir.list_dir_end()

	found.sort()
	return found
