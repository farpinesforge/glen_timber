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

const TEST_DIR := "res://tests"
const TIMEOUT_SECONDS := 120.0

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
		print("No test files found in %s." % TEST_DIR)
		quit(0)
		return

	var total := 0
	var failed := 0

	for path in files:
		var script: Resource = load(path)
		if script == null:
			print("  FAIL  %s: could not load script" % path)
			failed += 1
			total += 1
			continue

		var instance = script.new()
		for method in instance.get_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue

			total += 1
			_running = "%s::%s" % [path.get_file(), name]
			instance.failures.clear()
			await instance.callv(name, [])

			if instance.failures.is_empty():
				print("  PASS  %s::%s" % [path.get_file(), name])
			else:
				failed += 1
				print("  FAIL  %s::%s" % [path.get_file(), name])
				for failure in instance.failures:
					print("        %s" % failure)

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
