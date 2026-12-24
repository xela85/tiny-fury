extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Exits with code 1 if any test fails. TEST_ONLY=<text> runs only matching suites, TEST_SKIP=<text> skips them. New suites are discovered automatically (tests/test_*.gd).

## Every `tests/test_*.gd` file (except the base class) is a suite:
## no list to maintain, so parallel PRs don't conflict here.
static func discover_suites() -> Array[String]:
	var suites: Array[String] = []
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			suites.append("res://tests/" + file)
	suites.sort()
	return suites


## Pure: is this the level test of a world that is not in `worlds` ("" or "all" = play them all)?
static func skips_world(file: String, worlds: String) -> bool:
	if worlds == "" or worlds == "all":
		return false
	for start: String in ["test_level_", "test_playthrough_"]:
		var world := file.trim_prefix(start).get_slice("_", 0)
		if file.begins_with(start) and GameProgress.LEVELS.any(func(l: Dictionary) -> bool: return l["id"] == world):
			return not worlds.split(",").has(world)
	return false


var _started := false


## Tests start on the first frame, once the root viewport is ready, so that
## nodes added to the tree get their _ready() callbacks. Test methods may be
## coroutines (use `await tree.physics_frame` etc.): the runner awaits each one,
## so multi-frame tests such as scripted playthroughs work.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	# Autoloads are not guaranteed with -s: make sure input actions exist.
	preload("res://scripts/autoload/input_setup.gd").register_actions()
	# Tests must never read or write the real save file.
	GameProgress.persist = false
	# Run with --fixed-fps 60: hitstops count frames, not wall-clock time.
	var fx := root.get_node_or_null("Fx")
	if fx != null:
		fx.set("frame_clock", true)
	var total := 0
	var failures := 0
	var times := {}
	# TEST_ONLY=volcan runs only the suites whose file name contains it.
	var only := OS.get_environment("TEST_ONLY")
	# TEST_SKIP=playthrough skips the suites whose file name contains it (CI runs them in parallel).
	var skip := OS.get_environment("TEST_SKIP")
	# TEST_WORLDS=jungle,plage skips the level tests of the other worlds (CI: tools/changed_worlds.sh).
	var worlds := OS.get_environment("TEST_WORLDS")
	# TEST_PART=2/3 runs every third suite, from the second (tools/test_parallel.sh).
	var part := OS.get_environment("TEST_PART").split("/", false)
	var number := -1
	for path in discover_suites():
		number += 1
		if part.size() == 2 and number % int(part[1]) != int(part[0]) - 1:
			continue
		if skips_world(path.get_file(), worlds):
			continue
		if only != "" and not path.get_file().contains(only):
			continue
		if skip != "" and path.get_file().contains(skip):
			continue
		var script: GDScript = load(path)
		if script == null:
			print("FAIL %s (could not load suite)" % path)
			failures += 1
			continue
		var began := Time.get_ticks_msec()
		var suite: RefCounted = script.new()
		if suite.has_method("setup"):
			suite.call("setup", self)
		for method in suite.get_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			total += 1
			suite.call("reset")
			await suite.call(test_name)
			if suite.get("failed"):
				failures += 1
				print("FAIL %s::%s — %s" % [path.get_file(), test_name, suite.get("message")])
			else:
				print("ok   %s::%s" % [path.get_file(), test_name])
		times[path] = Time.get_ticks_msec() - began
	for p: String in times:
		print("TIME %5d ms  %s" % [times[p], p.get_file()])
	print("\n%d tests, %d failed" % [total, failures])
	# Let the AudioServer release playbacks (looping music) before quitting,
	# or they are reported as leaked at exit.
	var sfx := root.get_node_or_null("Sfx")
	if sfx != null:
		sfx.call("stop_all")
	for i in 5:
		await process_frame
	quit(1 if failures > 0 or total == 0 else 0)
