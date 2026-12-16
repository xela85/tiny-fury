extends Node2D
## Feu d'artifice (fin de boss) : des fusées montent puis éclatent en gerbes
## colorées. Quelques CPUParticles2D par éclat, aucune lecture d'écran, aucun
## _draw : léger pour le navigateur. Se libère tout seul.

const BURST_COLORS: Array[Color] = [
	Color("#ff3b6b"), Color("#ffd93b"), Color("#3bd1ff"),
	Color("#7cff6f"), Color("#ff6fd8"), Color("#ffffff"),
]
const RISE_TIME := 0.55
const BURST_LIFETIME := 1.4
const BURST_AMOUNT := 70
const MAX_BURSTS := 16

static var _dot: Texture2D


## Lance `count` fusées autour de `center` (monde), une toutes les `gap` s.
static func launch(parent: Node, center: Vector2, count := 10, spread := 700.0,
		gap := 0.28, height := 520.0) -> Node2D:
	var fw: Node2D = (load("res://scripts/fx/fireworks.gd") as GDScript).new()
	fw.name = "Fireworks"
	fw.z_index = 60
	parent.add_child(fw)
	fw.global_position = center
	fw.call(&"start", clampi(count, 1, MAX_BURSTS), spread, gap, height)
	return fw


func start(count: int, spread: float, gap: float, height: float) -> void:
	var tween := create_tween()
	for i in count:
		var x := lerpf(-spread, spread, (float(i) + randf() * 0.8) / float(count))
		var top := Vector2(x, -height * randf_range(0.6, 1.2))
		tween.tween_callback(_rocket.bind(Vector2(x * 0.7, 120.0), top, i))
		tween.tween_interval(gap)
	tween.tween_interval(RISE_TIME + BURST_LIFETIME + 0.2)
	tween.tween_callback(queue_free)


func _rocket(from: Vector2, top: Vector2, index: int) -> void:
	var trail := _particles(Color("#fff3a8"), 14, 0.5)
	trail.explosiveness = 0.0
	trail.spread = 25.0
	trail.direction = Vector2.DOWN
	trail.initial_velocity_min = 30.0
	trail.initial_velocity_max = 90.0
	trail.scale_amount_max = 2.0
	trail.position = from
	trail.emitting = true
	trail.one_shot = false
	add_child(trail)
	var tween := create_tween()
	tween.tween_property(trail, "position", top, RISE_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_burst.bind(top, index))
	tween.tween_callback(func() -> void: trail.emitting = false)
	tween.tween_interval(0.6)
	tween.tween_callback(trail.queue_free)
	_sfx("star" if index % 2 == 0 else "checkpoint")


func _burst(at: Vector2, index: int) -> void:
	var main_color := BURST_COLORS[index % BURST_COLORS.size()]
	var second := BURST_COLORS[(index + 2) % BURST_COLORS.size()]
	var big := _particles(main_color, BURST_AMOUNT, BURST_LIFETIME)
	big.position = at
	big.spread = 180.0
	big.direction = Vector2.UP
	big.initial_velocity_min = 260.0
	big.initial_velocity_max = 380.0
	big.damping_min = 120.0
	big.damping_max = 160.0
	big.gravity = Vector2(0, 220)
	add_child(big)
	big.emitting = true
	var glitter := _particles(second, 30, BURST_LIFETIME * 0.8)
	glitter.position = at
	glitter.spread = 180.0
	glitter.initial_velocity_min = 90.0
	glitter.initial_velocity_max = 180.0
	glitter.damping_min = 60.0
	glitter.damping_max = 90.0
	glitter.gravity = Vector2(0, 120)
	add_child(glitter)
	glitter.emitting = true
	Fx.shake(5.0, 0.2)
	_sfx("pop")
	for p: CPUParticles2D in [big, glitter]:
		var t := p.create_tween()
		t.tween_interval(BURST_LIFETIME + 0.1)
		t.tween_callback(p.queue_free)


func _particles(color: Color, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = lifetime
	p.texture = _dot_texture()
	p.angle_max = 360.0
	p.scale_amount_min = 1.6
	p.scale_amount_max = 3.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, color, Color(color, 0.8), Color(color, 0.0)])
	p.color_ramp = ramp
	return p


func _sfx(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound, 0.0)


static func _dot_texture() -> Texture2D:
	if _dot == null:
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var d := Vector2(x - 5.5, y - 5.5).length() / 5.5
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.2, 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(img)
	return _dot
