extends Node2D
## Clock world decor drawn in code, turning with the clock's time (so it all
## turns backwards when she rewinds). Drawn ONCE: animation is only the
## node's rotation (gears) or the hands' rotation (clock faces), no redraw.
##   kind "gear":  a brass gear of radius `size`, `spokes` spokes; `spin`
##                 turns per second (0 = turned by its owner, gear_wheel.gd).
##   kind "clock": a clock face of radius `size`; its hands go round
##                 (`spin` = turns per second of the big hand).

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")

const BRASS := Color("#d9a94a")
const BRASS_LIGHT := Color("#ffe39a")
const BRASS_DARK := Color("#8a5e22")
const INK := Color("#3a2414")
const FACE := Color("#fbf1d8")

@export var kind := "gear"
@export var size := 120.0
@export var spokes := 5
@export var spin := 0.1
## The gear wheel's planks hang at this distance (px): spokes reach out to it.
@export var spoke_length := 0.0:
	set(v):
		if not is_equal_approx(v, spoke_length):
			spoke_length = v
			queue_redraw()
@export var phase := 0.0

var _hands: Array[Node2D] = []
var _own_time := 0.0


func _ready() -> void:
	if kind == "clock":
		for i in 2:
			var h := Node2D.new()
			h.name = "Hand%d" % i
			h.set_meta(&"len", size * (0.78 if i == 0 else 0.5))
			h.set_meta(&"w", 7.0 if i == 0 else 11.0)
			h.draw.connect(_draw_hand.bind(h))
			add_child(h)
			_hands.append(h)
	_turn(0.0)


func _process(delta: float) -> void:
	_own_time += delta
	if spin != 0.0:
		_turn(_time())


func _time() -> float:
	var tr := TimeRewind.find(self)
	return tr.world_time if tr != null else _own_time


func _turn(t: float) -> void:
	var a := TAU * (phase + spin * t)
	if kind == "clock":
		if _hands.size() == 2:
			_hands[0].rotation = a
			_hands[1].rotation = a / 12.0
	elif spin != 0.0:
		rotation = a


## Pure: outline of a gear (teeth all round) of radius `r`.
static func gear_outline(r: float, teeth: int, depth := 0.15) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := teeth * 4
	for i in n:
		var a := i * TAU / n
		var rr := r if i % 4 == 1 or i % 4 == 2 else r * (1.0 - depth)
		pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


## Pure: how many teeth a gear of radius `r` gets (bigger = more).
static func teeth_for(r: float) -> int:
	return clampi(int(r / 14.0), 8, 40)


func _draw() -> void:
	if kind == "clock":
		_draw_clock()
	else:
		_draw_gear()


func _draw_gear() -> void:
	var r := size
	if spoke_length > r:
		# The gear wheel's long arms out to the planks.
		for i in spokes:
			var a := i * TAU / spokes
			var d := Vector2(cos(a), sin(a))
			var side := d.orthogonal() * 9.0
			draw_colored_polygon(PackedVector2Array([d * r * 0.6 + side, d * r * 0.6 - side,
					d * (spoke_length - 6.0) - side, d * (spoke_length - 6.0) + side]), BRASS_DARK)
			draw_circle(d * (spoke_length - 6.0), 14.0, BRASS_DARK)
			draw_circle(d * (spoke_length - 6.0), 8.0, BRASS_LIGHT)
	var outline := gear_outline(r, teeth_for(r))
	var shadow := PackedVector2Array()
	for p in outline:
		shadow.append(p + Vector2(6, 8))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.18))
	draw_colored_polygon(outline, BRASS_DARK)
	var inner := PackedVector2Array()
	for p in outline:
		inner.append(p * 0.93)
	draw_colored_polygon(inner, BRASS)
	# Spokes between round windows.
	draw_circle(Vector2.ZERO, r * 0.7, BRASS_DARK)
	draw_circle(Vector2.ZERO, r * 0.66, Color("#5a3a1a"))
	for i in spokes:
		var a := i * TAU / spokes
		var d := Vector2(cos(a), sin(a))
		var side := d.orthogonal() * maxf(6.0, r * 0.09)
		draw_colored_polygon(PackedVector2Array([side, -side, d * r * 0.68 - side, d * r * 0.68 + side]), BRASS)
	draw_circle(Vector2.ZERO, r * 0.24, BRASS_DARK)
	draw_circle(Vector2.ZERO, r * 0.2, BRASS)
	draw_circle(Vector2.ZERO, r * 0.08, INK)
	# A warm highlight on the top-left of the rim.
	draw_arc(Vector2.ZERO, r * 0.8, PI * 1.05, PI * 1.45, 12, BRASS_LIGHT, maxf(3.0, r * 0.05), true)
	draw_polyline(outline + PackedVector2Array([outline[0]]), INK, 2.0, true)


func _draw_clock() -> void:
	var r := size
	draw_circle(Vector2(6, 8), r + 14.0, Color(0, 0, 0, 0.2))
	draw_circle(Vector2.ZERO, r + 14.0, Color("#6a3e22"))
	draw_circle(Vector2.ZERO, r + 8.0, BRASS)
	draw_circle(Vector2.ZERO, r, FACE)
	for i in 12:
		var a := i * TAU / 12.0
		var d := Vector2(cos(a), sin(a))
		if i % 3 == 0:
			draw_circle(d * r * 0.82, r * 0.07, INK)
		else:
			draw_line(d * r * 0.78, d * r * 0.9, INK, maxf(2.0, r * 0.03), true)
	draw_circle(Vector2.ZERO, r * 0.08, BRASS_DARK)


func _draw_hand(h: Node2D) -> void:
	var ln: float = h.get_meta(&"len")
	var w: float = h.get_meta(&"w")
	# Points up at rotation 0 (twelve o'clock).
	h.draw_colored_polygon(PackedVector2Array([Vector2(-w / 2, 10), Vector2(w / 2, 10), Vector2(w * 0.3, -ln * 0.85),
			Vector2(0, -ln), Vector2(-w * 0.3, -ln * 0.85)]), INK)
	h.draw_circle(Vector2.ZERO, w * 0.9, BRASS_DARK)
