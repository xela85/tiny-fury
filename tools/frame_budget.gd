extends SceneTree
## Frame-time regression gate for the "light" effects, on all 12 worlds (needs a renderer):
##   xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 -s res://tools/frame_budget.gd -- [--level=jungle_1_1] [--max-ratio=X]
## Per world: average frame time with everything on, then with the watercolor filter (bloom,
## shafts, vignette) and the ambient lights off. The ratio (full / bare) cancels the speed of
## the machine, so the budget works on a slow CI runner. Exit 1 if a world is over budget.
## Prints "FRAME <world> full=.. bare=.. ratio=.." lines and a table to build/quality/frames.md.

const Actions := preload("res://scripts/autoload/input_setup.gd")

var _levels: PackedStringArray = ["jungle_1_1", "volcan_2_1", "banquise_3_1", "plage_4_1", "nuages_5_1", "bonbons_6_1", "jardin_7_1", "lune_8_1", "musique_9_1", "poney_10_1", "cirque_11_1", "horloge_12_1"]
var _frames := 90
## Budget per world on the full/bare ratio (measured at 960x540 after the bloom fix, +30 % headroom for
## CI noise). A mipmapped screen read in the filter adds ~+0.5 to every ratio and fails this.
const BUDGET := {
	"jungle_1_1": 2.6, "volcan_2_1": 2.1, "banquise_3_1": 2.4, "plage_4_1": 1.9, "nuages_5_1": 1.9,
	"bonbons_6_1": 2.4, "jardin_7_1": 2.3, "lune_8_1": 2.1, "musique_9_1": 2.1, "poney_10_1": 2.5,
	"cirque_11_1": 2.3, "horloge_12_1": 3.0,
}
var _max_ratio := 0.0 # > 0 overrides every budget


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			_levels = arg.trim_prefix("--level=").split(",")
		elif arg.begins_with("--frames="):
			_frames = int(arg.get_slice("=", 1))
		elif arg.begins_with("--max-ratio="):
			_max_ratio = float(arg.get_slice("=", 1))
	_run.call_deferred()


func _measure() -> float:
	for i in 15:
		await process_frame
	var last := Time.get_ticks_usec()
	var times: Array[float] = []
	for i in _frames:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	# Trimmed mean: ignore the slowest 10 % (GC, disk, noisy neighbours).
	var n := int(times.size() * 0.9)
	var sum := 0.0
	for i in n:
		sum += times[i]
	return sum / n


func _run() -> void:
	var rows := ["| monde | image complète (ms) | sans filtre ni lumières (ms) | rapport |", "|---|---|---|---|"]
	var bad: Array[String] = []
	var filter := root.get_node_or_null(^"Watercolor")
	for lvl in _levels:
		change_scene_to_file("res://scenes/levels/%s.tscn" % lvl)
		for i in 20:
			await process_frame
		Input.action_press(Actions.MOVE_RIGHT)
		var full: float = await _measure()
		var lights := current_scene.get_node_or_null(^"AmbientLights")
		if filter != null:
			filter.call(&"set_enabled", false)
		if lights != null:
			lights.visible = false
			lights.process_mode = Node.PROCESS_MODE_DISABLED
		var bare: float = await _measure()
		if filter != null:
			filter.call(&"set_enabled", true)
		Input.action_release(Actions.MOVE_RIGHT)
		var ratio := full / maxf(bare, 0.001)
		print("FRAME %s full=%.1f bare=%.1f ratio=%.2f" % [lvl, full, bare, ratio])
		rows.append("| %s | %.1f | %.1f | %.2f |" % [lvl, full, bare, ratio])
		var budget: float = _max_ratio if _max_ratio > 0.0 else float(BUDGET.get(lvl, 2.6))
		if ratio > budget:
			bad.append(lvl)
	DirAccess.make_dir_recursive_absolute("res://build/quality")
	var f := FileAccess.open("res://build/quality/frames.md", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(rows) + "\n")
	if bad.is_empty():
		print("FRAME BUDGET OK")
		quit(0)
	else:
		print("FRAME BUDGET FAILED: %s over budget" % ", ".join(bad))
		quit(1)
