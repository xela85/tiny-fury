extends Area2D
## Rising wind current, world 5's signature mechanic (docs/LEVEL_DESIGN.md).
## Inside the column the heroine floats up (up to UP_SPEED) and hovers at the
## top; her sideways speed is capped so a child who just holds right still
## rises before drifting out of it. Leaving it, she floats down gently for a
## moment. Falling into a current from above catches her: very forgiving.
## Origin at the TOP-LEFT of the column. Drawn in code (soft streaks).

## Column size (px). The top edge is where she hovers.
@export var size := Vector2(256, 448)
## A faint current (secret): drawn very lightly.
@export var faint := false

const Player := preload("res://scripts/player/player.gd")
const WIND_SOUND := preload("res://assets/audio/sfx/wind.wav")
const WindShader := preload("res://scripts/fx/wind.gdshader")

## Top speed of the lift (px/s, upwards).
const UP_SPEED := 520.0
## How fast her vertical speed reaches the lift speed (px/s²).
const LIFT_ACCEL := 2600.0
## Below the top, the lift fades in over this many px: she hovers smoothly.
const FADE := 128.0
## Sideways speed cap inside the current (px/s).
const MAX_DRIFT := 150.0
## After leaving the current she floats down this slowly for FLOAT_TIME s.
const FLOAT_FALL := 260.0
const FLOAT_TIME := 0.6
const STREAK_COLOR := Color(1, 1, 1, 0.95)
const STREAK_SHADOW := Color("#6fa8e8")
const COLUMN_COLOR := Color("#dff3ff")

var rider: CharacterBody2D = null
var _float_left := 0.0
var _time := 0.0
var _sound: AudioStreamPlayer


## Pure: her new vertical speed after `delta` s in the current, `depth` px
## below its top (her body centre). The player script adds gravity right
## after, so it is cancelled here.
static func lift_velocity(vy: float, depth: float, delta: float) -> float:
	var target := -UP_SPEED * clampf(depth / FADE, 0.0, 1.0)
	return move_toward(vy, target, LIFT_ACCEL * delta) - Player.GRAVITY * delta


## Pure: sideways speed inside the current.
static func drift_velocity(vx: float) -> float:
	return clampf(vx, -MAX_DRIFT, MAX_DRIFT)


## Pure: falling speed just after leaving the current (gentle float).
static func float_velocity(vy: float) -> float:
	return minf(vy, FLOAT_FALL)


func _ready() -> void:
	add_to_group(&"updrafts")
	monitorable = false
	collision_mask = 0xFFFFFFFF
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = size / 2.0
	add_child(collision)
	# Fresh copy of the screen under the zone, so the wind bends what is drawn now.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	copy.rect = Rect2(Vector2.ZERO, size)
	copy.show_behind_parent = true
	add_child(copy)
	var wind := ColorRect.new()
	wind.name = "Wind"
	wind.size = size
	wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = WindShader
	mat.set_shader_parameter(&"rect_size", size)
	mat.set_shader_parameter(&"dir", Vector2.UP)
	mat.set_shader_parameter(&"power", 0.35 if faint else 1.0)
	wind.material = mat
	add_child(wind)
	var streaks := CPUParticles2D.new()
	streaks.name = "Streaks"
	streaks.amount = int(clampf(size.x * size.y / 6000.0, 8, 60))
	streaks.lifetime = size.y / 420.0
	streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	streaks.emission_rect_extents = Vector2(size.x / 2.0 - 12.0, 8.0)
	streaks.position = Vector2(size.x / 2.0, size.y)
	streaks.direction = Vector2.UP
	streaks.spread = 4.0
	streaks.gravity = Vector2.ZERO
	streaks.initial_velocity_min = 360.0
	streaks.initial_velocity_max = 480.0
	streaks.scale_amount_min = 5.0
	streaks.scale_amount_max = 9.0
	streaks.color = Color(1, 1, 1, 0.3 if faint else 0.85)
	streaks.preprocess = streaks.lifetime
	add_child(streaks)
	_sound = AudioStreamPlayer.new()
	_sound.stream = WIND_SOUND
	_sound.bus = &"SFX"
	_sound.volume_db = -6.0
	add_child(_sound)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := _player_inside()
	if player != null:
		if rider == null:
			rider = player
			_on_enter(player)
		_float_left = FLOAT_TIME
		var depth := player.global_position.y - global_position.y
		player.velocity.y = lift_velocity(player.velocity.y, depth, delta)
		player.velocity.x = drift_velocity(player.velocity.x)
		return
	if rider != null and is_instance_valid(rider) and _float_left > 0.0:
		_float_left -= delta
		if rider.is_on_floor() or _hanging(rider):
			_float_left = 0.0
		else:
			rider.velocity.y = float_velocity(rider.velocity.y)
	if _float_left <= 0.0:
		rider = null


func _player_inside() -> CharacterBody2D:
	for body in get_overlapping_bodies():
		if body.is_in_group(&"player") and body is CharacterBody2D:
			var p := body as CharacterBody2D
			if _hanging(p) or (p.has_method(&"is_respawning") and p.call(&"is_respawning")):
				return null
			return p
	return null


static func _hanging(p: Node) -> bool:
	return is_instance_valid(p.get(&"hanging_on"))


func _on_enter(player: CharacterBody2D) -> void:
	Fx.sparkle(player.global_position + Vector2(0, 50), Color("#e8f6ff"), 10)
	if not _sound.playing:
		_sound.pitch_scale = randf_range(0.9, 1.1)
		_sound.play()


func _draw() -> void:
	var a := 0.10 if faint else 0.30
	# Soft column, brighter towards the bottom (where the wind comes from),
	# fading out at the very top.
	var bands := 8
	for i in bands:
		var y := size.y * i / bands
		var alpha := a * (0.25 + 0.75 * float(i + 1) / bands) * (0.4 if i == 0 else 1.0)
		var col := COLUMN_COLOR
		col.a = alpha
		draw_rect(Rect2(8, y, size.x - 16, size.y / bands), col)
	# Wavy streaks rising, with a blue shadow so they show on a pale sky.
	var lines := maxi(2, int(size.x / 56.0))
	var strength := 0.35 if faint else 1.0
	for i in lines:
		var x := (i + 0.5) * size.x / lines
		for wave in 2:
			var t := fposmod(_time * 0.9 + i * 0.37 + wave * 0.5, 1.0)
			var y0 := size.y * (1.0 - t)
			var y1 := maxf(0.0, y0 - 120.0)
			var fade := sin(PI * t) * strength
			var points := PackedVector2Array()
			for k in 8:
				var y := lerpf(y0, y1, k / 7.0)
				points.append(Vector2(x + 9.0 * sin(y * 0.04 + _time * 4.0 + i), y))
			var shadow := STREAK_SHADOW
			shadow.a = 0.55 * fade
			var light := STREAK_COLOR
			light.a *= fade
			draw_polyline(points, shadow, 9.0, true)
			draw_polyline(points, light, 5.0, true)
			# An arrow head on top: "this way, up!".
			var tip := points[points.size() - 1]
			draw_polyline(PackedVector2Array([tip + Vector2(-14, 14), tip, tip + Vector2(14, 14)]), light, 5.0, true)
