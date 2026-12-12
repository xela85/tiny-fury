extends SceneTree
## Deterministic level geometry stats for the quality loop (no playing):
##   godot --headless --path . -s res://tools/level_stats.gd
## One "STAT {json}" line per world: widest gap and step-up (tiles), number of
## gaps >= 3 tiles, enemies / hazards / stars / checkpoints, longest stretch
## between two checkpoints (px). A 6-year-old jumps ~4 tiles flat, 1 tile up.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for entry in load("res://scripts/progress.gd").LEVELS:
		var level: Node = load(entry["scene"]).instantiate()
		root.add_child(level)
		await process_frame
		var g: TileMapLayer = level.get_node("Ground")
		var r := g.get_used_rect()
		var tops: Array[int] = []
		for col in range(r.position.x, r.end.x):
			var top := -1
			for row in range(r.position.y, r.end.y):
				if g.get_cell_source_id(Vector2i(col, row)) != -1:
					top = row
					break
			tops.append(top)
		var widest := 0
		var big_gaps := 0
		var run := 0
		var max_up := 0
		var last_top := -1
		for t in tops:
			if t == -1:
				run += 1
				continue
			if run > 0:
				widest = maxi(widest, run)
				if run >= 3:
					big_gaps += 1
				run = 0
			if last_top != -1:
				max_up = maxi(max_up, last_top - t)
			last_top = t
		var cps: Array[float] = [0.0]
		for c in level.get_node("Checkpoints").get_children():
			cps.append((c as Node2D).global_position.x)
		cps.sort()
		var longest := 0.0
		for i in range(1, cps.size()):
			longest = maxf(longest, cps[i] - cps[i - 1])
		var count := func(path: String) -> int:
			var n := level.get_node_or_null(path)
			return n.get_child_count() if n != null else 0
		print("STAT ", JSON.stringify({
			"level": entry["id"], "tiles_wide": r.size.x,
			"widest_gap": widest, "gaps_ge3": big_gaps, "max_step_up": max_up,
			"enemies": count.call("EnemyMarkers"), "hazards": count.call("Hazards"),
			"stars": count.call("Pickups"), "checkpoints": cps.size() - 1,
			"longest_cp_stretch_px": int(longest),
		}))
		level.queue_free()
		await process_frame
	quit(0)
