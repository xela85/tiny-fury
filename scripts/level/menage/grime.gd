extends Node2D
## Flat world signature mechanic (world 13): a GRIMY patch of floor. She
## cleans it just by walking on it, one cell at a time (or a whole stretch
## with her scream): it shrinks, twinkles and sings a rising note. Nothing to
## learn, nothing to miss. Each cell cleaned makes its room brighter
## (clean_house.gd). Origin: left edge, on the floor line.
## With `wall` it is a stain on the wall behind her: touched while jumping.

signal cleaned(at: Vector2)

const Scream := preload("res://scripts/player/scream.gd")
const GOO: Array[Texture2D] = [preload("res://assets/ai/menage/goo1.png"), preload("res://assets/ai/menage/goo2.png"),
		preload("res://assets/ai/menage/goo3.png")]
const STAINS: Array[Texture2D] = [preload("res://assets/ai/menage/stain1.png"), preload("res://assets/ai/menage/stain2.png")]
const GROUP := &"grime"
const TILE := 64.0
const SIZE := Vector2(92, 44)
const STAIN_SIZE := 118.0
## Her feet may be this far above the floor (px): a low hop still cleans.
const REACH_UP := 40.0
const REACH_SIDE := 34.0
const WIPE_TIME := 0.28
const SHINE_TIME := 0.7

## Length in tiles (one cell per tile).
@export var tiles := 3
@export var wall := false

## Per cell: -1 = dirty, else seconds since it was wiped.
var _wiped: Array[float] = []
var _busy := false


func _ready() -> void:
	add_to_group(GROUP)
	if wall:
		tiles = 1
	for i in tiles:
		_wiped.append(-1.0)


## Pure: does her body (feet at `feet`, relative to the patch) wipe `cell`?
static func wipes(feet: Vector2, cell: int) -> bool:
	return feet.y > -REACH_UP and feet.y < 24.0 and absf(feet.x - (cell + 0.5) * TILE) < TILE / 2.0 + REACH_SIDE


## Pure: does she touch a wall stain centred on (0, 0) with her centre at `at`?
static func touches_stain(at: Vector2) -> bool:
	return absf(at.x) < 74.0 and absf(at.y) < 104.0


func cells() -> int:
	return _wiped.size()


func dirty_cells() -> int:
	return _wiped.count(-1.0)


func cell_centre(i: int) -> Vector2:
	return global_position + (Vector2.ZERO if wall else Vector2((i + 0.5) * TILE, 0))


func _physics_process(delta: float) -> void:
	if _busy:
		_busy = false
		for i in _wiped.size():
			if _wiped[i] >= 0.0 and _wiped[i] < SHINE_TIME:
				_wiped[i] += delta
				_busy = true
		queue_redraw()
	if dirty_cells() == 0:
		return
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p == null or p.global_position.x < global_position.x - 600.0 or p.global_position.x > global_position.x + tiles * TILE + 600.0:
		return
	var rel := p.global_position - global_position
	var shout: Scream = p.get(&"scream")
	var shouting := shout != null and shout.is_active()
	for i in _wiped.size():
		if _wiped[i] >= 0.0:
			continue
		var hit := touches_stain(rel) if wall else wipes(rel + Vector2(0, 60), i)
		if not hit and shouting:
			hit = Scream.in_wave(p.global_position, p.get(&"facing"), cell_centre(i) + Vector2(0, 0 if wall else -40), shout.reach())
		if hit:
			wipe(i)


func wipe(i: int, quiet := false) -> void:
	if _wiped[i] >= 0.0:
		return
	_wiped[i] = 0.0
	_busy = true
	if not quiet:
		Fx.sparkle(cell_centre(i) + Vector2(0, -14), Color("#eafcff"), 9 if not wall else 20)
	cleaned.emit(cell_centre(i))


func wipe_all() -> void:
	for i in _wiped.size():
		wipe(i, true)


func _draw() -> void:
	var seed_at := int(absf(position.x) / TILE)
	for i in _wiped.size():
		var t := _wiped[i]
		var c := Vector2.ZERO if wall else Vector2((i + 0.5) * TILE, 0)
		if t < WIPE_TIME:
			var k := 1.0 - maxf(t, 0.0) / WIPE_TIME
			if wall:
				var s := Vector2.ONE * STAIN_SIZE * (0.5 + 0.5 * k)
				draw_texture_rect(STAINS[seed_at % 2], Rect2(c - s / 2.0, s), false, Color(1, 1, 1, k))
			else:
				var s := Vector2(SIZE.x, SIZE.y * k)
				draw_texture_rect(GOO[(seed_at + i) % 3], Rect2(c + Vector2(-s.x / 2.0, -9.0 * k), s), false, Color(1, 1, 1, k))
		if t >= 0.0 and t < SHINE_TIME:
			# A clean "ting!" star that opens and closes.
			var r := (34.0 if wall else 22.0) * sin(PI * t / SHINE_TIME)
			var at := c + Vector2(0, -16.0 if not wall else 0.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0) * 0.18 + Vector2(0, -r) * 0.18, at + Vector2(r, 0),
					at + Vector2(r, r) * 0.18, at + Vector2(0, r), at + Vector2(-r, r) * 0.18, at + Vector2(-r, 0), at + Vector2(-r, -r) * 0.18]), Color.WHITE)
