extends Node2D
## Cutout skeleton of a painted enemy (docs/ANIMATION_SQUELETTE.md): one
## picture cut in pieces that turn around their joints. Child of the enemy's
## AnimatedSprite2D (made by sprite_juice.gd), so it follows its position,
## flip, tint, flash and visibility. It draws walk, idle, jump and attack in
## place of the sprite; the other painted poses (dizzy, hug, cry, squashed)
## stay plain pictures. Same motions as tools/preview_enemy_rigs.py.

const Data := preload("res://scripts/enemies/rig_data.gd")

enum Mode { NONE, IDLE, WALK, JUMP, ATTACK }

## Walk cycles per second (at sprite speed_scale 1).
const WALK_RATE := 1.4
## One attack (wind up, strike, settle), seconds. Loops while he shouts.
const ATTACK_TIME := 1.1
## Jump poses, as times in 0..1 of the jump track.
const JUMP_TAKE_OFF := 0.3
const JUMP_APEX := 0.5
const JUMP_LAND := 0.68
const RISE_TIME := 0.3
const LAND_TIME := 0.35
## The root lunge is shortened in game, so the picture stays near its hitbox.
const LUNGE := 0.6

const JUMP_TIMES: Array[float] = [0.0, 0.2, 0.3, 0.5, 0.68, 0.77, 0.87, 1.0]
const ATTACK_TIMES: Array[float] = [0.0, 0.28, 0.42, 0.52, 0.6, 0.74, 0.9, 1.0]
const NEUTRAL: Array[float] = [0.0, 0.0, 0.0, 1.0, 1.0]

var character := ""
var _sprite: AnimatedSprite2D
var _size := Vector2.ZERO
var _fit := 1.0
var _parts: Array[Dictionary] = []
var _time := 0.0
var _mode := Mode.NONE
var _air := 0.0
var _landing := 0.0


## Pure: the character of a sprite, from the folder of its frames ("" = no rig).
static func character_for(frames: SpriteFrames) -> String:
	if frames == null:
		return ""
	var folder := frames.resource_path.get_base_dir().get_file()
	return folder if Data.DATA.has(folder) else ""


## Pure: the rig motion of an animation. NONE = show the painted picture.
static func mode_for(anim: StringName) -> Mode:
	match anim:
		&"idle":
			return Mode.IDLE
		&"walk", &"run", &"fly":
			return Mode.WALK
		&"jump", &"fall":
			return Mode.JUMP
		&"roar", &"bark", &"scream", &"flex", &"power", &"punch":
			return Mode.ATTACK
	return Mode.NONE


static func is_flyer(who: String) -> bool:
	return who in ["pterodactyl", "krakoukass", "owl", "bee", "bat", "songbird", "moth"]


## Pure: smooth keyframes at uneven times.
static func track(t: float, times: Array[float], values: Array) -> float:
	for i in range(1, times.size()):
		if t <= times[i]:
			var f := smoothstep(0.0, 1.0, (t - times[i - 1]) / (times[i] - times[i - 1]))
			return lerpf(values[i - 1], values[i], f)
	return values[-1]


## Pure: [degrees (clockwise), dx, dy, scale x, scale y] of one joint. `t` is
## the walk or idle phase in 0..1, or the time in the jump or attack track.
## Characters face LEFT (negative degrees = forward). `h` = picture height.
static func pose(who: String, mode: Mode, t: float, role: StringName, phase: int, h: float) -> Array[float]:
	var u := h / 400.0
	var w := t * TAU
	var crab := who.begins_with("crab")
	var flyer := is_flyer(who)
	var side := -1.0 if phase == -1 else 1.0
	var out: Array[float] = NEUTRAL.duplicate()
	match mode:
		Mode.IDLE:
			if flyer:
				return pose(who, Mode.WALK, t, role, phase, h)
			match role:
				&"body":
					out[4] = 1.0 + 0.02 * sin(w)
					out[3] = 1.0 - 0.01 * sin(w)
				&"tail", &"trunk":
					out[0] = 5.0 * sin(w - 1.0)
				&"head":
					out[0] = 2.0 * sin(w - 0.5)
				&"arm":
					out[0] = 3.0 * sin(w) * side
				&"claw":
					out[0] = 4.0 * sin(w) * side
		Mode.WALK:
			var off := PI if phase == 1 else 0.0
			if flyer:
				match role:
					&"wing":
						out[0] = side * 28.0 * sin(w)
						out[4] = 1.0 - 0.12 * maxf(0.0, cos(w))
					&"root":
						out[2] = 14.0 * u * sin(w)
					&"leg":
						out[0] = 8.0 * sin(w - 1.0)
					_:
						out[0] = 3.0 * sin(w - 0.8)
				return out
			match role:
				&"leg":
					var heavy := who in ["glacier", "ankylosaure", "nuagosaure"]
					out[0] = (7.0 if crab else (13.0 if heavy else 18.0)) * sin(w + off)
					out[2] = -(12.0 if crab else 16.0) * u * maxf(0.0, cos(w + off))
				&"body":
					out[2] = -7.0 * u * absf(sin(w))
					out[0] = 2.0 * sin(w) if crab else 0.8 * sin(2.0 * w)
				&"arm":
					out[0] = 14.0 * sin(w + off + PI)
				&"tail":
					out[0] = 10.0 * sin(w - 1.0)
				&"head":
					out[0] = 3.0 * sin(2.0 * w - 0.5)
				&"claw":
					out[0] = side * 8.0 * sin(2.0 * w)
				&"trunk":
					out[0] = 9.0 * sin(w - 0.7)
				&"ear":
					out[3] = 1.0 - 0.1 * absf(sin(w))
				&"crown":
					out[0] = 3.0 * sin(w - 1.0)
		Mode.JUMP:
			match role:
				&"root":
					# The height comes from the physics: only squash and stretch.
					var sy: float = track(t, JUMP_TIMES, [1, 0.72, 1.2, 1.02, 1.1, 0.7, 1.08, 1])
					out[4] = sy
					out[3] = 1.0 + (1.0 - sy) * 0.7
				&"body":
					out[0] = track(t, JUMP_TIMES, [0, 6, -9, -4, 3, 5, -2, 0])
				&"leg":
					out[0] = (1.0 if phase == 0 else -1.0) * track(t, JUMP_TIMES, [0, 6, -12, 24, -8, 4, 0, 0])
					out[2] = track(t, JUMP_TIMES, [0, 0, 0, -22, 0, 0, 0, 0]) * u
				&"arm":
					out[0] = (side if phase != 0 else 1.0) * track(t, JUMP_TIMES, [0, -18, 16, 30, 20, -12, 4, 0])
				&"wing", &"claw":
					out[0] = side * track(t, JUMP_TIMES, [0, -18, 20, 32, 14, -16, 4, 0])
				&"tail":
					out[0] = track(t, JUMP_TIMES, [0, -14, 10, 20, -6, -18, 8, 0])
				&"head":
					out[0] = track(t, JUMP_TIMES, [0, 9, -10, -4, 5, 11, -5, 0])
				&"trunk":
					out[0] = track(t, JUMP_TIMES, [0, -10, 14, 30, 18, -14, 6, 0])
				&"ear":
					out[0] = track(t, JUMP_TIMES, [0, -8, 10, 22, 16, -12, 4, 0])
				&"crown":
					out[2] = track(t, JUMP_TIMES, [0, 6, 4, -12, -30, 10, -4, 0]) * u
		Mode.ATTACK:
			match role:
				&"root":
					var sy: float = track(t, ATTACK_TIMES, [1, 0.86, 0.82, 1.1, 0.8, 0.98, 1.03, 1])
					if flyer:
						out[1] = track(t, ATTACK_TIMES, [0, 50, 60, -80, -120, -100, 10, 0]) * u * LUNGE
						out[2] = track(t, ATTACK_TIMES, [0, -55, -70, 40, 110, 80, -10, 0]) * u * LUNGE
					else:
						out[1] = track(t, ATTACK_TIMES, [0, 45, 55, -75, -110, -95, -15, 0]) * u * LUNGE
						out[2] = track(t, ATTACK_TIMES, [0, 0, 0, -45, 0, 0, 0, 0]) * u
						out[4] = sy
						out[3] = 1.0 + (1.0 - sy) * 0.7
				&"body":
					out[0] = 0.0 if crab else track(t, ATTACK_TIMES, [0, 11, 14, -13, -17, -12, 3, 0])
				&"leg":
					var lift: float = track(t, ATTACK_TIMES, [0, -6, -8, 26, -10, -6, 0, 0] if phase == 0 else [0, 6, 8, -18, 12, 8, 0, 0])
					out[0] = lift * (0.4 if crab else 1.0)
				&"claw":
					out[0] = -side * track(t, ATTACK_TIMES, [0, -26, -34, 20, 34, 24, -4, 0])
					out[2] = track(t, ATTACK_TIMES, [0, -16, -24, -6, 8, 4, 0, 0]) * u
				&"arm":
					var swing: float = track(t, ATTACK_TIMES, [0, -22, -28, 24, 32, 24, -4, 0])
					out[0] = swing if phase == 0 else (side if phase == -1 else 1.0) * swing * 0.75
				&"wing":
					out[0] = side * track(t, ATTACK_TIMES, [0, 34, 42, -26, -36, -24, 10, 0])
				&"head":
					out[0] = track(t, ATTACK_TIMES, [0, 12, 15, -15, -18, -11, 4, 0])
				&"tail":
					out[0] = track(t, ATTACK_TIMES, [0, -20, -26, 24, 30, 18, -8, 0])
				&"trunk":
					out[0] = track(t, ATTACK_TIMES, [0, -12, -16, 30, 36, 24, -4, 0])
				&"ear":
					out[0] = track(t, ATTACK_TIMES, [0, -12, -16, 18, 22, 12, -4, 0])
				&"crown":
					out[0] = track(t, ATTACK_TIMES, [0, 8, 10, -10, -16, -8, 4, 0])
					out[2] = track(t, ATTACK_TIMES, [0, 0, 0, -10, -22, 0, 0, 0]) * u
	return out


## Pure: scale then rotate around `pivot`, then move.
static func joint(pivot: Vector2, p: Array[float]) -> Transform2D:
	return Transform2D(deg_to_rad(p[0]), Vector2(p[3], p[4]), 0.0, pivot + Vector2(p[1], p[2])) \
		* Transform2D(0.0, -pivot)


## Builds the pieces; call before adding the node to the sprite.
func setup(sprite: AnimatedSprite2D, who: String) -> void:
	_sprite = sprite
	character = who
	name = "Rig"
	use_parent_material = true
	var data: Dictionary = Data.DATA[character]
	_size = data["size"]
	_fit = data["scale"]
	var dir := sprite.sprite_frames.resource_path.get_base_dir() + "/rig/"
	for piece: Array in data["pieces"]:
		var node := Sprite2D.new()
		node.name = String(piece[0])
		node.texture = load(dir + String(piece[0]) + ".png")
		node.centered = false
		node.use_parent_material = true
		add_child(node)
		_parts.append({"node": node, "role": piece[1], "phase": piece[2], "pivot": piece[3], "at": piece[4]})
	_time = randf()
	visible = false


## Shows the pose of the sprite's animation; false = the painted picture is shown.
func update(delta: float) -> bool:
	var mode := mode_for(_sprite.animation)
	var speed := maxf(_sprite.speed_scale, 0.1)
	if mode == Mode.WALK or mode == Mode.IDLE:
		mode = _jumping(delta, mode)
	elif mode != _mode:
		_air = 0.0
		_landing = 0.0
	if mode != _mode:
		_mode = mode
		if mode == Mode.ATTACK:
			_time = 0.0
	visible = mode != Mode.NONE
	_sprite.self_modulate.a = 0.0 if visible else 1.0
	if not visible:
		return false
	var t := 0.0
	match mode:
		Mode.IDLE:
			_time = fposmod(_time + delta * 0.6 * speed, 1.0)
			t = _time
		Mode.WALK:
			_time = fposmod(_time + delta * WALK_RATE * speed, 1.0)
			t = _time
		Mode.ATTACK:
			_time = fposmod(_time + delta * speed / ATTACK_TIME, 1.0)
			t = _time
		Mode.JUMP:
			if _landing > 0.0:
				t = lerpf(1.0, JUMP_LAND, _landing / LAND_TIME)
			else:
				t = lerpf(JUMP_TAKE_OFF, JUMP_APEX, minf(_air / RISE_TIME, 1.0))
	_apply(mode, t)
	return true


## A walker off the ground (hop, push) jumps, then squashes on landing.
func _jumping(delta: float, mode: Mode) -> Mode:
	var body := _body()
	if body == null or is_flyer(character):
		return mode
	if not body.is_on_floor():
		_air += delta
		_landing = 0.0
		return Mode.JUMP if _air > 0.08 else mode
	if _air > 0.08:
		_landing = LAND_TIME
	_air = 0.0
	_landing = maxf(_landing - delta, 0.0)
	return Mode.JUMP if _landing > 0.0 else mode


func _body() -> CharacterBody2D:
	var node: Node = _sprite.get_parent()
	while node != null:
		if node is CharacterBody2D:
			return node as CharacterBody2D
		node = node.get_parent()
	return null


func _apply(mode: Mode, t: float) -> void:
	var h := _size.y
	position = _sprite.offset
	scale = Vector2(-_fit if _sprite.flip_h else _fit, _fit)
	var to_local := Transform2D(0.0, -_size / 2.0)
	var root := to_local * joint(Vector2(_size.x / 2.0, h), pose(character, mode, t, &"root", 0, h))
	var torso := root * joint(Vector2(_size.x / 2.0, h * 0.82), pose(character, mode, t, &"body", 0, h))
	for part in _parts:
		var role: StringName = part["role"]
		var xf := torso
		if role == &"leg":
			xf = root
		if role != &"body":
			xf = xf * joint(part["pivot"], pose(character, mode, t, role, part["phase"], h))
		(part["node"] as Sprite2D).transform = xf * Transform2D(0.0, part["at"])
