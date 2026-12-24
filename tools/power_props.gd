extends RefCounted
## Shared by every tools/build_*_1.gd, called just before packing the level:
## adds the powers the heroine needs, so jumping on enemies is not enough.
##  - every second raptor (the 2nd, 4th...) gets a spiked helmet: only the
##    scream (X / J) pops it (marker meta `spiked`, see level.gd);
##  - a few boulder walls (RageGate*) that only the rage (B / K) breaks, each
##    preceded by a fury crystal (FuryGem*) that fills the gauge.
## Gates go on flat, thick ground away from hazards, the start and the boss.

const TILE := 64
## Gate positions as fractions of the walkable length.
const GATE_FRACTIONS: Array[float] = [0.3, 0.62]
## Columns of flat ground needed: gem at 0, gate at GEM_TO_GATE.
const GEM_TO_GATE := 5
const WINDOW := 8
const HAZARD_CLEARANCE := 120.0
## Level nodes whose children (hazards, vines, rafts, levers, checkpoints...)
## keep the gates away.
const AVOID_NODES: Array[String] = ["Hazards", "Vines", "Rafts", "Belts", "Levers", "Seeds", "Bubbles",
	"Course", "Music", "MovingClouds", "Updrafts", "Gusts", "Medley", "Buoys", "TideShells",
	"Wreck", "Cabin", "Cannons", "Blocks"]
## Swinging / moving things keep this far clear AFTER a gate: breaking it
## costs a moment, which must not throw off a vine or a raft crossing.
## Node name -> clearance (px) after the gate.
const TIMED_NODES: Dictionary = {"Vines": 450.0, "Rafts": 1700.0, "MovingClouds": 450.0}
static var margin_before := 1
static var margin_after := 3
const START_MARGIN := 14
const END_MARGIN_PX := 900.0


static func apply(root: Node) -> void:
	margin_before = 1
	margin_after = 3
	_spike_raptors(root)
	_add_gates(root)


static func _spike_raptors(root: Node) -> void:
	var markers := root.get_node_or_null("EnemyMarkers")
	if markers == null:
		return
	var raptors: Array[Marker2D] = []
	for child in markers.get_children():
		if child is Marker2D and String(child.name).begins_with("Raptor"):
			raptors.append(child)
	raptors.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return a.position.x < b.position.x)
	for i in raptors.size():
		if i % 2 == 1:
			raptors[i].set_meta(&"spiked", true)


## Pure: first row of `column` that has a tile (-1 when the column is empty),
## given `top` = {column: [rows...]}.
static func surface_row(rows: Array) -> int:
	return -1 if rows.is_empty() else int(rows.min())


static func _add_gates(root: Node) -> void:
	var ground := root.get_node_or_null("Ground") as TileMapLayer
	if ground == null:
		return
	var rows_by_col := {}
	for cell in ground.get_used_cells():
		if not rows_by_col.has(cell.x):
			rows_by_col[cell.x] = []
		rows_by_col[cell.x].append(cell.y)
	var cols: Array = rows_by_col.keys()
	if cols.is_empty():
		return
	var first_col: int = cols.min() + START_MARGIN
	var last_px := float(cols.max() * TILE)
	var arena := root.get_node_or_null("BossArena") as Node2D
	if arena != null:
		last_px = minf(last_px, arena.position.x)
	var last_col := int((last_px - END_MARGIN_PX) / TILE)
	var avoid: Array[float] = []
	var timed: Array[float] = []
	var timed_reach: Array[float] = []
	for group in AVOID_NODES:
		var node := root.get_node_or_null(group)
		if node == null:
			continue
		for h in node.get_children():
			if h is Node2D and (h as Node2D).position.x > 0.0:
				avoid.append((h as Node2D).position.x)
				# A cannon flies her over what is between: keep gates (and their
				# crystal) away from where it lands too.
				for key in [&"target", &"alt_target"]:
					var landing: Variant = h.get(key)
					if landing is Vector2 and landing != Vector2.ZERO:
						avoid.append((h as Node2D).position.x + (landing as Vector2).x)
	for group in TIMED_NODES:
		var node := root.get_node_or_null(group)
		if node == null:
			continue
		for h in node.get_children():
			if h is Node2D and (h as Node2D).position.x > 0.0:
				timed.append((h as Node2D).position.x)
				timed_reach.append(TIMED_NODES[group])
	var markers := Node2D.new()
	markers.name = "PowerMarkers"
	root.add_child(markers)
	markers.owner = root
	var taken: Array[int] = []
	if OS.get_environment("POWER_DEBUG") != "":
		var flat := 0
		var none: Array[float] = []
		for c in cols:
			if _window_ok(rows_by_col, none, none, none, c, taken):
				flat += 1
		print("power debug: cols=%d flat=%d avoid=%d range=%d..%d" % [cols.size(), flat, avoid.size(), first_col, last_col])
	var fractions := GATE_FRACTIONS.duplicate()
	var passes := 2
	var fallback := false
	while passes > 0:
		passes -= 1
		if fallback:
			# No spot clear of rafts / vines: one gate anyway, nearer the middle.
			timed = []
			timed_reach = []
			fractions = [0.3, 0.6]
			margin_before = 0
			margin_after = 0
		for fraction in fractions:
			var wanted := int(lerpf(first_col, last_col, fraction))
			var col := _find_window(rows_by_col, avoid, timed, timed_reach, wanted, first_col, last_col, taken)
			if col < 0:
				continue
			taken.append(col)
			var row: int = surface_row(rows_by_col[col])
			_marker(root, markers, "FuryGem%d" % taken.size(), Vector2((col + 0.5) * TILE, row * TILE - 70.0))
			_marker(root, markers, "RageGate%d" % taken.size(), Vector2((col + GEM_TO_GATE + 0.5) * TILE, row * TILE))
		if not taken.is_empty():
			break
		fallback = true


static func _find_window(rows_by_col: Dictionary, avoid: Array[float], timed: Array[float], timed_reach: Array[float], wanted: int,
		lo: int, hi: int, taken: Array[int]) -> int:
	for offset in range(0, hi - lo):
		for sign in [1, -1]:
			var col: int = wanted + offset * sign
			if col < lo or col + WINDOW > hi:
				continue
			if _window_ok(rows_by_col, avoid, timed, timed_reach, col, taken):
				return col
	return -1


static func _window_ok(rows_by_col: Dictionary, avoid: Array[float], timed: Array[float], timed_reach: Array[float], col: int, taken: Array[int]) -> bool:
	for t in taken:
		if absi(t - col) < WINDOW + 8:
			return false
	if not rows_by_col.has(col):
		return false
	var row := surface_row(rows_by_col[col])
	# Margin of flat ground on both sides: no pit right after the wall.
	for c in range(col - margin_before, col + WINDOW + margin_after):
		if not rows_by_col.has(c) or surface_row(rows_by_col[c]) != row:
			return false
		# Thick ground: a floating platform or a ledge is not a gate spot.
		for r in range(row + 1, row + 4):
			if not rows_by_col[c].has(r):
				return false
	var x0 := col * TILE - HAZARD_CLEARANCE
	var x1 := (col + WINDOW) * TILE + HAZARD_CLEARANCE
	for x in avoid:
		if x >= x0 and x <= x1:
			return false
	var after := (col + WINDOW) * TILE
	for i in timed.size():
		if timed[i] >= x0 and timed[i] <= after + timed_reach[i]:
			return false
	return true


static func _marker(root: Node, parent: Node, marker_name: String, pos: Vector2) -> void:
	var m := Marker2D.new()
	m.name = marker_name
	m.position = pos
	parent.add_child(m)
	m.owner = root
