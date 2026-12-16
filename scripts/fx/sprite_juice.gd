extends Node2D
## Procedural animation for the AI-painted characters (scene: a child of
## "Visual", next to its AnimatedSprite2D). The painted sprites have only one
## or two pictures per animation, so the motion comes from here: a bob and
## squash when walking, breathing when idle, wing flaps, a shake when roaring,
## stars circling a dizzy head, hearts floating up from a happy boss.
## It only moves the sprite (position, rotation, scale around its feet), never
## "Visual", which the gameplay scripts squash and wobble themselves.
## Enemies with a cutout skeleton (enemy_rig.gd) get it from here: it then
## moves their pieces, and this node only adds the pop, stars and hearts.

const EnemyRig := preload("res://scripts/fx/enemy_rig.gd")

## Which motion an animation gets.
enum Motion { NONE, IDLE, WALK, FLY, SHOUT, DIZZY, HAPPY, JUMP }

## Strength of the whole effect (0 = off).
@export var amount := 1.0
## Walk cycles per second (at sprite speed_scale 1).
@export var walk_rate := 2.2

var _sprite: AnimatedSprite2D
var _rig: EnemyRig
var _base_scale := Vector2.ONE
var _base_position := Vector2.ZERO
var _time := 0.0
var _motion := Motion.NONE
var _anim := &""
## 1 right after the picture changes, then fades: a small squash "pop" that
## hides the switch from one painted pose to the next.
var _pop := 0.0


## Pure: the motion of an animation, from its name.
static func motion_for(anim: StringName) -> Motion:
	match anim:
		&"idle", &"sleep":
			return Motion.IDLE
		&"walk", &"run":
			return Motion.WALK
		&"fly":
			return Motion.FLY
		&"roar", &"bark", &"scream", &"flex", &"power", &"cry", &"punch":
			return Motion.SHOUT
		&"dizzy", &"hurt":
			return Motion.DIZZY
		&"hug", &"chew", &"happy":
			return Motion.HAPPY
		&"jump", &"fall":
			return Motion.JUMP
	return Motion.NONE


## Pure: [offset (px, unscaled), rotation (rad), scale factor] of the sprite
## for a motion at time `t` (s). Scale keeps the area roughly constant.
static func pose(motion: Motion, t: float, rate: float) -> Array:
	match motion:
		Motion.IDLE:
			var s := sin(t * TAU * 0.6) * 0.025
			return [Vector2.ZERO, 0.0, Vector2(1.0 - s * 0.5, 1.0 + s)]
		Motion.WALK:
			var phase := t * TAU * rate
			var bounce := absf(sin(phase))
			var s := (bounce - 0.5) * 0.08
			return [Vector2(0.0, -bounce * 6.0), sin(phase) * 0.05, Vector2(1.0 - s * 0.5, 1.0 + s)]
		Motion.FLY:
			var flap := sin(t * TAU * 2.5)
			return [Vector2(0.0, sin(t * TAU * 1.25) * 6.0), flap * 0.04, Vector2(1.0 + flap * 0.04, 1.0 - flap * 0.1)]
		Motion.SHOUT:
			var shake := Vector2(sin(t * 71.0), sin(t * 53.0)) * 3.0
			var p := 1.0 + absf(sin(t * TAU * 3.0)) * 0.05
			return [shake, 0.0, Vector2(p, p)]
		Motion.DIZZY:
			return [Vector2(sin(t * TAU * 0.8) * 6.0, 0.0), sin(t * TAU * 0.8) * 0.12, Vector2.ONE]
		Motion.HAPPY:
			var s := absf(sin(t * TAU * 1.2)) * 0.05
			return [Vector2(0.0, -s * 60.0), sin(t * TAU * 0.6) * 0.06, Vector2(1.0 - s * 0.5, 1.0 + s)]
		Motion.JUMP:
			return [Vector2.ZERO, 0.0, Vector2(0.95, 1.06)]
	return [Vector2.ZERO, 0.0, Vector2.ONE]


## Pure: scale of the change "pop" (squashed wide, then back to 1).
static func pop_scale(pop: float) -> Vector2:
	var s := sin(pop * PI) * 0.08
	return Vector2(1.0 + s, 1.0 - s)


func _ready() -> void:
	_sprite = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _sprite == null:
		set_process(false)
		return
	_base_scale = _sprite.scale
	_base_position = _sprite.position
	# Each enemy starts at its own point in the cycle.
	_time = randf() * 10.0
	var character := EnemyRig.character_for(_sprite.sprite_frames)
	if character != "":
		_rig = EnemyRig.new()
		_rig.setup(_sprite, character)
		_sprite.add_child(_rig)


func _process(delta: float) -> void:
	if _sprite.animation != _anim:
		if _anim != &"":
			_pop = 1.0
		_anim = _sprite.animation
	_pop = maxf(_pop - delta * 5.0, 0.0)
	var motion := motion_for(_sprite.animation)
	if motion != _motion:
		_motion = motion
		queue_redraw()
	_time += delta * maxf(_sprite.speed_scale, 0.1)
	var rigged := _rig != null and _rig.update(delta)
	var p := pose(Motion.NONE if rigged else _motion, _time, walk_rate)
	var k := amount
	_sprite.position = _base_position + (p[0] as Vector2) * k
	_sprite.rotation = (p[1] as float) * k
	_sprite.scale = _base_scale * Vector2.ONE.lerp(p[2] as Vector2, k) * pop_scale(_pop)
	if _motion == Motion.DIZZY or _motion == Motion.HAPPY:
		queue_redraw()


## Top of the picture, in this node's space (sprites are drawn feet or centre
## on the origin, see each scene's offset).
func _head_y() -> float:
	var tex := _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	if tex == null:
		return -100.0
	return _base_position.y + (_sprite.offset.y - tex.get_height() / 2.0) * _base_scale.y


func _draw() -> void:
	if _sprite == null or amount <= 0.0:
		return
	var top := _head_y()
	if _motion == Motion.DIZZY:
		for i in 3:
			var a := _time * 4.0 + i * TAU / 3.0
			var c := Vector2(cos(a) * 34.0, top + 6.0 + sin(a) * 9.0)
			_star(c, 9.0 + 2.0 * sin(a), Color(1.0, 0.85, 0.2))
	elif _motion == Motion.HAPPY:
		for i in 3:
			var life := fmod(_time * 0.6 + i / 3.0, 1.0)
			var c := Vector2((i - 1) * 28.0 + sin(life * TAU) * 6.0, top - life * 50.0)
			_heart(c, 9.0, Color(1.0, 0.45, 0.65, 1.0 - life))


func _star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.35, 0.2, 0.05), 1.5, true)


func _heart(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := i * TAU / 24.0
		pts.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
	draw_colored_polygon(pts, color)
