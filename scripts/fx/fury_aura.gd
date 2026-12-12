extends Node2D
## Red, pulsing "super fury" aura drawn behind its parent (the heroine),
## with rising embers. Hidden until `set_active(true)`.

const RADIUS := Vector2(58, 72)
const PULSE_SPEED := 10.0
const COLOR_OUTER := Color(1.0, 0.15, 0.1, 0.4)
const COLOR_INNER := Color(1.0, 0.45, 0.1, 0.45)

var _time := 0.0
var _embers: CPUParticles2D


func _ready() -> void:
	show_behind_parent = true
	visible = false
	_embers = CPUParticles2D.new()
	_embers.name = "Embers"
	_embers.emitting = false
	_embers.amount = 40
	_embers.lifetime = 0.7
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = 36.0
	_embers.direction = Vector2.UP
	_embers.spread = 30.0
	_embers.gravity = Vector2(0, -260)
	_embers.initial_velocity_min = 40.0
	_embers.initial_velocity_max = 120.0
	_embers.scale_amount_min = 4.0
	_embers.scale_amount_max = 9.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#ffd93b"), Color(1.0, 0.2, 0.1, 0.0)])
	_embers.color_ramp = ramp
	add_child(_embers)


func set_active(active: bool) -> void:
	visible = active
	_embers.emitting = active
	_time = 0.0
	queue_redraw()


func is_active() -> bool:
	return visible


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


## Pure: aura scale at `time`, pulsing between 0.9 and 1.1.
static func pulse(time: float) -> float:
	return 1.0 + 0.1 * sin(time * PULSE_SPEED)


func _draw() -> void:
	var s := pulse(_time)
	draw_set_transform(Vector2.ZERO, 0.0, RADIUS * s / RADIUS.x)
	draw_circle(Vector2.ZERO, RADIUS.x, COLOR_OUTER)
	draw_circle(Vector2.ZERO, RADIUS.x * 0.75, COLOR_INNER)
