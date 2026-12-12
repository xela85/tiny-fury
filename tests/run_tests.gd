extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Exits with code 1 if any test fails. Add new suites to SUITES.

const SUITES: Array[String] = [
	"res://tests/test_input_setup.gd",
	"res://tests/test_player.gd",
	"res://tests/test_main_scene.gd",
	"res://tests/test_heroine_frames.gd",
]


var _started := false


## Tests run on the first frame, once the root viewport is ready, so that
## nodes added to the tree get their _ready() callbacks.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	var total := 0
	var failures := 0
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null:
			print("FAIL %s (could not load suite)" % path)
			failures += 1
			continue
		var suite: RefCounted = script.new()
		if suite.has_method("setup"):
			suite.call("setup", self)
		for method in suite.get_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			total += 1
			suite.call("reset")
			suite.call(test_name)
			if suite.get("failed"):
				failures += 1
				print("FAIL %s::%s — %s" % [path.get_file(), test_name, suite.get("message")])
			else:
				print("ok   %s::%s" % [path.get_file(), test_name])
	print("\n%d tests, %d failed" % [total, failures])
	quit(1 if failures > 0 or total == 0 else 0)
