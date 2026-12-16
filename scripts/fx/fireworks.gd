extends Node2D
## Feu d'artifice réaliste (fin de boss, titre, récompenses).
## Fusée : étincelles de queue qui sifflent en montant, puis explosion en sphère
## de traînées lumineuses (particules étirées dans le sens de la vitesse, avec
## frottement + gravité), lueur qui éclaire le ciel, scintillement en fin de vie
## et crépitement. Quatre styles : pivoine, saule, palmier, chrysanthème.
## Tout est additif (lumineux), en quelques CPUParticles2D : aucun _draw,
## aucune lecture d'écran. Les sons sont décalés (boum après l'éclair) et
## accordés sur la tonalité de la musique. Se libère tout seul.

enum Style { PEONY, WILLOW, PALM, CHRYSANTHEMUM }

const PALETTES: Array[Array] = [
	[Color("#ff3b4e"), Color("#ffb3b3")],   # rouge
	[Color("#ffc93b"), Color("#fff2b0")],   # or
	[Color("#3bd1ff"), Color("#c9f3ff")],   # bleu glacé
	[Color("#7cff6f"), Color("#d8ffd2")],   # vert
	[Color("#d76fff"), Color("#f1d0ff")],   # violet
	[Color("#ff8a2b"), Color("#ffe0b0")],   # orange
]
const RISE_TIME := 0.7
const BURST_LIFETIME := 1.8
const MAX_BURSTS := 16
## Gamme pentatonique (demi-tons) : les notes des crépitements restent justes.
const PENTATONIC: Array[int] = [0, 2, 4, 7, 9, 12]

static var _streak: Texture2D
static var _dot: Texture2D
static var _glow: Texture2D
static var _additive: CanvasItemMaterial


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
		var top := Vector2(x, -height * randf_range(0.65, 1.2))
		tween.tween_callback(_rocket.bind(Vector2(x * 0.6, 120.0), top, i))
		tween.tween_interval(gap)
	tween.tween_interval(RISE_TIME + BURST_LIFETIME + 1.5)
	tween.tween_callback(queue_free)


# --- Fusée ------------------------------------------------------------------

func _rocket(from: Vector2, top: Vector2, index: int) -> void:
	var trail := _emitter(Color("#ffd27a"), 26, 0.55, false)
	trail.explosiveness = 0.0
	trail.one_shot = false
	trail.direction = Vector2.DOWN
	trail.spread = 14.0
	trail.initial_velocity_min = 40.0
	trail.initial_velocity_max = 130.0
	trail.gravity = Vector2(0, 160)
	trail.scale_amount_min = 0.3
	trail.scale_amount_max = 0.7
	trail.position = from
	add_child(trail)
	trail.emitting = true
	var head := Sprite2D.new()
	head.texture = _glow_texture()
	head.material = _add_material()
	head.modulate = Color(1.0, 0.9, 0.6, 0.9)
	head.scale = Vector2(0.22, 0.22)
	head.position = from
	add_child(head)
	var mid := from.lerp(top, 0.5) + Vector2(randf_range(-30.0, 30.0), 0)
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_fly.bind(trail, head, from, mid, top), 0.0, 1.0, RISE_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var after := create_tween()
	after.tween_interval(RISE_TIME)
	after.tween_callback(_burst.bind(top, index))
	after.tween_callback(func() -> void:
		trail.emitting = false
		head.queue_free())
	after.tween_interval(0.7)
	after.tween_callback(trail.queue_free)
	_whistle()


## Courbe de Bézier (légèrement courbée) suivie par la fusée.
func _fly(t: float, trail: Node2D, head: Node2D, from: Vector2, mid: Vector2, top: Vector2) -> void:
	if not is_instance_valid(trail):
		return
	var p := from.lerp(mid, t).lerp(mid.lerp(top, t), t)
	trail.position = p
	head.position = p


# --- Explosion --------------------------------------------------------------

func _burst(at: Vector2, index: int) -> void:
	var style: int = (index + randi() % 2) % 4
	var palette: Array = PALETTES[(index * 5 + randi() % 3) % PALETTES.size()]
	var main: Color = palette[0]
	var pale: Color = palette[1]
	match style:
		Style.WILLOW:
			_streaks(at, Color("#ffc93b"), Color("#fff2b0"), 200, 330.0, 2.8, 70.0, 150.0, 90.0)
		Style.PALM:
			_streaks(at, main, pale, 9, 620.0, 1.6, 140.0, 220.0, 60.0, 2.2)
			_streaks(at, pale, main, 60, 230.0, 1.4, 160.0, 240.0, 100.0)
		Style.CHRYSANTHEMUM:
			_streaks(at, main, pale, 240, 440.0, 1.9, 190.0, 300.0, 140.0)
			_streaks(at, pale, main, 50, 220.0, 1.6, 150.0, 220.0, 120.0)
		_:
			_streaks(at, main, pale, 260, 480.0, 1.7, 200.0, 320.0, 150.0)
	_crackle(at, pale)
	_sky_glow(at, main)
	Fx.shake(5.0, 0.2)
	# Le boum arrive un peu après l'éclair, comme dans la vraie vie.
	_later(0.14, _boom)
	for k in 4:
		_later(0.9 + k * randf_range(0.08, 0.2) + randf() * 0.3, _pop_note)


## Gerbe de traînées : particules longues orientées selon leur vitesse, freinées
## par le frottement, qui retombent (gravité) en s'estompant.
func _streaks(at: Vector2, color: Color, pale: Color, amount: int, speed: float,
		life: float, damp_min: float, damp_max: float, gravity: float, length := 1.0) -> void:
	var p := _emitter(color, amount, life, true)
	p.position = at
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.55
	p.initial_velocity_max = speed
	p.damping_min = damp_min * 0.8
	p.damping_max = damp_max
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = 0.45 * length
	p.scale_amount_max = 0.8 * length
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 0.85, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, pale, color, Color(color, 0.55), Color(color, 0.0)])
	p.color_ramp = ramp
	add_child(p)
	p.emitting = true
	_free_later(p, life + 0.2)


## Étincelles qui scintillent (alpha qui clignote) et crépitent en fin de vie.
func _crackle(at: Vector2, color: Color) -> void:
	var p := _emitter(color, 60, 1.5, false)
	p.position = at
	p.explosiveness = 0.15
	p.spread = 180.0
	p.direction = Vector2.UP
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 190.0
	p.damping_min = 70.0
	p.damping_max = 110.0
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.6
	var twinkle := Gradient.new()
	twinkle.offsets = PackedFloat32Array([0.0, 0.2, 0.3, 0.45, 0.55, 0.7, 0.8, 1.0])
	twinkle.colors = PackedColorArray([
		Color(1, 1, 1, 0), Color.WHITE, Color(color, 0.1), Color.WHITE,
		Color(color, 0.05), Color.WHITE, Color(color, 0.2), Color(color, 0)])
	p.color_ramp = twinkle
	add_child(p)
	p.emitting = true
	_free_later(p, 1.7)


## Lueur : le ciel s'éclaire brièvement autour de l'explosion.
func _sky_glow(at: Vector2, color: Color) -> void:
	var g := Sprite2D.new()
	g.texture = _glow_texture()
	g.material = _add_material()
	g.modulate = Color(color, 0.55)
	g.scale = Vector2(0.8, 0.8)
	g.position = at
	add_child(g)
	var t := g.create_tween().set_parallel(true)
	t.tween_property(g, "scale", Vector2(3.4, 3.4), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(g, "modulate:a", 0.0, 0.7)
	t.chain().tween_callback(g.queue_free)


# --- Sons -------------------------------------------------------------------

## Sifflement : le "star" accordé sur la musique, glissando jusqu'à l'octave.
func _whistle() -> void:
	var player := _play("star", 0.0)
	if player == null:
		return
	player.volume_db = -14.0
	var base := player.pitch_scale
	var t := player.create_tween().set_ignore_time_scale(true)
	t.tween_property(player, "pitch_scale", base * 2.0, RISE_TIME)


func _boom() -> void:
	var player := _play("pop", 0.0)
	if player != null:
		player.pitch_scale = 0.45
		player.volume_db = 2.0


## Crépitement : petits "pop" aigus sur une gamme pentatonique (jamais faux).
func _pop_note() -> void:
	var player := _play("pop", 0.0)
	if player != null:
		player.pitch_scale = pow(2.0, PENTATONIC[randi() % PENTATONIC.size()] / 12.0) * 1.6
		player.volume_db = -12.0


func _play(sound: String, jitter: float) -> AudioStreamPlayer:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		return sfx.call(&"play", sound, jitter) as AudioStreamPlayer
	return null


# --- Utilitaires ------------------------------------------------------------

func _later(seconds: float, callback: Callable) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_callback(callback)


func _free_later(node: Node, seconds: float) -> void:
	var t := node.create_tween()
	t.tween_interval(seconds)
	t.tween_callback(node.queue_free)


## Émetteur additif. `streak` = traînée étirée dans le sens du mouvement.
func _emitter(color: Color, amount: int, lifetime: float, streak: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = lifetime
	p.lifetime_randomness = 0.25
	p.texture = _streak_texture() if streak else _dot_texture()
	p.particle_flag_align_y = streak
	p.material = _add_material()
	p.color = color
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	fade.colors = PackedColorArray([color, color, Color(color, 0.0)])
	p.color_ramp = fade
	return p


static func _add_material() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive


## Traînée : fine et longue, brillante au centre, s'efface aux deux bouts.
static func _streak_texture() -> Texture2D:
	if _streak == null:
		var w := 4
		var h := 40
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			var along := 1.0 - absf(float(y) - h * 0.7) / (h * 0.7 if y < h * 0.7 else h * 0.3)
			for x in w:
				var across := 1.0 - absf(float(x) - (w - 1) * 0.5) / (w * 0.5)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(along * across * 1.6, 0.0, 1.0)))
		_streak = ImageTexture.create_from_image(img)
	return _streak


static func _dot_texture() -> Texture2D:
	if _dot == null:
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var d := Vector2(x - 5.5, y - 5.5).length() / 5.5
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.2, 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(img)
	return _dot


## Halo doux (dégradé radial) pour la lueur et la tête de la fusée.
static func _glow_texture() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_glow = t
	return _glow
