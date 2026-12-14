extends SceneTree
## Quality-loop bot: plays every level (or one) like a simple child and prints
## difficulty metrics as one JSON line per level (see docs/QUALITY_LOOP.md).
##   godot --headless --path . -s res://tools/bot_run.gd -- [--level=volcan] [--max=90]
## The bot holds right, jumps at walls, pits, hazards and nearby enemies, and
## stops when the boss fight starts (or the finish flag is reached).
## Metrics: seconds, falls, hits, jumps, stars, pops, stuck spots, outcome.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const TICKS := 120
const PIT_LOOKAHEAD := 40.0
const JUMP_HOLD := 30
const STOMP_HOLD := 100
const STUCK_TICKS := 360 ## 3 s without progress = stuck

var _only := ""
var _max_seconds := 90.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			_only = arg.get_slice("=", 1)
		elif arg.begins_with("--max="):
			_max_seconds = float(arg.get_slice("=", 1))
	_run.call_deferred()


func _run() -> void:
	Actions.register_actions()
	var progress = root.get_node_or_null("GameProgress")
	if progress != null:
		progress.persist = false
	var scenes: Array[Array] = []
	for entry in load("res://scripts/progress.gd").LEVELS:
		if _only == "" or entry["id"] == _only:
			scenes.append([entry["id"], entry["scene"]])
	for s in scenes:
		var result := await _play(s[1])
		result["level"] = s[0]
		print("BOT ", JSON.stringify(result))
	quit(0)


func _play(path: String) -> Dictionary:
	var level: Node = load(path).instantiate()
	level.restart_delay = 1000.0
	root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var ground: TileMapLayer = level.get_node("Ground")
	var ev := {"falls": 0, "hits": 0, "pops": 0, "end": "timeout", "fall_at": [], "hit_at": []}
	player.fell.connect(func() -> void:
		ev["falls"] += 1
		ev["fall_at"].append(int(player.global_position.x)))
	player.hurt.connect(func() -> void:
		ev["hits"] += 1
		ev["hit_at"].append(int(player.global_position.x)))
	player.enemy_popped.connect(func(_a: Vector2) -> void: ev["pops"] += 1)
	var arena := level.get_node_or_null("BossArena")
	if arena != null:
		arena.fight_started.connect(func() -> void: ev["end"] = "boss")
	level.finished.connect(func() -> void: ev["end"] = "finish")
	var hold := 0
	var last_x := player.global_position.x
	var still := 0
	var stuck: Array[int] = []
	var jumps := 0
	var frames := 0
	var max_x := player.global_position.x
	for frame in int(_max_seconds * TICKS):
		await physics_frame
		frames = frame
		if ev["end"] != "timeout":
			break
		var x := player.global_position.x
		max_x = maxf(max_x, x)
		if absf(x - last_x) < 2.0 and not player.is_respawning():
			still += 1
			if still == STUCK_TICKS:
				stuck.append(int(x))
		else:
			still = 0
			last_x = x
		Input.action_release(Actions.POWER)
		var reason := &"" if hold > 0 else _reason(level, player, ground)
		Input.action_press(Actions.MOVE_RIGHT)
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release(Actions.JUMP)
		elif reason != &"":
			if reason == &"wall":
				# A wall may be cracked ice: scream at it too (X).
				Input.action_press(Actions.POWER)
			Input.action_press(Actions.JUMP)
			hold = STOMP_HOLD if reason == &"enemy" else JUMP_HOLD
			jumps += 1
		elif still > 60 and player.is_on_floor():
			# Bored of waiting: a child mashes jump.
			Input.action_press(Actions.JUMP)
			hold = JUMP_HOLD
			jumps += 1
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.JUMP)
	var res := {
		"end": ev["end"], "seconds": snappedf(float(frames) / TICKS, 0.1),
		"falls": ev["falls"], "hits": ev["hits"], "jumps": jumps,
		"stars": player.stars, "pops": ev["pops"], "stuck_at": stuck,
		"fall_at": ev["fall_at"], "hit_at": ev["hit_at"],
		"length_px": int(ground.get_used_rect().size.x * 64),
		"end_x": int(player.global_position.x), "max_x": int(max_x),
	}
	level.queue_free()
	await physics_frame
	return res


## A raft, cloud or buoy right where she would step counts as ground for a
## child. `carrier_only`: only rides that carry her somewhere (raft, moving
## cloud: they have a `travel`), where a child just waits; not buoys, which
## she hops across.
func _ride_at(player: CharacterBody2D, point: Vector2, carrier_only := false) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	for hit in player.get_world_2d().direct_space_state.intersect_point(query, 4):
		if hit["collider"] is AnimatableBody2D:
			if not carrier_only or hit["collider"].get(&"travel") != null:
				return true
	return false


func _reason(level: Node, player: CharacterBody2D, ground: TileMapLayer) -> StringName:
	if not player.is_on_floor():
		return &""
	if _ride_at(player, player.global_position + Vector2(0, player.SIZE.y / 2.0 + 6.0), true):
		return &"" # a child waits on a raft or cloud while it carries her
	if player.is_on_wall():
		return &"wall"
	var feet := player.global_position + Vector2(0, player.SIZE.y / 2.0)
	var lf := ground.to_local(feet)
	var row := int(floor((lf.y + 8.0) / 64.0))
	var col := int(floor((lf.x + player.SIZE.x / 2.0 + PIT_LOOKAHEAD) / 64.0))
	var has := false
	for r in range(row, row + 3):
		if ground.get_cell_source_id(Vector2i(col, r)) != -1:
			has = true
	if not has and not _ride_at(player, Vector2(player.global_position.x + player.SIZE.x / 2.0 + PIT_LOOKAHEAD, feet.y + 6.0)):
		return &"pit"
	var hazards := level.get_node_or_null("Hazards")
	if hazards != null:
		for h in hazards.get_children():
			if not h.is_in_group(&"hazards"):
				continue # friendly gadgets (geysers) live there too: walk onto them
			var dx: float = (h as Node2D).global_position.x - player.global_position.x
			if dx >= 40.0 and dx <= 220.0:
				return &"hazard"
	for e in get_nodes_in_group("enemies"):
		if not e.has_method("is_alive") or not e.call("is_alive"):
			continue
		var dx: float = (e as Node2D).global_position.x - player.global_position.x
		var dy: float = (e as Node2D).global_position.y - feet.y
		if dx >= 100.0 and dx <= 260.0 and dy > -40.0 and dy < 150.0:
			return &"enemy"
	return &""
