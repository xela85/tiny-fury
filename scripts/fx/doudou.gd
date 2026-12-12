extends Node2D
## The T-Rex's lost doudou: a little blue teddy bear drawn in code (issue
## #14). `drop(from, to)` makes it float down from the sky with a sparkly
## trail, then `landed` is emitted.

signal landed

const FALL_TIME := 1.4
const SPIN := 0.25
const BODY := Color("#8ec5ff")
const BELLY := Color("#d8ecff")
const OUTLINE := Color("#2b1a4a")
const HEART := Color("#ff6fd8")

var _trail_time := 0.0
var falling := false


func _ready() -> void:
	z_index = 30


## Floats from `from` to `to` (global positions), rocking gently.
func drop(from: Vector2, to: Vector2) -> void:
	global_position = from
	falling = true
	var tween := create_tween()
	tween.tween_property(self, "global_position", to, FALL_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var rock := create_tween().set_loops(4)
	rock.tween_property(self, "rotation", SPIN, FALL_TIME / 8.0)
	rock.tween_property(self, "rotation", -SPIN, FALL_TIME / 8.0)
	tween.tween_callback(_on_landed)


func _on_landed() -> void:
	falling = false
	rotation = 0.0
	Fx.sparkle(global_position, Color("#ff9fe5"), 30)
	landed.emit()


func _process(delta: float) -> void:
	if not falling:
		return
	_trail_time += delta
	if _trail_time >= 0.15:
		_trail_time = 0.0
		Fx.sparkle(global_position, Color("#fff27a"), 6)


func _draw() -> void:
	# Ears, head, body, arms, legs: simple circles with a dark outline.
	var parts: Array = [
		[Vector2(-16, -38), 9.0], [Vector2(16, -38), 9.0], # ears
		[Vector2(-20, 4), 9.0], [Vector2(20, 4), 9.0], # arms
		[Vector2(-12, 26), 10.0], [Vector2(12, 26), 10.0], # legs
		[Vector2(0, 10), 20.0], # body
		[Vector2(0, -24), 20.0], # head
	]
	for p: Array in parts:
		draw_circle(p[0], float(p[1]) + 3.0, OUTLINE)
	for p: Array in parts:
		draw_circle(p[0], p[1], BODY)
	draw_circle(Vector2(0, 12), 11.0, BELLY)
	draw_circle(Vector2(0, -18), 8.0, BELLY)
	draw_circle(Vector2(-7, -27), 2.5, OUTLINE)
	draw_circle(Vector2(7, -27), 2.5, OUTLINE)
	draw_circle(Vector2(0, -20), 3.0, OUTLINE)
	# A small heart on the belly.
	draw_circle(Vector2(-3, 10), 3.5, HEART)
	draw_circle(Vector2(3, 10), 3.5, HEART)
	draw_colored_polygon(PackedVector2Array([Vector2(-6.5, 11), Vector2(6.5, 11), Vector2(0, 18)]), HEART)
