extends Node2D
## Magic seed, signature mechanic of the Giant Garden (docs/LEVEL_DESIGN.md,
## world 7). A big glowing bean half buried in a mound. When the heroine
## walks onto it (or screams at it, X), it sprouts:
## - STALK: a beanstalk grows straight up `height` px. Its top leaf starts at
##   ground level under the seed and carries her up like a lift; leaves along
##   the stalk stay as a ladder, so if she falls she can climb back.
## - BRIDGE: a vine rolls out to the right, flush with the ground, across a
##   pit of `length` px that starts `bridge_from` px right of the seed.
## Once grown it stays forever (never a trap). A faint ghost of the plant
## (dotted arrow up or right) shows what the seed will do, without words.
## Origin at the seed's foot on the ground surface. Drawn in code.

signal sprouted

const Cull := preload("res://scripts/fx/cull.gd")
const Scream := preload("res://scripts/player/scream.gd")
const GROW_SOUND := preload("res://assets/audio/sfx/grow.wav")

enum Mode { STALK, BRIDGE }

const TILE := 64.0
## Seconds for a stalk to reach its full height (eased).
const STALK_TIME := 1.6
## A bridge rolls out this fast (px/s): ready before she reaches the pit.
const BRIDGE_SPEED := 1300.0
## She touches the seed when her feet are this close (px, horizontally).
const TOUCH_REACH := 72.0
const SCREAM_REACH := 300.0
## Ladder leaves along a stalk: every LEAF_STEP px, on the left side.
const LEAF_STEP := 150.0
const LEAF_WIDTH := 104.0
const LEAF_OFFSET := -88.0
const THICKNESS := 22.0

const EDGE := Color("#1f3a1a")
const STEM := Color("#5cbf3a")
const STEM_LIGHT := Color("#9be36a")
const LEAF := Color("#4caf3a")
const BEAN := Color("#8a5a2b")
const BEAN_LIGHT := Color("#c98b4a")
const GLOW := Color(1.0, 0.95, 0.5)
const FLOWER := Color("#ff7aa8")

@export var mode := Mode.STALK
## STALK: how high the top leaf goes (px). Use whole tiles to be flush.
@export var height := 320.0
## Width of the top leaf of a stalk, in tiles.
@export var pad_tiles := 2
## BRIDGE: pit start, px right of the seed, and the bridge length (px).
@export var bridge_from := 128.0
@export var length := 512.0

var grown := false
## 0 (a seed) .. 1 (fully grown).
var growth := 0.0
var _time := 0.0
var _player: Node2D
var _pad: AnimatableBody2D
var _pad_shape: RectangleShape2D
var _leaves: Array[CollisionShape2D] = []
var _sound: AudioStreamPlayer


## Pure: eased growth curve (soft start, soft stop).
static func eased(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Pure: is she touching a seed at `seed_pos` with her feet at `feet`?
static func is_touch(feet: Vector2, seed_pos: Vector2) -> bool:
	return absf(feet.x - seed_pos.x) <= TOUCH_REACH and absf(feet.y - seed_pos.y) <= 40.0


## Pure: growth after `delta` s (a stalk takes STALK_TIME, a bridge rolls
## out at BRIDGE_SPEED over `bridge_length` px).
static func step_growth(k: float, delta: float, stalk: bool, bridge_length: float) -> float:
	var rate := 1.0 / STALK_TIME if stalk else BRIDGE_SPEED / maxf(bridge_length, 1.0)
	return minf(1.0, k + rate * delta)


## Pure: heights (px above the ground) of the ladder leaves of a stalk.
static func leaf_heights(stalk_height: float) -> Array[float]:
	var out: Array[float] = []
	var h := LEAF_STEP
	while h < stalk_height - 70.0:
		out.append(h)
		h += LEAF_STEP
	return out


func _ready() -> void:
	add_to_group(&"magic_seeds")
	_pad = AnimatableBody2D.new()
	_pad.name = "Pad"
	_pad.sync_to_physics = true
	_pad_shape = RectangleShape2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = _pad_shape
	_pad.add_child(shape)
	add_child(_pad)
	if mode == Mode.STALK:
		_pad_shape.size = Vector2(pad_tiles * TILE, 24.0)
		shape.position = Vector2(0, 12.0)
		shape.one_way_collision = true
		shape.disabled = true
		for h in leaf_heights(height):
			var leaf := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(LEAF_WIDTH, 16.0)
			leaf.shape = rect
			leaf.position = Vector2(LEAF_OFFSET, -h + 8.0)
			leaf.one_way_collision = true
			leaf.disabled = true
			var body := StaticBody2D.new()
			body.name = "Leaf"
			body.add_child(leaf)
			add_child(body)
			_leaves.append(leaf)
	else:
		_pad_shape.size = Vector2(1.0, 24.0)
		shape.position = Vector2(bridge_from, 12.0)
		shape.disabled = true
	_sound = AudioStreamPlayer.new()
	_sound.stream = GROW_SOUND
	_sound.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(_sound)
	_find_player.call_deferred()


func _find_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player != null and _player.has_signal(&"screamed"):
		_player.connect(&"screamed", _on_screamed)


func _on_screamed() -> void:
	if grown or not is_instance_valid(_player):
		return
	if Scream.in_wave(_player.global_position, int(_player.get(&"facing")), global_position + Vector2(0, -50), SCREAM_REACH):
		sprout()


## The seed bursts: the plant starts growing.
func sprout() -> void:
	if grown:
		return
	grown = true
	(_pad.get_child(0) as CollisionShape2D).disabled = false
	_sound.play()
	Fx.sparkle(global_position + Vector2(0, -20), GLOW, 24)
	Fx.shake(3.0, 0.2)
	sprouted.emit()


func _physics_process(delta: float) -> void:
	_time += delta
	if not grown and is_instance_valid(_player):
		var body := _player as CharacterBody2D
		var feet := _player.global_position + Vector2(0, 60)
		if is_touch(feet, global_position) and (body == null or body.is_on_floor()):
			sprout()
	if grown and growth < 1.0:
		growth = step_growth(growth, delta, mode == Mode.STALK, length)
		var shape := _pad.get_child(0) as CollisionShape2D
		if mode == Mode.STALK:
			_pad.position.y = -height * eased(growth)
			for i in _leaves.size():
				_leaves[i].disabled = -_pad.position.y < leaf_heights(height)[i] + 30.0
		else:
			var w := maxf(1.0, length * growth)
			_pad_shape.size = Vector2(w, 24.0)
			shape.position = Vector2(bridge_from + w / 2.0, 12.0)
	if Cull.on_screen(self, 700.0):
		queue_redraw()


func _draw() -> void:
	if mode == Mode.STALK:
		_draw_stalk()
	else:
		_draw_bridge()
	_draw_mound()


func _draw_mound() -> void:
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 44.0, EDGE)
	draw_circle(Vector2.ZERO, 40.0, Color("#7a4a24"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if grown:
		return
	# Glow, bean, a little curly sprout that wiggles: "touch me".
	var pulse := 0.5 + 0.5 * sin(_time * 4.0)
	draw_circle(Vector2(0, -16), 40.0 + 6.0 * pulse, Color(GLOW, 0.22 + 0.15 * pulse))
	draw_set_transform(Vector2(0, -14), sin(_time * 3.0) * 0.12, Vector2(1.0, 0.75))
	draw_circle(Vector2.ZERO, 27.0, EDGE)
	draw_circle(Vector2.ZERO, 23.0, BEAN)
	draw_circle(Vector2(-7, -7), 9.0, BEAN_LIGHT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sway := sin(_time * 5.0) * 6.0
	draw_polyline(PackedVector2Array([Vector2(0, -30), Vector2(sway * 0.5, -46), Vector2(sway, -58),
			Vector2(sway + 10, -62)]), STEM, 6.0, true)
	_leaf(Vector2(sway, -56), Vector2(18, 8), -0.4)
	# Ghost of the plant to come.
	var ghost := Color(1, 1, 1, 0.35 + 0.25 * pulse)
	if mode == Mode.STALK:
		var y := -90.0
		while y > -height + 20.0:
			draw_circle(Vector2(0, y), 6.0, ghost)
			y -= 40.0
		_arrow(Vector2(0, -height + 10.0), Vector2.UP, ghost)
	else:
		var x := 50.0
		while x < bridge_from + length - 40.0:
			draw_circle(Vector2(x, -10), 6.0, ghost)
			x += 40.0
		_arrow(Vector2(bridge_from + length - 30.0, -10), Vector2.RIGHT, ghost)


func _draw_stalk() -> void:
	if not grown:
		return
	var top := _pad.position.y
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var y := lerpf(0.0, top, float(i) / n)
		pts.append(Vector2(sin(y * 0.03 + _time * 1.5) * 8.0, y))
	draw_polyline(pts, EDGE, THICKNESS + 8.0, true)
	draw_polyline(pts, STEM, THICKNESS, true)
	draw_polyline(pts, STEM_LIGHT, 5.0, true)
	for i in _leaves.size():
		if not _leaves[i].disabled:
			var h := leaf_heights(height)[i]
			draw_line(Vector2(0, -h), Vector2(LEAF_OFFSET * 0.4, -h + 4), EDGE, 6.0)
			_leaf(Vector2(LEAF_OFFSET, -h + 6.0), Vector2(LEAF_WIDTH / 2.0 + 6.0, 14.0), 0.0)
	# The top leaf she rides, with a flower.
	var w := pad_tiles * TILE / 2.0
	_leaf(Vector2(0, top + 8.0), Vector2(w + 8.0, 18.0), 0.0)
	_flower(Vector2(w * 0.6, top - 6.0), 14.0)


func _draw_bridge() -> void:
	if not grown:
		return
	var w := length * growth
	var pts := PackedVector2Array()
	var n := maxi(2, int(w / 24.0))
	for i in n + 1:
		var x := lerpf(0.0, bridge_from + w, float(i) / n)
		pts.append(Vector2(x, 10.0 + sin(x * 0.05) * 3.0))
	draw_polyline(pts, EDGE, 30.0, true)
	draw_polyline(pts, STEM, 22.0, true)
	draw_polyline(pts, STEM_LIGHT, 5.0, true)
	var x := bridge_from + 40.0
	var k := 0
	while x < bridge_from + w - 20.0:
		_leaf(Vector2(x, 24.0), Vector2(22, 9), 0.5 if k % 2 == 0 else -0.5)
		if k % 3 == 1:
			_flower(Vector2(x + 16.0, 0.0), 9.0)
		x += 56.0
		k += 1
	if growth < 1.0:
		draw_circle(Vector2(bridge_from + w, 10), 16.0, STEM_LIGHT)


func _leaf(c: Vector2, r: Vector2, angle: float) -> void:
	draw_set_transform(c, angle, Vector2(1.0, r.y / r.x))
	draw_circle(Vector2.ZERO, r.x + 3.0, EDGE)
	draw_circle(Vector2.ZERO, r.x, LEAF)
	draw_line(Vector2(-r.x * 0.8, 0), Vector2(r.x * 0.8, 0), STEM_LIGHT, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _flower(c: Vector2, r: float) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + _time * 0.5
		draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.9, r * 0.6, FLOWER)
	draw_circle(c, r * 0.5, Color("#ffd93b"))


func _arrow(tip: Vector2, dir: Vector2, color: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 30.0 + side * 22.0, tip - dir * 30.0 - side * 22.0]), color)
