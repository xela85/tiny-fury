extends Node2D
## A giant wrapped candy dropped from a jar: falls onto the boss belt, then
## rides it (both ways), stopping at its ends. Origin at its centre.

const EDGE := Color("#2b1a3a")
const GRAVITY := 1800.0
const RADIUS := 30.0

var color := Color("#ff5fa2")
## Belt it lands on (conveyor_belt.gd) and the y of its top surface.
var belt: Node2D
var vy := 0.0
var landed := false
var spin := 0.0


## Pure: x after riding a belt for `delta` s, kept between its ends.
static func ride(x: float, belt_velocity: float, delta: float, left: float, right: float) -> float:
	return clampf(x + belt_velocity * delta, left + RADIUS, right - RADIUS)


func _physics_process(delta: float) -> void:
	if belt == null:
		return
	var top: float = belt.global_position.y - RADIUS
	if not landed:
		vy += GRAVITY * delta
		global_position.y += vy * delta
		if global_position.y >= top:
			global_position.y = top
			landed = true
			Fx.sparkle(global_position, color, 12)
		return
	var half: float = belt.call(&"width") / 2.0
	var v: float = belt.call(&"velocity")
	global_position.x = ride(global_position.x, v, delta, belt.global_position.x - half, belt.global_position.x + half)
	spin += v * delta / RADIUS
	queue_redraw()


func _draw() -> void:
	for side in [-1.0, 1.0]:
		var w := PackedVector2Array([Vector2(side * RADIUS * 0.8, 0), Vector2(side * RADIUS * 1.7, -20),
				Vector2(side * RADIUS * 1.7, 20)])
		draw_colored_polygon(w, color.lightened(0.3))
		w.append(w[0])
		draw_polyline(w, EDGE, 3.0, true)
	draw_circle(Vector2.ZERO, RADIUS + 3.0, EDGE)
	draw_circle(Vector2.ZERO, RADIUS, color)
	for k in 3:
		var a := spin + TAU * k / 3.0
		draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * RADIUS * 0.9, Color.WHITE, 6.0, true)
	draw_circle(Vector2(-10, -10), 7.0, Color(1, 1, 1, 0.7))
