extends Node2D
## Cream puff thrown by the Bébé Glouton in a tantrum: a slow arc from his
## hand to `target` (on the floor). A pink ring on the floor shows where it
## will land the whole time. Touching the splat hurts her a little (no game
## over, as everywhere). Origin: the puff itself (global); the ring is drawn
## at the target.

signal landed(at: Vector2)

const EDGE := Color("#2b1a3a")
const FLIGHT_TIME := 1.3
const ARC_HEIGHT := 380.0
## She is hit when her feet are this close to the splat (px).
const SPLAT_REACH := Vector2(80, 70)

var start := Vector2.ZERO
var target := Vector2.ZERO
var t := 0.0
var player: Node2D
var done := false


## Pure: position along the arc at `k` (0..1).
static func arc_point(from: Vector2, to: Vector2, k: float, height: float) -> Vector2:
	return from.lerp(to, k) + Vector2(0, -height * 4.0 * k * (1.0 - k))


## Pure: does the splat at `at` touch feet at `feet`?
static func hits(at: Vector2, feet: Vector2) -> bool:
	return absf(feet.x - at.x) <= SPLAT_REACH.x and absf(feet.y - at.y) <= SPLAT_REACH.y


func _physics_process(delta: float) -> void:
	if done:
		return
	t += delta / FLIGHT_TIME
	if t >= 1.0:
		_splat()
		return
	position = arc_point(start, target, t, ARC_HEIGHT)
	rotation += delta * 6.0
	queue_redraw()


func _splat() -> void:
	done = true
	position = target
	Fx.sparkle(target + Vector2(0, -20), Color("#fff7ee"), 20)
	Fx.shake(4.0, 0.15)
	if is_instance_valid(player) and player.has_method(&"take_hit"):
		var hurtable: bool = not (player.has_method(&"is_respawning") and player.call(&"is_respawning"))
		if hurtable and hits(target, player.global_position + Vector2(0, 60)):
			player.call(&"take_hit", target)
	landed.emit(target)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)
	queue_redraw()


func _draw() -> void:
	if done:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2(1.6, 0.5))
		draw_circle(Vector2.ZERO, 40.0, Color("#fff7ee"))
		return
	# Landing ring on the floor (in local space: target - position).
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	var ring := target - position
	var pulse := 0.5 + 0.5 * sin(t * 30.0)
	draw_set_transform(ring, -rotation, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 70.0, Color(1.0, 0.4, 0.7, 0.25 + 0.2 * pulse))
	draw_arc(Vector2.ZERO, 70.0, 0, TAU, 32, Color("#ff3b8c"), 6.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, 36.0, EDGE)
	draw_circle(Vector2.ZERO, 32.0, Color("#f3d2a0"))
	draw_circle(Vector2(0, -10), 26.0, Color("#fff7ee"))
	draw_circle(Vector2(0, -30), 9.0, Color("#ff3b5c"))
