extends Node2D
## A geyser hole in the volcano boss arena (the "Bouchon" fight). Drawn in
## code: a rock mound with a glowing mouth. `heat` (0..1) makes it glow and
## bubble while the boss sits on it; `erupt()` blows a big lava-and-steam
## column. Origin on the ground, at the middle of the hole.

const WIDTH := 230.0
const HEIGHT := 46.0
const ROCK := Color("#5b3a2e")
const ROCK_DARK := Color("#3a231b")
const GLOW := Color("#ff8a2b")
const HOT := Color("#fff27a")

## 0 = quiet, 1 = about to blow.
var heat := 0.0
var _t := 0.0
var _bubbles: CPUParticles2D


func _ready() -> void:
	z_index = 0
	_bubbles = CPUParticles2D.new()
	_bubbles.amount = 14
	_bubbles.lifetime = 0.7
	_bubbles.direction = Vector2.UP
	_bubbles.spread = 25.0
	_bubbles.initial_velocity_min = 60.0
	_bubbles.initial_velocity_max = 160.0
	_bubbles.gravity = Vector2(0, 120)
	_bubbles.scale_amount_min = 5.0
	_bubbles.scale_amount_max = 11.0
	_bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_bubbles.emission_rect_extents = Vector2(40, 4)
	_bubbles.color = Color(1.0, 0.55, 0.2, 0.9)
	_bubbles.position = Vector2(0, -HEIGHT + 6)
	_bubbles.emitting = false
	add_child(_bubbles)


func _process(delta: float) -> void:
	_t += delta
	_bubbles.emitting = heat > 0.05
	_bubbles.speed_scale = 0.6 + heat * 1.6
	queue_redraw()


## The big blow: lava drops and a steam column, a deep "fwoosh".
func erupt() -> void:
	for i in 2:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.85
		p.amount = 60 if i == 0 else 30
		p.lifetime = 1.2 if i == 0 else 1.8
		p.direction = Vector2.UP
		p.spread = 12.0 if i == 0 else 22.0
		p.initial_velocity_min = 700.0
		p.initial_velocity_max = 1300.0
		p.gravity = Vector2(0, 1400) if i == 0 else Vector2(0, -60)
		p.scale_amount_min = 10.0 if i == 0 else 26.0
		p.scale_amount_max = 22.0 if i == 0 else 48.0
		p.color = Color(1.0, 0.5, 0.15) if i == 0 else Color(1, 1, 1, 0.55)
		if i == 1:
			p.initial_velocity_min = 300.0
			p.initial_velocity_max = 700.0
			p.damping_min = 300.0
			p.damping_max = 500.0
		p.position = Vector2(0, -HEIGHT)
		add_child(p)
		p.emitting = true
		get_tree().create_timer(2.2).timeout.connect(p.queue_free)
	heat = 0.0


func _draw() -> void:
	var wob := sin(_t * 30.0) * 2.0 * heat
	var mound := PackedVector2Array([
		Vector2(-WIDTH * 0.5, 0), Vector2(-WIDTH * 0.38, -HEIGHT * 0.7), Vector2(-WIDTH * 0.22, -HEIGHT),
		Vector2(WIDTH * 0.22, -HEIGHT), Vector2(WIDTH * 0.38, -HEIGHT * 0.7), Vector2(WIDTH * 0.5, 0)])
	for i in mound.size():
		mound[i].x += wob
	draw_colored_polygon(mound, ROCK)
	var outline := mound.duplicate()
	outline.append(mound[0])
	draw_polyline(outline, ROCK_DARK, 4.0, true)
	# The glowing mouth: brighter and pulsing as it heats up.
	var pulse := 0.5 + 0.5 * sin(_t * (4.0 + heat * 14.0))
	var glow := GLOW.lerp(HOT, heat * pulse)
	draw_set_transform(Vector2(wob, -HEIGHT), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, WIDTH * 0.24 + 6.0 * heat, ROCK_DARK)
	draw_circle(Vector2.ZERO, WIDTH * 0.19 + 6.0 * heat * pulse, glow)
	draw_set_transform(Vector2.ZERO)
