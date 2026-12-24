extends SceneTree
## Rough performance profile of each level (needs a renderer):
##   xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 -s res://tools/profile.gd -- [--level=jungle_1_1] [--frames=600]
## Prints per level: avg frame / process / physics time, draw calls, canvas items, node counts
## and the scripts that run _process / _physics_process the most.

const Actions := preload("res://scripts/autoload/input_setup.gd")

var _levels: PackedStringArray = ["jungle_1_1", "volcan_2_1", "banquise_3_1", "plage_4_1", "nuages_5_1", "bonbons_6_1", "jardin_7_1", "lune_8_1", "musique_9_1", "poney_10_1", "cirque_11_1", "horloge_12_1", "menage_13_1"]
var _frames := 600


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			_levels = arg.trim_prefix("--level=").split(",")
		elif arg.begins_with("--frames="):
			_frames = int(arg.get_slice("=", 1))
	_run.call_deferred()


func _run() -> void:
	for lvl in _levels:
		change_scene_to_file("res://scenes/levels/%s.tscn" % lvl)
		for i in 30:
			await process_frame
		Input.action_press(Actions.MOVE_RIGHT)
		var t_frame := 0.0
		var t_proc := 0.0
		var t_phys := 0.0
		var draws := 0.0
		var objs := 0.0
		var last := Time.get_ticks_usec()
		for i in _frames:
			if i % 45 == 0:
				Input.action_press(Actions.JUMP)
			elif i % 45 == 15:
				Input.action_release(Actions.JUMP)
			await process_frame
			var now := Time.get_ticks_usec()
			t_frame += (now - last) / 1000.0
			last = now
			t_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			t_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		Input.action_release(Actions.MOVE_RIGHT)
		var n := float(_frames)
		print("== %s: frame %.2f ms | process %.2f ms | physics %.2f ms | draw calls %.0f | objects %.0f | nodes %d" % [lvl, t_frame / n, t_proc / n, t_phys / n, draws / n, objs / n, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
		_census(root)
	quit()


func _census(top: Node) -> void:
	var by_kind := {}
	var stack: Array[Node] = [top]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children(true))
		var s: Script = node.get_script()
		var kind: String = s.resource_path.get_file() if s else node.get_class()
		var e: Array = by_kind.get(kind, [0, 0, 0])
		e[0] += 1
		if node.is_processing():
			e[1] += 1
		if node.is_physics_processing():
			e[2] += 1
		by_kind[kind] = e
	var keys := by_kind.keys()
	keys.sort_custom(func(a, b): return by_kind[a][0] > by_kind[b][0])
	var line := "   "
	for k in keys.slice(0, 18):
		var e: Array = by_kind[k]
		line += "%s x%d (p%d/f%d)  " % [k, e[0], e[1], e[2]]
	print(line)
