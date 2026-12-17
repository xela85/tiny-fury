extends Node2D
## An egg thrown by Coucou (coucou_boss.gd). Its whole life is a function of
## the clock's time since it was thrown (`born`): it flies in an arc to `to`,
## then rolls away slowly and cracks into a little chick that hops off.
## Rewinding replays it backwards; rewound to before `born`, it is back in
## the beak: Coucou swallows it (the hit) and the egg is gone.
## It only bumps her while it falls (never while rolling), never while rewinding.

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")

const FLIGHT := 1.1
const ARC := 260.0
const ROLL_SPEED := 110.0
## Age at which it cracks open (the chick hops off and fades).
const CRACK_AT := 3.6
const GONE_AT := 4.6
const RADIUS := 26.0
const SHELL := Color("#fff6e0")
const SPOT := Color("#9ad0e0")
const INK := Color("#2b1d3a")

var boss: Node
var from := Vector2.ZERO
var to := Vector2.ZERO
var born := 0.0
var floor_left := -INF
var _own_time := 0.0
var _cracked_early := false


## Pure: the egg's centre `age` s after it was thrown from `a` towards `b`
## (b = point on the floor where it lands).
static func path(age: float, a: Vector2, b: Vector2, left_limit: float) -> Vector2:
	var land := b + Vector2(0, -RADIUS)
	if age <= FLIGHT:
		var u := clampf(age / FLIGHT, 0.0, 1.0)
		var p := a.lerp(land, u)
		p.y -= ARC * 4.0 * u * (1.0 - u)
		return p
	var roll := age - FLIGHT
	var x := maxf(left_limit, land.x - ROLL_SPEED * roll)
	return Vector2(x, land.y - absf(sin(roll * 5.0)) * 10.0 * exp(-roll * 2.0))


## Pure: does it bump her at this age (only while falling)?
static func dangerous(age: float) -> bool:
	return age > 0.3 and age <= FLIGHT


func _ready() -> void:
	z_index = 5
	_update()


func now() -> float:
	var tr := TimeRewind.find(self)
	return tr.world_time if tr != null else _own_time


func age() -> float:
	return now() - born


func _physics_process(delta: float) -> void:
	_own_time += delta
	_update()


func _update() -> void:
	var a := age()
	if a < 0.0:
		# Back in the beak!
		if boss != null and is_instance_valid(boss) and boss.has_method(&"swallow"):
			boss.call(&"swallow", self)
		queue_free()
		return
	if a >= GONE_AT and not _rewinding():
		# A chick hops away: no going back (it is gone for good).
		queue_free()
		return
	global_position = path(a, from, to, floor_left)
	rotation = -a * 3.0 if a > FLIGHT else a * 2.0
	if dangerous(a) and not _rewinding():
		var p := get_tree().get_first_node_in_group(&"player") as Node2D
		if p != null and p.global_position.distance_to(global_position) < RADIUS + 40.0 and p.has_method(&"take_hit"):
			p.call(&"take_hit", global_position)
	queue_redraw()


func _rewinding() -> bool:
	var tr := TimeRewind.find(self)
	return tr != null and tr.rewinding


## The boss fell: every egg cracks at once.
func crack() -> void:
	born = now() - CRACK_AT


func _draw() -> void:
	var a := age()
	if a < CRACK_AT and _rewinding():
		# Flying back AT him: golden glow + a trail of ghost eggs behind it
		# (the way it came from), bigger on the last stretch into the beak.
		draw_set_transform(Vector2.ZERO, -rotation)
		for k in range(4, 0, -1):
			var g := path(a + k * 0.06, from, to, floor_left) - global_position
			draw_circle(g, RADIUS * (0.95 - k * 0.12), Color(1, 0.8, 0.2, 0.55 - k * 0.1))
		draw_circle(Vector2.ZERO, RADIUS + 16.0, Color(1, 0.85, 0.3, 0.5))
		draw_arc(Vector2.ZERO, RADIUS + 16.0, 0, TAU, 20, Color(1, 0.6, 0.1, 0.8), 3.0, true)
		draw_set_transform(Vector2.ZERO)
		var big := 1.0 + 0.5 * clampf(1.0 - a / 0.4, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * big)
	if a < CRACK_AT:
		var pts := PackedVector2Array()
		for k in 20:
			var t := k * TAU / 20.0
			pts.append(Vector2(cos(t) * RADIUS * 0.85, sin(t) * RADIUS - (5.0 if sin(t) < 0.0 else 0.0)))
		draw_colored_polygon(pts, SHELL)
		draw_circle(Vector2(-6, -8), 5.0, SPOT)
		draw_circle(Vector2(8, 4), 4.0, SPOT)
		draw_circle(Vector2(-2, 12), 3.0, SPOT)
		draw_polyline(pts + PackedVector2Array([pts[0]]), INK, 2.5, true)
		if a > CRACK_AT - 0.6:
			draw_polyline(PackedVector2Array([Vector2(-18, 0), Vector2(-8, -6), Vector2(0, 2), Vector2(8, -6), Vector2(18, 0)]), INK, 2.0, true)
		draw_set_transform(Vector2.ZERO)
		return
	# A chick hopping off (upright, fading).
	var u := (a - CRACK_AT) / (GONE_AT - CRACK_AT)
	draw_set_transform(Vector2(-40.0 * u, -absf(sin(u * 12.0)) * 30.0), -rotation)
	var al := 1.0 - u
	draw_circle(Vector2.ZERO, 16.0, Color(1, 0.88, 0.3, al))
	draw_circle(Vector2(-6, -4), 3.0, Color(INK, al))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-24, 3), Vector2(-14, 6)]), Color(1, 0.55, 0.1, al))
	draw_arc(Vector2(0, 14), 18.0, PI * 1.1, PI * 1.9, 8, Color(SHELL, al), 6.0)
	draw_set_transform(Vector2.ZERO)
