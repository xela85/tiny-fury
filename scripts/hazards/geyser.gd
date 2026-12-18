extends Area2D
## Friendly lava geyser: stepping on it launches the heroine high into the air
## (a trampoline, never a hazard). Painted mound, effects drawn in code.
## With `rhythm_period` > 0 it erupts in a rhythm: active for `rhythm_active`
## seconds, then at rest, with a clear WARNING (bubbles, smoke, wobble, a
## filling ring) during the last `rhythm_warning` seconds of the rest. It
## only launches while ACTIVE. `rhythm_period` = 0 keeps it always on.

signal warned
signal erupted

const Cull := preload("res://scripts/fx/cull.gd")
enum State { ACTIVE, REST, WARNING }

## Seconds of a full cycle (active + rest). 0 = always on.
@export var rhythm_period := 0.0
@export var rhythm_active := 1.5
@export var rhythm_warning := 1.0
## Where in the cycle it starts (0..1), to desynchronise geysers.
@export var rhythm_phase := 0.0

const LAUNCH_VELOCITY := -1350.0
const SIZE := Vector2(96, 40)
const COOLDOWN := 0.4
const PICTURE := preload("res://assets/ai/plein_air/mound.png")

var _cooldown := 0.0
var _puff_time := 0.0
var _spray: CPUParticles2D
var _smoke: CPUParticles2D
var _time := 0.0
var _state := State.ACTIVE


## Pure: the upward speed given by a geyser (always stronger than a normal jump).
static func launch_velocity() -> float:
	return LAUNCH_VELOCITY


## Pure: the state at `time` seconds. period <= 0 means always ACTIVE. The
## cycle is ACTIVE (`active` s), a short REST, then WARNING (`warning` s)
## right before the next eruption.
static func state_at(time: float, period: float, active: float, warning: float, phase := 0.0) -> State:
	if period <= 0.0:
		return State.ACTIVE
	var t := fposmod(time + phase * period, period)
	if t < active:
		return State.ACTIVE
	if t >= period - warning:
		return State.WARNING
	return State.REST


## Pure: 0..1 progress of the warning (0 outside of it).
static func warning_progress(time: float, period: float, warning: float, phase := 0.0) -> float:
	if period <= 0.0 or warning <= 0.0:
		return 0.0
	var t := fposmod(time + phase * period, period)
	if t < period - warning:
		return 0.0
	return clampf((t - (period - warning)) / warning, 0.0, 1.0)


## Pure: does a geyser in this state launch?
static func launches_in(state: State) -> bool:
	return state == State.ACTIVE


func current_state() -> State:
	return state_at(_time, rhythm_period, rhythm_active, rhythm_warning, rhythm_phase)


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SIZE.x, 30)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -15)
	add_child(collision)
	monitorable = false
	_spray = CPUParticles2D.new()
	_spray.amount = 14
	_spray.lifetime = 0.9
	_spray.direction = Vector2.UP
	_spray.spread = 12.0
	_spray.initial_velocity_min = 160.0
	_spray.initial_velocity_max = 320.0
	_spray.gravity = Vector2(0, 500)
	_spray.scale_amount_min = 4.0
	_spray.scale_amount_max = 8.0
	_spray.color = Color("#ff9a3c")
	_spray.position = Vector2(0, -20)
	add_child(_spray)
	_smoke = CPUParticles2D.new()
	_smoke.amount = 10
	_smoke.lifetime = 1.0
	_smoke.emitting = false
	_smoke.direction = Vector2.UP
	_smoke.spread = 25.0
	_smoke.initial_velocity_min = 30.0
	_smoke.initial_velocity_max = 90.0
	_smoke.gravity = Vector2(0, -40)
	_smoke.scale_amount_min = 6.0
	_smoke.scale_amount_max = 12.0
	_smoke.color = Color(0.75, 0.7, 0.68, 0.7)
	_smoke.position = Vector2(0, -30)
	add_child(_smoke)
	_state = current_state()
	_apply_particles()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_puff_time += delta
	_time += delta
	var state := current_state()
	if state != _state:
		_state = state
		_apply_particles()
		if state == State.WARNING:
			warned.emit()
		elif state == State.ACTIVE:
			erupted.emit()
	if Cull.on_screen(self, 1200.0):
		queue_redraw()
	if _cooldown > 0.0 or not launches_in(state):
		return
	for body in get_overlapping_bodies():
		if body.has_method(&"stomp_bounce") and body.get(&"velocity") != null:
			launch(body)
			break


func _apply_particles() -> void:
	_spray.emitting = _state == State.ACTIVE
	_smoke.emitting = _state == State.WARNING
	_smoke.amount = 10


func launch(body: Node2D) -> void:
	_cooldown = COOLDOWN
	body.call(&"stomp_bounce", true)
	body.set(&"velocity", Vector2(body.get(&"velocity").x, launch_velocity()))
	Fx.shake(5.0, 0.2)
	Fx.sparkle(global_position + Vector2(0, -40), Color("#ffb347"), 24)
	Fx.pop_text(global_position + Vector2(0, -160), "Pouf !", Color("#ffb347"))
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "geyser")


func _draw() -> void:
	if rhythm_period <= 0.0:
		_draw_mound(1.0 + 0.15 * sin(_puff_time * 6.0), Color.WHITE, Color("#ffcf4a"), 0.0)
		_draw_chevrons()
		return
	var ink := Color("#2b1a12")
	match _state:
		State.REST:
			# Cold, sleepy mound: dark rock, dim ember.
			_draw_mound(0.7, Color(0.65, 0.6, 0.6), Color("#8a4b2f"), 0.0)
		State.WARNING:
			var p := warning_progress(_time, rhythm_period, rhythm_warning, rhythm_phase)
			var wobble := sin(_puff_time * 45.0) * (1.0 + 4.0 * p)
			_draw_mound(0.8 + 0.5 * p, Color.WHITE.lerp(Color(1.3, 0.9, 0.75), p), Color("#ffcf4a"), wobble)
			# Bubbles popping on top of the mound.
			for i in 4:
				var b := fposmod(_puff_time * (1.2 + 0.4 * i) + i * 0.27, 1.0)
				draw_circle(Vector2((i - 1.5) * 20.0 + wobble, -SIZE.y - 8.0 - b * 40.0 * p), 5.0 + 5.0 * (1.0 - b),
						Color("#ffb347", 0.4 + 0.5 * p))
			# A ring that fills up: the eruption is coming.
			var centre := Vector2(0, -SIZE.y - 90.0)
			draw_arc(centre, 20.0, 0.0, TAU, 24, Color(ink, 0.5), 9.0, true)
			draw_arc(centre, 20.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(p, 0.02), 24, Color("#ffd34a"), 6.0, true)
			_draw_chevrons()
		State.ACTIVE:
			var flicker := 1.0 + 0.08 * sin(_puff_time * 30.0)
			var top := -SIZE.y - 250.0 * flicker
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -SIZE.y), Vector2(-14, top),
					Vector2(14, top), Vector2(22, -SIZE.y)]), Color("#ff8a2a", 0.75))
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -SIZE.y), Vector2(-6, top + 20.0),
					Vector2(6, top + 20.0), Vector2(10, -SIZE.y)]), Color("#ffe27a", 0.9))
			draw_circle(Vector2(0, top), 20.0, Color("#ffcf4a", 0.9))
			_draw_mound(1.15, Color.WHITE, Color("#ffcf4a"), 0.0)


func _draw_mound(pulse: float, tint: Color, glow: Color, wobble: float) -> void:
	var h := SIZE.y * pulse
	draw_texture_rect(PICTURE, Rect2(-SIZE.x / 2.0 - 4.0 + wobble, -h - 6.0, SIZE.x + 8.0, h + 6.0), false, tint)
	draw_set_transform(Vector2(wobble, -h), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 15.0, glow)
	draw_set_transform(Vector2.ZERO)

## Friendly "jump on me!" chevrons bobbing above it (it is a trampoline).
func _draw_chevrons() -> void:
	var ink := Color("#2b1a12")
	var bob := 8.0 * sin(_puff_time * 5.0)
	var base := -SIZE.y - 50.0 if rhythm_period <= 0.0 else -SIZE.y - 130.0
	for i in 2:
		var y := base - i * 26.0 + bob
		var chevron := PackedVector2Array([Vector2(-22, y + 12), Vector2(0, y - 8), Vector2(22, y + 12)])
		draw_polyline(chevron, ink, 11.0, true)
		draw_polyline(chevron, Color("#ffe27a"), 6.0, true)
