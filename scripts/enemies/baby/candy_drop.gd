extends Node2D
## A giant wrapped candy dropped from a jar: falls onto the boss belt, then
## rides it (both ways), stopping at its ends. Origin at its centre.

const EDGE := Color("#2b1a3a")
const GRAVITY := 1800.0
const RADIUS := 30.0
const PICTURE := preload("res://assets/ai/objets/candy.png")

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
	draw_set_transform(Vector2.ZERO, spin)
	draw_texture_rect(PICTURE, Rect2(-RADIUS * 1.75, -RADIUS * 0.92, RADIUS * 3.5, RADIUS * 1.84), false, color.lightened(0.15))
	draw_set_transform(Vector2.ZERO)