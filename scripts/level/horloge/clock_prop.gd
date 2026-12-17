extends Node2D
## Clock world decor drawn in code, turning with the clock's time (so it all
## turns backwards when she rewinds). Drawn ONCE: animation is only the
## node's rotation (gears) or the hands' rotation (clock faces), no redraw.
##   kind "gear":  a brass gear of radius `size`, `spokes` spokes; `spin`
##                 turns per second (0 = turned by its owner, gear_wheel.gd).
##   kind "clock": a clock face of radius `size`; its hands go round
##                 (`spin` = turns per second of the big hand).

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")

const GEAR_TEX := preload("res://assets/sprites/tiles/horloge/painted/gear.png")
const SMALL_GEAR_TEX := preload("res://assets/sprites/tiles/horloge/painted/gear_small.png")
const FACE_TEX := preload("res://assets/sprites/tiles/horloge/painted/face.png")
const BRASS := Color("#d9a94a")
const BRASS_LIGHT := Color("#ffe39a")
const BRASS_DARK := Color("#8a5e22")
const INK := Color("#3a2414")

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
	# Painted brass gear (big: spoked wheel, small: pierced disc) and its shadow.
	var tex: Texture2D = GEAR_TEX if r >= 85.0 else SMALL_GEAR_TEX
	var rect := Rect2(-r, -r, r * 2.0, r * 2.0)
	draw_texture_rect(tex, Rect2(rect.position + Vector2(6, 8), rect.size), false, Color(0, 0, 0, 0.25))
	draw_texture_rect(tex, rect, false)


func _draw_clock() -> void:
	var r := size + 14.0
	var rect := Rect2(-r, -r, r * 2.0, r * 2.0)
	draw_texture_rect(FACE_TEX, Rect2(rect.position + Vector2(6, 8), rect.size), false, Color(0, 0, 0, 0.25))
	draw_texture_rect(FACE_TEX, rect, false)


func _draw_hand(h: Node2D) -> void:
	var ln: float = h.get_meta(&"len")
	var w: float = h.get_meta(&"w")
	# Points up at rotation 0 (twelve o'clock).
	h.draw_colored_polygon(PackedVector2Array([Vector2(-w / 2, 10), Vector2(w / 2, 10), Vector2(w * 0.3, -ln * 0.85),
			Vector2(0, -ln), Vector2(-w * 0.3, -ln * 0.85)]), INK)
	h.draw_circle(Vector2.ZERO, w * 0.9, BRASS_DARK)
