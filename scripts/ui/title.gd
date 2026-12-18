extends Control
## Title screen (the game's main scene): jungle parallax scrolling slowly, big
## bouncing "TINY FURY" logo, the heroine stomping, "Appuie sur A !" blinking.
## A / Start / Space / Enter -> confetti + sound -> `start_requested`, then the
## first level is loaded (only when this screen is the current scene, so tests
## can check the signal without changing scene).

signal start_requested

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Fireworks := preload("res://scripts/fx/fireworks.gd")
const ShaderWarmup := preload("res://scripts/fx/shader_warmup.gd")

const LEVEL_SCENE := "res://scenes/ui/world_map.tscn"
const MUSIC := "jungle_loop"
const LOGO_WORDS: Array[String] = ["TINY", "FURY"]
const LOGO_COLORS: Array[Color] = [
	Color("#ffd93b"), Color("#ff9f1c"), Color("#ff3b5c"), Color("#ff6fd8"),
]
const OUTLINE := Color("#2b1a4a")
## Seconds of party between the press and the level.
const START_DELAY := 1.7
## Presses are ignored for this long (a press still held from the last screen).
const INPUT_GRACE := 0.25

var is_starting := false
## Seconds during which presses are ignored (tests set it to 0).
var input_grace := INPUT_GRACE
var _stomp: Tween
var _blink: Tween
var _age := 0.0
var _letters: Array[Label] = []
var _heroine_base := Vector2.ZERO
var _heroine_scale := Vector2.ONE

@onready var _logo: VBoxContainer = $Logo
@onready var _heroine: AnimatedSprite2D = $Heroine
@onready var _prompt: Control = $Prompt
@onready var _pad_icon: Control = $Prompt/Row/PadA


func _ready() -> void:
	ShaderWarmup.start(self)
	_build_logo()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.17, 0.1, 0.29, 0.88)
	box.border_color = Color("#ffd93b")
	box.set_border_width_all(6)
	box.set_corner_radius_all(70)
	box.set_content_margin_all(16)
	box.content_margin_left = 28
	box.content_margin_right = 40
	_prompt.add_theme_stylebox_override(&"panel", box)
	_heroine_base = _heroine.position
	_sharpen_heroine()
	_add_shadow()
	_heroine.play(&"idle")
	_heroine_scale = _heroine.scale
	_stomp_loop()
	_blink_prompt()
	_ambient_fireworks()
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play_music"):
		sfx.call(&"play_music", MUSIC)


func _process(delta: float) -> void:
	_age += delta
	# Letters bob in a wave.
	for i in _letters.size():
		var letter := _letters[i]
		letter.position.y = letter_bob(_age, i)
		letter.rotation = sin(_age * 2.0 + i * 0.9) * 0.06


## Pure: vertical offset of logo letter `index` at time `t` (a little wave).
static func letter_bob(t: float, index: int) -> float:
	return sin(t * 3.0 - index * 0.7) * 10.0


## Pure: is `event` one of the presses that start the game?
## (A / Space = jump, Start / Esc / P = pause, Enter / A = ui_accept.)
static func is_start_event(event: InputEvent) -> bool:
	if event == null or event.is_echo():
		return false
	for action in [Actions.JUMP, Actions.PAUSE, Actions.UI_ACCEPT]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _age < input_grace:
		return
	if is_start_event(event):
		get_viewport().set_input_as_handled()
		start()


## Party, then the first level. Only the first call does anything.
func start() -> void:
	if is_starting:
		return
	is_starting = true
	_play_sound("victory")
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"confetti"):
		var view := get_viewport_rect().size
		fx.call(&"confetti", Vector2(view.x * 0.3, view.y * 0.75), 80)
		fx.call(&"confetti", Vector2(view.x * 0.7, view.y * 0.75), 80)
		fx.call(&"confetti", _heroine.global_position, 60)
	# Feu d'artifice sur tout l'écran avant de partir vers la carte.
	var size := get_viewport_rect().size
	Fireworks.launch(self, Vector2(size.x * 0.5, size.y * 0.75), 9, size.x * 0.45, 0.14, size.y * 0.55)
	# Big happy jump.
	if _stomp != null:
		_stomp.kill()
	_heroine.rotation = 0.0
	_heroine.scale = _heroine_scale
	var jump := create_tween()
	jump.tween_property(_heroine, "position:y", _heroine_base.y - 160.0, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump.tween_property(_heroine, "position:y", _heroine_base.y, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_heroine.play(&"jump")
	if _blink != null:
		_blink.kill()
	_prompt.modulate.a = 1.0
	var pop := create_tween()
	pop.tween_property(_prompt, "scale", Vector2(1.3, 1.3), 0.12)
	pop.tween_property(_prompt, "scale", Vector2.ONE, 0.2)
	start_requested.emit()
	if get_tree().current_scene == self:
		var go := create_tween()
		go.tween_interval(START_DELAY)
		go.tween_callback(_go_to_level)


## Quelques fusées discrètes toutes les ~8 s derrière le logo.
func _ambient_fireworks() -> void:
	var loop := create_tween().set_loops()
	loop.tween_interval(3.0)
	loop.tween_callback(func() -> void:
		if is_starting:
			return
		var size := get_viewport_rect().size
		Fireworks.launch(self, Vector2(size.x * 0.5, size.y * 0.8), 3, size.x * 0.42, 0.45, size.y * 0.6))
	loop.tween_interval(5.0)


func _go_to_level() -> void:
	get_tree().change_scene_to_file(LEVEL_SCENE)


func _build_logo() -> void:
	var font := FontVariation.new()
	font.base_font = get_theme_default_font()
	font.variation_embolden = 1.4
	var index := 0
	for w in LOGO_WORDS.size():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override(&"separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_logo.add_child(row)
		for ch in LOGO_WORDS[w]:
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var letter := Label.new()
			var settings := LabelSettings.new()
			settings.font = font
			settings.font_size = 150 if w == 0 else 230
			settings.font_color = LOGO_COLORS[index % LOGO_COLORS.size()]
			settings.outline_size = 44 if w == 0 else 60
			settings.outline_color = OUTLINE
			settings.shadow_color = Color(0.1, 0.05, 0.2, 0.55)
			settings.shadow_offset = Vector2(8, 12)
			settings.shadow_size = 8
			letter.label_settings = settings
			letter.text = ch
			letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var letter_size := letter.get_minimum_size()
			holder.custom_minimum_size = letter_size
			letter.size = letter_size
			letter.pivot_offset = letter_size / 2
			holder.add_child(letter)
			row.add_child(holder)
			_letters.append(letter)
			index += 1
	# The logo lands with a bounce.
	_logo.pivot_offset = Vector2(_logo.size.x / 2, 0)
	_logo.scale = Vector2(0.3, 0.3)
	var tween := create_tween()
	tween.tween_property(_logo, "scale", Vector2.ONE, 0.6) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The heroine stomps her feet, impatient: squash, hop, squash, with dust.
func _stomp_loop() -> void:
	var tween := create_tween().set_loops()
	_stomp = tween
	var base_scale := _heroine_scale
	for side in [-1.0, 1.0]:
		tween.tween_property(_heroine, "scale", base_scale * Vector2(1.12, 0.86), 0.1)
		tween.tween_callback(_dust.bind(side))
		tween.tween_property(_heroine, "scale", base_scale * Vector2(0.94, 1.08), 0.12)
		tween.parallel().tween_property(_heroine, "position:y", _heroine_base.y - 26.0, 0.12) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(_heroine, "scale", base_scale, 0.1)
		tween.parallel().tween_property(_heroine, "position:y", _heroine_base.y, 0.1) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(_heroine, "rotation", side * 0.06, 0.1)
	tween.tween_property(_heroine, "rotation", 0.0, 0.1)
	tween.tween_interval(0.5)


func _dust(side: float) -> void:
	if is_starting:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 10
	p.lifetime = 0.45
	p.direction = Vector2(side, -0.4)
	p.spread = 35.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 8.0
	p.scale_amount_max = 16.0
	p.color = Color(1.0, 0.95, 0.8, 0.85)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.position = _heroine_base + Vector2(side * 40.0, 0)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## The heroine's SVGs are imported at game size; re-rasterize them at the
## title screen's big scale when the SVG sources are readable (else keep the
## imported textures, just a little blurrier).
func _sharpen_heroine() -> void:
	var factor := snappedf(_heroine.scale.x, 0.5)
	if factor <= 1.0:
		return
	var sharp := hires_frames(_heroine.sprite_frames, factor)
	if sharp == null:
		return
	var anim := _heroine.animation
	_heroine.sprite_frames = sharp
	_heroine.scale /= factor
	_heroine.offset *= factor
	_heroine.animation = anim


## A copy of `frames` with every SVG frame rasterized at `factor` x, or null
## if one SVG source cannot be read (e.g. stripped from an export).
static func hires_frames(frames: SpriteFrames, factor: float) -> SpriteFrames:
	var out := SpriteFrames.new()
	out.remove_animation(&"default")
	for anim in frames.get_animation_names():
		out.add_animation(anim)
		out.set_animation_loop(anim, frames.get_animation_loop(anim))
		out.set_animation_speed(anim, frames.get_animation_speed(anim))
		for i in frames.get_frame_count(anim):
			var path := frames.get_frame_texture(anim, i).resource_path
			if not path.ends_with(".svg") or not FileAccess.file_exists(path):
				return null
			var image := Image.new()
			if image.load_svg_from_buffer(FileAccess.get_file_as_bytes(path), factor) != OK:
				return null
			out.add_frame(anim, ImageTexture.create_from_image(image), frames.get_frame_duration(anim, i))
	return out


## Soft round shadow under her feet so she stands on the grass.
func _add_shadow() -> void:
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 130.0, sin(a) * 26.0))
	shadow.polygon = pts
	shadow.color = Color(0.1, 0.2, 0.05, 0.3)
	shadow.position = _heroine_base + Vector2(0, -4)
	add_child(shadow)
	move_child(shadow, _heroine.get_index())


func _blink_prompt() -> void:
	_prompt.pivot_offset = _prompt.size / 2
	var tween := create_tween().set_loops()
	_blink = tween
	# Pulses instead of fading out: always easy to read.
	tween.tween_property(_prompt, "scale", Vector2(1.08, 1.08), 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_prompt, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	var bounce := _pad_icon.create_tween().set_loops()
	bounce.tween_property(_pad_icon, "scale", Vector2(1.15, 1.15), 0.3).set_trans(Tween.TRANS_SINE)
	bounce.tween_property(_pad_icon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_SINE)


func _play_sound(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound, 0.0)
