extends RefCounted

## Base class for headless tests.
##
## Subclass it with `extends "res://tests/case.gd"`, add methods whose names
## start with `test_`, and call the assertion helpers. `run_tests.gd` discovers
## and runs them. This file is deliberately not named `test_*` so the runner
## does not try to execute the base class itself.
##
## Note: autoloads such as `InputSource` are NOT available under
## `godot --script`, because that replaces the main loop. Instantiate what you
## need directly, e.g. `load("res://scripts/input_source.gd").new()`.

var failures: Array[String] = []
var assertions: int = 0


func assert_true(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append("expected true: %s" % message)


func assert_false(condition: bool, message: String) -> void:
	assert_true(not condition, message)


func assert_eq(actual, expected, message: String) -> void:
	assertions += 1
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func assert_almost_eq(actual: float, expected: float, message: String, tolerance: float = 0.001) -> void:
	assertions += 1
	if absf(actual - expected) > tolerance:
		failures.append("%s: expected ~%f, got %f" % [message, expected, actual])
