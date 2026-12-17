extends Node
## Fx autoload: reusable "juice" for the whole game.
## Gameplay code calls `Fx.shake(...)`, `Fx.confetti(...)`, etc. and never
## builds particles or tweens for these effects itself.
## Every node spawned here frees itself once its effect is over.

const FLASH_SHADER := preload("res://scripts/fx/flash.gdshader")

const SHAKE_MIN := 4.0
const SHAKE_MAX := 30.0
const HITSTOP_MIN := 0.04
const HITSTOP_MAX := 0.12
const FLASH_DURATION := 0.1
const CONFETTI_MAX := 200
const CONFETTI_LIFETIME := 1.4
const CONFETTI_COLORS: Array[Color] = [
	Color("#ff3b3b"), # red
	Color("#ffd93b"), # yellow
	Color("#3b8bff"), # blue
	Color("#3bd16f"), # green
	Color("#ff6fd8"), # pink
]
const SPARKLE_LIFETIME := 0.5
const POP_TEXT_RISE := 90.0
const POP_TEXT_DURATION := 0.8

var _shake_strength := 0.0
var _shake_duration := 0.0
var _shake_time_left := 0.0
var _shake_offset := Vector2.ZERO
var _shake_camera: Camera2D

var _hitstop_active := false
var _hitstop_end_usec := 0
## Tests run with `--fixed-fps 60` (faster than real time): the hitstop clock then
## counts frames (1/60 s each) instead of wall-clock time. Set by tests/run_tests.gd.
var frame_clock := false
var _frame_clock_usec := 0
## Quasi gel, pas 0 : avec un delta nul, Godot calcule la vitesse d'une
## plateforme mobile (nuage, radeau) en divisant par 0 → position NaN pour la
## joueuse qui est dessus (bot Nuages, tour 8).
const HITSTOP_TIME_SCALE := 0.0001
var _time_scale_before_hitstop := 1.0

var _slowmo_tween: Tween
var _confetti_texture: Texture2D


func _ready() -> void:
	# Keep running while the game is paused or frozen by a hitstop.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if frame_clock:
		_frame_clock_usec += 16_667
	_update_hitstop(_now_usec())
	_update_shake(delta)


# --- Screen shake -----------------------------------------------------------

## Shakes the active Camera2D. Strength is in pixels (clamped to 4..30) and
## decays to zero over `duration` seconds. A weaker shake never cancels a
## stronger one that is still running.
func shake(strength: float, duration: float) -> void:
	if duration <= 0.0:
		return
	strength = clamp_shake_strength(strength)
	var current := shake_amplitude(_shake_strength, _shake_time_left, _shake_duration)
	if strength >= current:
		_shake_strength = strength
		_shake_duration = duration
		_shake_time_left = duration


func is_shaking() -> bool:
	return _shake_time_left > 0.0


## Pure: clamp a requested shake to the allowed range (in pixels).
static func clamp_shake_strength(strength: float) -> float:
	return clampf(strength, SHAKE_MIN, SHAKE_MAX)


## Pure: shake amplitude in pixels with `time_left` of `duration` remaining.
## Quadratic decay: strong at first, then settles smoothly to 0.
static func shake_amplitude(strength: float, time_left: float, duration: float) -> float:
	if duration <= 0.0 or time_left <= 0.0:
		return 0.0
	var t := clampf(time_left / duration, 0.0, 1.0)
	return strength * t * t


func _update_shake(delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d() if is_inside_tree() else null
	# Remove last frame's offset so other code can own camera.offset too.
	if is_instance_valid(_shake_camera):
		_shake_camera.offset -= _shake_offset
	_shake_offset = Vector2.ZERO
	_shake_camera = null
	if _shake_time_left <= 0.0:
		return
	_shake_time_left = maxf(_shake_time_left - delta, 0.0)
	if cam == null:
		return
	var amp := shake_amplitude(_shake_strength, _shake_time_left, _shake_duration)
	_shake_offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	cam.offset += _shake_offset
	_shake_camera = cam


# --- Hitstop ----------------------------------------------------------------

## Freezes the game for 40..120 ms (quasi gel : Engine.time_scale = HITSTOP_TIME_SCALE). Calling it again
## while frozen extends the freeze; the original time scale is always restored.
func hitstop(duration: float) -> void:
	duration = clamp_hitstop(duration)
	var end := _now_usec() + int(duration * 1_000_000.0)
	if not _hitstop_active:
		_hitstop_active = true
		_time_scale_before_hitstop = Engine.time_scale
		_hitstop_end_usec = end
	else:
		_hitstop_end_usec = maxi(_hitstop_end_usec, end)
	Engine.time_scale = HITSTOP_TIME_SCALE


## Ralenti de victoire : Engine.time_scale = `scale` pendant `duration` s
## (temps réel), puis retour progressif à la normale. Ignoré pendant un hitstop.
func slowmo(scale: float, duration: float) -> void:
	if _slowmo_tween != null and _slowmo_tween.is_valid():
		_slowmo_tween.kill()
	if not _hitstop_active:
		Engine.time_scale = clampf(scale, 0.1, 1.0)
	_slowmo_tween = create_tween().set_ignore_time_scale(true)
	_slowmo_tween.tween_interval(duration)
	_slowmo_tween.tween_method(_set_slowmo, clampf(scale, 0.1, 1.0), 1.0, 0.35)


func _set_slowmo(value: float) -> void:
	if _hitstop_active:
		_time_scale_before_hitstop = value
	else:
		Engine.time_scale = value


func _now_usec() -> int:
	return _frame_clock_usec if frame_clock else Time.get_ticks_usec()


func is_hitstop_active() -> bool:
	return _hitstop_active


## Pure: clamp a requested hitstop to the allowed range (in seconds).
static func clamp_hitstop(duration: float) -> float:
	return clampf(duration, HITSTOP_MIN, HITSTOP_MAX)


## Uses real time (not scaled delta, which is 0 while frozen).
func _update_hitstop(now_usec: int) -> void:
	if _hitstop_active and now_usec >= _hitstop_end_usec:
		_hitstop_active = false
		Engine.time_scale = _time_scale_before_hitstop


func _exit_tree() -> void:
	Engine.time_scale = 1.0 if _slowmo_tween != null and _slowmo_tween.is_valid() else Engine.time_scale
	if _hitstop_active:
		_hitstop_active = false
		Engine.time_scale = _time_scale_before_hitstop


# --- Confetti ---------------------------------------------------------------

## Multicolour confetti burst with gravity and spin. Frees itself.
func confetti(position: Vector2, amount := 40) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Confetti"
	p.z_index = 50
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = clampi(amount, 1, CONFETTI_MAX)
	p.lifetime = CONFETTI_LIFETIME
	p.texture = _get_confetti_texture()
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 350.0
	p.initial_velocity_max = 750.0
	p.gravity = Vector2(0, 1100)
	p.damping_min = 40.0
	p.damping_max = 90.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.color_initial_ramp = _confetti_gradient()
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	_fx_parent().add_child(p)
	p.global_position = position
	p.emitting = true
	_free_after(p, CONFETTI_LIFETIME + 0.1)
	return p


## Each particle picks one of the five colours at random (constant gradient).
static func _confetti_gradient() -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in CONFETTI_COLORS.size():
		offsets.append(float(i) / CONFETTI_COLORS.size())
		colors.append(CONFETTI_COLORS[i])
	g.offsets = offsets
	g.colors = colors
	return g


## A small white rectangle (paper strip) tinted per particle.
func _get_confetti_texture() -> Texture2D:
	if _confetti_texture == null:
		var img := Image.create(14, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_confetti_texture = ImageTexture.create_from_image(img)
	return _confetti_texture


# --- Flash ------------------------------------------------------------------

## Flashes `node` white for 0.1 s with a canvas_item shader, then restores
## its original material.
func flash(node: CanvasItem, color := Color.WHITE) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var mat: ShaderMaterial
	if node.has_meta(&"fx_flash_material"):
		mat = node.get_meta(&"fx_flash_material")
	else:
		mat = ShaderMaterial.new()
		mat.shader = FLASH_SHADER
		node.set_meta(&"fx_flash_material", mat)
		node.set_meta(&"fx_previous_material", node.material)
		node.material = mat
	mat.set_shader_parameter(&"flash_color", color)
	mat.set_shader_parameter(&"flash", 1.0)
	if node.has_meta(&"fx_flash_tween"):
		var old: Tween = node.get_meta(&"fx_flash_tween")
		if old != null and old.is_valid():
			old.kill()
	var tween := node.create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(mat, "shader_parameter/flash", 0.0, FLASH_DURATION)
	tween.tween_callback(_end_flash.bind(node))
	node.set_meta(&"fx_flash_tween", tween)


func _end_flash(node: CanvasItem) -> void:
	if not is_instance_valid(node):
		return
	node.material = node.get_meta(&"fx_previous_material", null)
	node.remove_meta(&"fx_flash_material")
	node.remove_meta(&"fx_previous_material")
	node.remove_meta(&"fx_flash_tween")


# --- Pop text ---------------------------------------------------------------

## Pure: the game shows no words (she is 6 and does not read): only digits
## and signs such as "+5" or "!" stay as text.
static func is_wordless(text: String) -> bool:
	for c in text:
		if c.to_lower() != c.to_upper():
			return false
	return true


## Small cartoon pop that rises and fades out. Digits and signs ("+1", "!")
## are drawn as text; anything with letters becomes a wordless comic burst
## (a spiky star in `color`), so no word ever shows in the game.
func pop_text(position: Vector2, text: String, color := Color("#ffd93b")) -> Node2D:
	var root := Node2D.new()
	root.name = "PopText"
	root.z_index = 60
	if not is_wordless(text):
		root.add_child(_burst(color))
		return _launch_pop(root, position)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 44)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color("#2b1a4a"))
	label.add_theme_constant_override(&"outline_size", 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(240, 64)
	label.position = -label.size / 2
	root.add_child(label)
	return _launch_pop(root, position)


## A spiky comic burst (the picture that replaces words).
func _burst(color: Color) -> Polygon2D:
	var pts := PackedVector2Array()
	for k in 16:
		var r := 46.0 if k % 2 == 0 else 22.0
		var a := TAU * k / 16.0 - PI / 2.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	var burst := Polygon2D.new()
	burst.name = "Burst"
	burst.polygon = pts
	burst.color = color
	var outline := Line2D.new()
	var closed := pts.duplicate()
	closed.append(pts[0])
	outline.points = closed
	outline.width = 6.0
	outline.default_color = Color("#2b1a4a")
	burst.add_child(outline)
	return burst


func _launch_pop(root: Node2D, position: Vector2) -> Node2D:
	root.scale = Vector2(0.3, 0.3)
	_fx_parent().add_child(root)
	root.global_position = position

	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "position:y", root.position.y - POP_TEXT_RISE, POP_TEXT_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "modulate:a", 0.0, POP_TEXT_DURATION * 0.4) \
		.set_delay(POP_TEXT_DURATION * 0.6)
	tween.chain().tween_callback(root.queue_free)
	root.set_meta(&"fx_tween", tween)
	return root


# --- Sparkle ----------------------------------------------------------------

## Small burst of glittering sparks (pickups). Frees itself.
func sparkle(position: Vector2, color := Color("#fff27a"), amount := 18) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Sparkle"
	p.z_index = 50
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = clampi(amount, 1, CONFETTI_MAX)
	p.lifetime = SPARKLE_LIFETIME
	p.texture = _get_confetti_texture()
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 160.0
	p.initial_velocity_max = 340.0
	p.gravity = Vector2.ZERO
	p.damping_min = 300.0
	p.damping_max = 500.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, color, Color(color, 0.0)])
	p.color_ramp = fade
	_fx_parent().add_child(p)
	p.global_position = position
	p.emitting = true
	_free_after(p, SPARKLE_LIFETIME + 0.1)
	return p


# --- Helpers ----------------------------------------------------------------

## Effects live in the current level so they are cleaned up with it.
func _fx_parent() -> Node:
	if is_inside_tree() and get_tree().current_scene != null:
		return get_tree().current_scene
	return self


func _free_after(node: Node, seconds: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)
	node.set_meta(&"fx_tween", tween)
