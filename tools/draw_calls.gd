extends SceneTree
## Draw-call breakdown of a level: hides each top-level node (and children of big ones) in turn
## and prints how many draw calls it costs.
##   xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 -s res://tools/draw_calls.gd -- --level=jungle_1_1

var _level := "jungle_1_1"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			_level = arg.trim_prefix("--level=")
	_run.call_deferred()


func _calls() -> int:
	await process_frame
	await process_frame
	await process_frame
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	change_scene_to_file("res://scenes/levels/%s.tscn" % _level)
	for i in 60:
		await process_frame
	var base := await _calls()
	print("== %s: %d draw calls" % [_level, base])
	var nodes: Array[Node] = []
	for c in root.get_children():
		nodes.append(c)
		for cc in c.get_children():
			nodes.append(cc)
			for ccc in cc.get_children():
				nodes.append(ccc)
	for n in nodes:
		if not ("visible" in n) or not n.visible:
			continue
		n.visible = false
		var c := await _calls()
		n.visible = true
		if base - c >= 20:
			print("   %4d  %s (%s, %d children)" % [base - c, str(n.get_path()), n.get_class(), n.get_child_count()])
	quit()
