extends "res://scripts/level/lava_raft.gd"
## Flat world (world 13): a big wet SPONGE that slides over a soapy puddle.
## Same child-proof ferry as the lava raft (waits for her, foam rims hold her
## on board, comes back empty), but it whizzes and leaves a trail of bubbles.

const SPONGE := preload("res://assets/ai/menage/sponge.png")
const FASTER := 2.2

var _bubbles: CPUParticles2D
var _squish := 0.0
var _had_rider := false


func _ready() -> void:
	speed_factor = FASTER
	splash_color = Color("#dff8ff")
	super()
	_bubbles = CPUParticles2D.new()
	_bubbles.amount = 26
	_bubbles.lifetime = 0.9
	_bubbles.emitting = false
	_bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_bubbles.emission_rect_extents = Vector2(tiles * TILE / 2.0, 6.0)
	_bubbles.position = Vector2(0, THICKNESS)
	_bubbles.direction = Vector2.UP
	_bubbles.spread = 50.0
	_bubbles.gravity = Vector2(0, -60)
	_bubbles.initial_velocity_min = 40.0
	_bubbles.initial_velocity_max = 150.0
	_bubbles.texture = preload("res://scripts/level/menage/bubble.gd").texture()
	_bubbles.scale_amount_min = 0.2
	_bubbles.scale_amount_max = 0.55
	_bubbles.color = Color(1, 1, 1, 0.85)
	add_child(_bubbles)


func _physics_process(delta: float) -> void:
	var was := rims_up(_progress, _target)
	super(delta)
	var moving := rims_up(_progress, _target)
	_bubbles.emitting = moving
	if moving and not was and has_rider():
		Sfx.play("sponge")
	var rider := has_rider()
	if rider and not _had_rider:
		_squish = 1.0
	_had_rider = rider
	_squish = move_toward(_squish, 0.0, delta * 2.5)


func _draw() -> void:
	var half := tiles * TILE / 2.0
	var sink := 7.0 * sin(_squish * PI)
	Painted.bar(self, SPONGE, Rect2(-half - 4.0, -6.0 + sink, half * 2.0 + 8.0, THICKNESS + 24.0 - sink))
	if rims_up(_progress, _target):
		for side: float in [-1.0, 1.0]:
			for i in 3:
				var c := Vector2(side * (half - 4.0), -8.0 - i * 15.0 + 3.0 * sin(_glow_time * 9.0 + i))
				draw_circle(c, 15.0 - i * 3.0, Color("#8fcbe6"))
				draw_circle(c, 12.5 - i * 3.0, Color("#f6fdff"))
