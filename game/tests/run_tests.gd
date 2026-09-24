extends SceneTree

## Headless test runner.
##
##     godot --headless --path game --script res://tests/run_tests.gd
##
## Discovers every `res://tests/test_*.gd`, instantiates it, and runs each
## method whose name starts with `test_`. Exits non-zero and prints
## "TESTS FAILED" if anything fails, which is what the studio's QA agent
## checks for.

const TEST_DIR := "res://tests"


func _initialize() -> void:
	var files := _discover()
	if files.is_empty():
		print("No test files found in %s." % TEST_DIR)
		quit(0)
		return

	var total := 0
	var failed := 0
	var messages: Array[String] = []

	for path in files:
		var script: Resource = load(path)
		if script == null:
			messages.append("%s: could not load script" % path)
			failed += 1
			continue

		var instance = script.new()
		for method in instance.get_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue

			total += 1
			instance.failures.clear()
			instance.callv(name, [])

			if instance.failures.is_empty():
				print("  PASS  %s::%s" % [path.get_file(), name])
			else:
				failed += 1
				print("  FAIL  %s::%s" % [path.get_file(), name])
				for failure in instance.failures:
					var line := "        %s" % failure
					print(line)
					messages.append("%s::%s %s" % [path.get_file(), name, failure])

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
