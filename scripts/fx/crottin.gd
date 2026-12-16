extends Node2D
## A funny little dropping left by the pony (Pony world): it falls out of the
## pony's behind, plops with a squish, steams for a while and two flies buzz
## around it, then it fades away. Purely decoration: nothing collides with it.
## Drawn in code (a few polygons, ~4 draw calls), culled off-screen.

const Cull := preload("res://scripts/fx/cull.gd")
const LIFETIME := 7.0
const FALL := 0.28
const BROWN := Color(0.42, 0.26, 0.14)
const BROWN_LIGHT := Color(0.55, 0.36, 0.2)
const BROWN_DARK := Color(0.3, 0.18, 0.1)

var ground_y := 0.0
var _age := 0.0
var _steam: CPUParticles2D


## Pure: vertical offset above the ground (px, >= 0) at age `age`.
static func height_at(age: float, drop_height: float) -> float:
	if age >= FALL:
		return 0.0
	var k := age / FALL
	return drop_height * (1.0 - k * k)


## Pure: squash factor (1 = round) just after landing, bouncing back.
static func squash_at(age: float) -> float:
	var t := age - FALL
	if t < 0.0 or t > 0.35:
		return 1.0
	return 1.0 - 0.45 * exp(-t * 9.0) * cos(t * 22.0)


func _ready() -> void:
	z_index = 3
	_steam = CPUParticles2D.new()
	_steam.amount = 6
	_steam.lifetime = 1.4
	_steam.emitting = false
	_steam.direction = Vector2.UP
	_steam.spread = 18.0
	_steam.gravity = Vector2(0, -14)
	_steam.initial_velocity_min = 8.0
	_steam.initial_velocity_max = 20.0
	_steam.scale_amount_min = 3.0
	_steam.scale_amount_max = 6.0
	_steam.color = Color(1, 1, 1, 0.35)
	_steam.position = Vector2(0, -14)
	add_child(_steam)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		get_tree().create_timer(FALL).timeout.connect(func() -> void: sfx.call(&"play", "plop"))


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	if not _steam.emitting and _age >= FALL and _age < LIFETIME - 2.0:
		_steam.emitting = true
	elif _steam.emitting and _age >= LIFETIME - 2.0:
		_steam.emitting = false
	modulate.a = clampf((LIFETIME - _age) / 1.0, 0.0, 1.0)
	if Cull.on_screen(self, 120.0):
		queue_redraw()


func _draw() -> void:
	var lift := height_at(_age, 70.0)
	var sq := squash_at(_age)
	# Three stacked swirls, a little curl on top, two cheerful eyes.
	var base := Vector2(0, -lift)
	_blob(base + Vector2(0, -7.0 * sq), Vector2(17, 8.0 * sq), BROWN_DARK)
	_blob(base + Vector2(0, -15.0 * sq), Vector2(12, 6.5 * sq), BROWN)
	_blob(base + Vector2(0, -22.0 * sq), Vector2(7, 5.0 * sq), BROWN_LIGHT)
	draw_circle(base + Vector2(1, -29.0 * sq), 2.4, BROWN_LIGHT)
	draw_circle(base + Vector2(-3.5, -15.0 * sq), 1.6, Color.WHITE)
	draw_circle(base + Vector2(3.5, -15.0 * sq), 1.6, Color.WHITE)
	draw_circle(base + Vector2(-3.5, -15.0 * sq), 0.8, Color.BLACK)
	draw_circle(base + Vector2(3.5, -15.0 * sq), 0.8, Color.BLACK)
	# Two flies circling above once it has landed.
	if _age > FALL + 0.3:
		for i in 2:
			var a := _age * (4.0 + i) + i * PI
			var pos := Vector2(cos(a) * (20.0 + 4.0 * i), -34.0 + sin(a * 1.7) * 9.0)
			draw_circle(pos, 1.8, Color(0.1, 0.1, 0.12))
			draw_circle(pos + Vector2(-1.5, -1.5), 1.6, Color(0.9, 0.95, 1.0, 0.6))


func _blob(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)
