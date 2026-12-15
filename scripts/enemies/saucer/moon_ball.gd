extends Node2D
## Glowing moon ball dropped by the flying saucer. It floats down slowly; a
## ring on the floor shows where it will land. When the heroine touches it
## (a jump into it, a head-bump) or screams at it, it is SENT BACK: it flies
## up to the saucer (`target`), and `returned` fires when it hits. A ball that
## reaches the floor just bounces softly and fades (it never hurts: the
## fight is a game of ping-pong). Origin: the ball (global).

signal returned
signal missed

const Scream := preload("res://scripts/player/scream.gd")

const RADIUS := 36.0
const FALL_SPEED := 150.0
const RETURN_SPEED := 1100.0
## Her body (centre) touches the ball within this distance (px).
const TOUCH_REACH := 95.0
const SCREAM_REACH := 300.0
const EDGE := Color("#2b1a3a")

var floor_y := 0.0
var player: Node2D
## Node it flies back to once sent back (the saucer).
var target: Node2D
var sent := false
var done := false
var _time := 0.0


## Pure: does her body at `body` touch a ball at `ball`?
static func is_touch(body: Vector2, ball: Vector2) -> bool:
	return body.distance_to(ball) <= TOUCH_REACH


## Pure: the ball's position after `delta` s flying back to `to`; it never
## overshoots.
static func fly_back(from: Vector2, to: Vector2, delta: float) -> Vector2:
	return from.move_toward(to, RETURN_SPEED * delta)


func _ready() -> void:
	if is_instance_valid(player) and player.has_signal(&"screamed"):
		player.connect(&"screamed", _on_screamed)


func _on_screamed() -> void:
	if sent or done or not is_instance_valid(player):
		return
	if Scream.in_wave(player.global_position, int(player.get(&"facing")), global_position, SCREAM_REACH):
		send_back()


## Ping! The ball flies back up to the saucer.
func send_back() -> void:
	if sent or done:
		return
	sent = true
	Fx.sparkle(global_position, Color("#ff9fe0"), 24)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "boing", 0.0)


func _physics_process(delta: float) -> void:
	if done:
		return
	_time += delta
	if sent:
		if not is_instance_valid(target):
			_fade()
			return
		global_position = fly_back(global_position, target.global_position, delta)
		if global_position.distance_to(target.global_position) < 8.0:
			done = true
			returned.emit()
			queue_free()
		queue_redraw()
		return
	global_position.y += FALL_SPEED * delta
	if is_instance_valid(player) and is_touch(player.global_position, global_position):
		send_back()
		return
	if global_position.y >= floor_y - RADIUS:
		global_position.y = floor_y - RADIUS
		_fade()
	queue_redraw()


func _fade() -> void:
	done = true
	missed.emit()
	Fx.sparkle(global_position, Color("#c9b8ff"), 14)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.4, 0.5), 0.15)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)


func _draw() -> void:
	if not sent and not done:
		# Landing ring on the floor.
		var pulse := 0.5 + 0.5 * sin(_time * 8.0)
		draw_set_transform(Vector2(0, floor_y - global_position.y), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 60.0, Color(0.8, 0.6, 1.0, 0.2 + 0.2 * pulse))
		draw_arc(Vector2.ZERO, 60.0, 0, TAU, 32, Color("#b48cff"), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, RADIUS + 14.0, Color(1.0, 0.7, 0.95, 0.25))
	draw_circle(Vector2.ZERO, RADIUS + 4.0, EDGE)
	draw_circle(Vector2.ZERO, RADIUS, Color("#ffd6f4"))
	draw_circle(Vector2(8, 10), 9.0, Color("#e8a6d8"))
	draw_circle(Vector2(-12, 4), 6.0, Color("#e8a6d8"))
	draw_circle(Vector2(-10, -14), 10.0, Color(1, 1, 1, 0.8))
