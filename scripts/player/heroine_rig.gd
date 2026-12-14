class_name HeroineRig
extends Node2D
## Cutout animation of the heroine (child of the player's "Visual", next to its
## AnimatedSprite2D). Every pose is made from the SAME painted picture, cut in
## pieces (assets/ai/heroine/rig/: cape, legs, body, head) that turn around
## their joints, so she never changes from one frame to the next. The
## AnimatedSprite2D stays as the source of truth (animation name, flip_h) and
## is hidden. Poses blend smoothly into each other: no jump between pictures.
## Hats and crowns are worn on `hat_anchor`, which follows her head.

const RIG_DIR := "res://assets/ai/heroine/rig/"
## Size of the painted picture the pieces were cut from (idle.png), in px.
const BASE_SIZE := Vector2(370, 523)
## piece -> [top-left in the picture, joint (pivot) in the picture]
const PIECES := {
	&"cape": [Vector2(32, 180), Vector2(178, 188)],
	&"leg_back": [Vector2(186, 412), Vector2(200, 420)],
	&"leg_front": [Vector2(115, 412), Vector2(149, 420)],
	&"body": [Vector2(100, 181), Vector2(176, 425)],
	&"head": [Vector2(58, 11), Vector2(178, 182)],
}
## Top of the head (where a hat sits) and the mouth, in the picture.
const HAT_POINT := Vector2(172, 36)
const MOUTH_POINT := Vector2(200, 149)
## Hats are drawn for a smaller heroine: shrink them a little.
const HAT_SCALE := 0.8
## Steps per second while running (at speed_scale 1).
const RUN_RATE := 2.4
## How fast a pose blends into the next one (1/s).
const BLEND_SPEED := 16.0
const KEYS: Array[StringName] = [
	&"bob_x", &"bob_y", &"body", &"breath", &"head", &"leg_f", &"leg_b",
	&"cape", &"cape_sy", &"mouth",
]

var hat_anchor: Node2D
var _sprite: AnimatedSprite2D
var _s := 0.29 ## picture -> Visual scale (the AnimatedSprite2D's)
var _origin := Vector2.ZERO ## top-left of the picture, in Visual space
var _time := 0.0
var _now := rest_pose()
var _body: Node2D
var _cape_holder: Node2D
var _cape: Node2D
var _head: Node2D
var _leg_f: Node2D
var _leg_b: Node2D
var _mouth: Node2D


## Pure: the neutral pose (all joints straight).
static func rest_pose() -> Dictionary:
	return {
		&"bob_x": 0.0, &"bob_y": 0.0, &"body": 0.0, &"breath": 1.0, &"head": 0.0,
		&"leg_f": 0.0, &"leg_b": 0.0, &"cape": 0.0, &"cape_sy": 1.0, &"mouth": 0.0,
	}


## Pure: the pose of animation `anim` at time `t` (s), facing right. Angles in
## radians (positive = clockwise): legs forward are negative, leaning forward
## and the cape trailing behind are positive. bob_* in Visual pixels.
static func pose_for(anim: StringName, t: float) -> Dictionary:
	var p := rest_pose()
	match anim:
		&"idle":
			p[&"breath"] = 1.0 + 0.012 * sin(t * TAU * 0.5)
			p[&"head"] = 0.035 * sin(t * TAU * 0.3)
			p[&"cape"] = 0.04 * sin(t * TAU * 0.45 + 1.0)
		&"run":
			var phase := t * TAU * RUN_RATE
			p[&"leg_f"] = 0.42 * sin(phase)
			p[&"leg_b"] = -0.42 * sin(phase)
			p[&"bob_y"] = -absf(cos(phase)) * 5.0
			p[&"body"] = 0.10 + 0.02 * sin(phase * 2.0)
			p[&"breath"] = 1.0 + 0.02 * cos(phase * 2.0)
			p[&"head"] = -0.05 + 0.04 * cos(phase * 2.0)
			p[&"cape"] = 0.32 + 0.07 * sin(phase * 2.0 + 1.0)
		&"jump":
			p[&"leg_f"] = -0.35
			p[&"leg_b"] = 0.15
			p[&"body"] = 0.04
			p[&"breath"] = 1.04
			p[&"head"] = -0.06
			p[&"cape"] = 0.18 + 0.05 * sin(t * TAU * 3.0)
		&"fall":
			p[&"leg_f"] = -0.15
			p[&"leg_b"] = 0.35
			p[&"head"] = 0.05
			p[&"cape"] = 0.25 + 0.06 * sin(t * TAU * 4.0)
			p[&"cape_sy"] = 0.82
		&"power":
			p[&"bob_x"] = sin(t * 73.0) * 2.0
			p[&"bob_y"] = sin(t * 57.0) * 1.5
			p[&"body"] = -0.08
			p[&"breath"] = 1.05
			p[&"head"] = -0.16
			p[&"leg_f"] = -0.22
			p[&"leg_b"] = 0.22
			p[&"cape"] = 0.45 + 0.1 * sin(t * TAU * 6.0)
			p[&"mouth"] = 1.0
		&"hurt":
			p[&"bob_x"] = -3.0
			p[&"body"] = -0.18
			p[&"breath"] = 0.96
			p[&"head"] = -0.2
			p[&"leg_f"] = -0.25
			p[&"leg_b"] = 0.05
			p[&"cape"] = -0.15
			p[&"mouth"] = 0.6
	return p


## Pure: `from` moved toward `to` by `w` (0..1), key by key.
static func blend(from: Dictionary, to: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k: StringName in KEYS:
		out[k] = lerpf(from[k], to[k], w)
	return out


func _ready() -> void:
	_sprite = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _sprite != null:
		_s = _sprite.scale.y
		_origin = _sprite.position + (_sprite.offset - BASE_SIZE / 2.0) * _s
		_sprite.visible = false
	_build()
	_apply(_now)


## Picture point -> Visual point.
func _at(p: Vector2) -> Vector2:
	return _origin + p * _s


func _joint(piece: StringName, parent: Node2D, parent_pivot: Vector2) -> Node2D:
	var info: Array = PIECES[piece]
	var joint := Node2D.new()
	joint.name = String(piece).to_pascal_case()
	joint.use_parent_material = true
	joint.position = (info[1] - parent_pivot) * _s
	var spr := Sprite2D.new()
	spr.texture = load(RIG_DIR + String(piece) + ".png")
	spr.centered = false
	spr.scale = Vector2(_s, _s)
	spr.position = (info[0] - info[1]) * _s
	spr.use_parent_material = true
	joint.add_child(spr)
	parent.add_child(joint)
	return joint


func _build() -> void:
	# Drawing order: cape, back leg, front leg, body, head. The cape follows the
	# body but must be drawn behind the legs, so it hangs from its own holder.
	var hip: Vector2 = PIECES[&"body"][1]
	var root := Vector2.ZERO - _origin / _s # picture point at the Visual origin
	_cape_holder = Node2D.new()
	_cape_holder.name = "CapeHolder"
	_cape_holder.use_parent_material = true
	add_child(_cape_holder)
	_cape = _joint(&"cape", _cape_holder, hip)
	_leg_b = _joint(&"leg_back", self, root)
	_leg_f = _joint(&"leg_front", self, root)
	_body = Node2D.new()
	_body.name = "Body"
	_body.use_parent_material = true
	_body.position = (hip - root) * _s
	add_child(_body)
	_joint(&"body", _body, hip)
	_head = _joint(&"head", _body, hip)
	var neck: Vector2 = PIECES[&"head"][1]
	_mouth = HeroineMouth.new()
	_mouth.name = "Mouth"
	_mouth.position = (MOUTH_POINT - neck) * _s
	_mouth.scale = Vector2(_s, _s)
	_head.add_child(_mouth)
	hat_anchor = Node2D.new()
	hat_anchor.name = "HatAnchor"
	hat_anchor.position = (HAT_POINT - neck) * _s
	hat_anchor.scale = Vector2(HAT_SCALE, HAT_SCALE)
	_head.add_child(hat_anchor)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_time += delta * maxf(_sprite.speed_scale, 0.1)
	scale.x = -1.0 if _sprite.flip_h else 1.0
	var target := pose_for(_sprite.animation, _time)
	_now = blend(_now, target, 1.0 - exp(-BLEND_SPEED * delta))
	_apply(_now)


func _apply(p: Dictionary) -> void:
	position = Vector2(p[&"bob_x"], p[&"bob_y"])
	_body.rotation = p[&"body"]
	_body.scale = Vector2(2.0 - p[&"breath"], p[&"breath"])
	_cape_holder.transform = _body.transform
	_cape.rotation = p[&"cape"]
	_cape.scale = Vector2(1.0, p[&"cape_sy"])
	_head.rotation = p[&"head"]
	_leg_f.rotation = p[&"leg_f"]
	_leg_b.rotation = p[&"leg_b"]
	_mouth.open = p[&"mouth"]


## Open mouth drawn over the painted one when she shouts (in picture pixels).
class HeroineMouth:
	extends Node2D

	var open := 0.0:
		set(v):
			if not is_equal_approx(v, open):
				open = v
				queue_redraw()

	func _draw() -> void:
		if open < 0.05:
			return
		var size := Vector2(12.0, 15.0) * open
		draw_set_transform(Vector2.ZERO, 0.0, size / size.x)
		draw_circle(Vector2.ZERO, size.x, Color("#5a1020"))
		draw_circle(Vector2(0, size.x * 0.45), size.x * 0.55, Color("#e8606e"))
		draw_arc(Vector2.ZERO, size.x, 0.0, TAU, 24, Color("#2a0a0a"), 2.5)
