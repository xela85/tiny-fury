extends RefCounted
## Minimal test base class (no external addon needed).
## Write suites as `extends "res://tests/test_case.gd"` with methods named `test_*`.

var failed := false
var message := ""


func reset() -> void:
	failed = false
	message = ""


func fail(msg: String) -> void:
	if not failed:
		failed = true
		message = msg


func assert_true(cond: bool, msg := "expected true") -> void:
	if not cond:
		fail(msg)


func assert_false(cond: bool, msg := "expected false") -> void:
	if cond:
		fail(msg)


func assert_eq(actual: Variant, expected: Variant, msg := "") -> void:
	if actual != expected:
		fail("%s expected %s, got %s" % [msg, str(expected), str(actual)])


func assert_almost_eq(actual: float, expected: float, tolerance := 0.001, msg := "") -> void:
	if absf(actual - expected) > tolerance:
		fail("%s expected ~%s, got %s" % [msg, str(expected), str(actual)])
