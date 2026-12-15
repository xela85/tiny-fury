class_name HeroineRig
extends Node2D
## Cutout animation of the heroine (child of the player's "Visual", next to its
## AnimatedSprite2D). Two painted pictures are cut in pieces that turn around
## their joints: one seen from the FRONT (idle, shout, hurt; rig/) and one in
## PROFILE (run, jump, fall; rig_side/). Within a view every pose is the same
## drawing, poses blend smoothly, and going from one view to the other is a
## quick turn (she squeezes to a line and opens up in the new view).
## The AnimatedSprite2D stays as the source of truth (animation name, flip_h)
## and is hidden. Hats and crowns are worn on `hat_anchor`, on her head.

enum View { FRONT, SIDE }

## Size of the painted pictures the pieces were cut from, in px.
const BASE_SIZE := Vector2(370, 523)
const DIRS := ["res://assets/ai/heroine/rig/", "res://assets/ai/heroine/rig_side/"]
## Per view, back to front: piece -> [top-left in the picture, joint, parent].
## Parent "body" pieces lean and breathe with the body; the cape hangs from
## the body but is drawn behind the legs.
const PIECES := [
	{
		&"cape": [Vector2(32, 180), Vector2(178, 188), &"body"],
		&"leg_back": [Vector2(186, 412), Vector2(200, 420), &"root"],
		&"leg_front": [Vector2(115, 412), Vector2(149, 420), &"root"],
		&"body": [Vector2(100, 181), Vector2(176, 425), &"root"],
		&"head": [Vector2(58, 11), Vector2(178, 182), &"body"],
	},
	{
		&"cape": [Vector2(9, 197), Vector2(200, 205), &"body"],
		&"leg_back": [Vector2(57, 360), Vector2(138, 366), &"root"],
		&"leg_front": [Vector2(210, 360), Vector2(236, 366), &"root"],
		&"body": [Vector2(108, 194), Vector2(190, 370), &"root"],
		&"arm_back": [Vector2(84, 234), Vector2(128, 250), &"body"],
		&"head": [Vector2(24, 72), Vector2(196, 196), &"body"],
		&"arm_front": [Vector2(226, 176), Vector2(238, 226), &"body"],
	},
]
## Per view: top of the head (where a hat sits) and the hat's tilt.
const HAT_POINTS := [Vector2(172, 36), Vector2(204, 90)]
const HAT_TILTS := [0.0, 0.12]
## Front view: the mouth, opened when she shouts.
const MOUTH_POINT := Vector2(200, 149)
## Hats are drawn for a smaller heroine: shrink them a little.
const HAT_SCALE := 0.8
## Steps per second while running (at speed_scale 1).
const RUN_RATE := 2.4
## How fast a pose blends into the next one (1/s).
const BLEND_SPEED := 16.0
## Length of the turn between the two views (s).
const TURN_TIME := 0.14
const KEYS: Array[StringName] = [
	&"bob_x", &"bob_y", &"body", &"breath", &"head", &"leg_f", &"leg_b",
	&"arm_f", &"arm_b", &"cape", &"cape_sy", &"mouth",
]

var hat_anchor: Node2D
## On skis (banquise sled race): she never walks, she glides (pose "ski").
var skiing := false
## On her pony (Pony world): she sits on the saddle, reins in her hands.
var riding := false
## Extra height of the whole picture (on the pony: up on the saddle).
var lift := 0.0
var _sprite: AnimatedSprite2D
var _s := 0.29 ## picture -> Visual scale (the AnimatedSprite2D's)
var _origin := Vector2.ZERO ## top-left of the picture, in Visual space
var _time := 0.0
var _now := rest_pose()
var _view := View.FRONT
var _turn := 0.0 ## counts down during a turn
var _views: Array[Node2D] = []
## Per view: joint name -> Node2D ("body", "cape_holder", pieces, "hat", "mouth").
var _joints: Array[Dictionary] = [{}, {}]


## Pure: the neutral pose (all joints as drawn).
static func rest_pose() -> Dictionary:
	var p := {}
	for k: StringName in KEYS:
		p[k] = 0.0
	p[&"breath"] = 1.0
	p[&"cape_sy"] = 1.0
	return p


## Pure: which picture an animation uses.
static func view_for(anim: StringName) -> View:
	return View.SIDE if anim in [&"run", &"jump", &"fall", &"ski", &"ride", &"ride_jump"] else View.FRONT


## Pure: the animation actually posed (on skis, walking becomes gliding).
static func posed_anim(anim: StringName, on_skis: bool, on_pony := false) -> StringName:
	if on_pony:
		# Seated on the saddle whatever happens (seen from the side).
		return &"ride_jump" if anim in [&"jump", &"fall"] else &"ride"
	return &"ski" if on_skis and anim in [&"run", &"idle"] else anim


## Pure: the pose of animation `anim` at time `t` (s), facing right, as turns
## away from its picture. Radians, positive = clockwise: a leg or arm moving
## forward is negative, leaning forward and the cape trailing are positive.
## bob_* in Visual pixels.
static func pose_for(anim: StringName, t: float) -> Dictionary:
	var p := rest_pose()
	match anim:
		&"idle":
			p[&"breath"] = 1.0 + 0.012 * sin(t * TAU * 0.5)
			p[&"head"] = 0.035 * sin(t * TAU * 0.3)
			p[&"cape"] = 0.04 * sin(t * TAU * 0.45 + 1.0)
		&"run":
			# The profile picture is mid-stride: legs swing around the middle
			# of the two drawn legs so they really pass each other.
			var phase := t * TAU * RUN_RATE
			var s := sin(phase)
			p[&"leg_f"] = 0.35 + 0.45 * s
			p[&"leg_b"] = -0.35 - 0.45 * s
			p[&"arm_f"] = 0.3 + 0.5 * s
			p[&"arm_b"] = -0.3 - 0.5 * s
			p[&"bob_y"] = -absf(cos(phase)) * 4.0
			p[&"body"] = 0.04 + 0.02 * sin(phase * 2.0)
			p[&"breath"] = 1.0 + 0.02 * cos(phase * 2.0)
			p[&"head"] = -0.03 + 0.03 * cos(phase * 2.0)
			p[&"cape"] = 0.08 + 0.06 * sin(phase * 2.0 + 1.0)
		&"ski":
			# Gliding on skis: knees bent, legs together, arms out for balance.
			p[&"leg_f"] = 0.12
			p[&"leg_b"] = -0.12
			p[&"arm_f"] = -0.9 + 0.08 * sin(t * TAU * 1.3)
			p[&"arm_b"] = -0.5 - 0.08 * sin(t * TAU * 1.3)
			p[&"body"] = 0.14
			p[&"bob_y"] = 6.0 + 1.5 * sin(t * TAU * 3.0)
			p[&"head"] = -0.06
			p[&"cape"] = 0.35 + 0.08 * sin(t * TAU * 4.0)
		&"ride":
			# On the saddle: both legs hang down the pony's side, knees a
			# little forward, hands forward on the reins.
			p[&"leg_f"] = -0.3
			p[&"leg_b"] = -1.0
			p[&"arm_f"] = -0.75 + 0.05 * sin(t * TAU * 2.0)
			p[&"arm_b"] = -0.6 + 0.05 * sin(t * TAU * 2.0)
			p[&"body"] = 0.06
			p[&"bob_y"] = -absf(sin(t * TAU * 1.6)) * 3.0
			p[&"head"] = -0.03
			p[&"cape"] = 0.25 + 0.08 * sin(t * TAU * 3.0)
		&"ride_jump":
			# Over a bar: she leans forward with the pony, cape flying.
			p[&"leg_f"] = -0.45
			p[&"leg_b"] = -1.1
			p[&"arm_f"] = -1.15
			p[&"arm_b"] = -1.0
			p[&"body"] = 0.24
			p[&"head"] = -0.12
			p[&"breath"] = 1.03
			p[&"cape"] = 0.5 + 0.06 * sin(t * TAU * 4.0)
		&"jump":
			p[&"leg_f"] = -0.2
			p[&"leg_b"] = 0.15
			p[&"arm_f"] = -0.6
			p[&"arm_b"] = 0.4
			p[&"breath"] = 1.04
			p[&"head"] = -0.08
			p[&"cape"] = 0.12 + 0.04 * sin(t * TAU * 3.0)
		&"fall":
			p[&"leg_f"] = 0.25
			p[&"leg_b"] = -0.25
			p[&"arm_f"] = -1.2 + 0.12 * sin(t * TAU * 4.0)
			p[&"arm_b"] = -1.6 - 0.12 * sin(t * TAU * 4.0)
			p[&"head"] = 0.06
			p[&"cape"] = -0.1 + 0.05 * sin(t * TAU * 4.0)
			p[&"cape_sy"] = 0.85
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


## Pure: horizontal squeeze during a turn (`left` = time left, s): 1 -> 0 at
## the middle (where the picture changes) -> 1.
static func turn_squeeze(left: float) -> float:
	if left <= 0.0:
		return 1.0
	return absf(left / TURN_TIME * 2.0 - 1.0)


func _ready() -> void:
	_sprite = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _sprite != null:
		_s = _sprite.scale.y
		_origin = _sprite.position + (_sprite.offset - BASE_SIZE / 2.0) * _s
		_sprite.visible = false
		_view = view_for(_sprite.animation)
	hat_anchor = Node2D.new()
	hat_anchor.name = "HatAnchor"
	for v in View.values():
		_views.append(_build(v))
	add_child(hat_anchor) # last: drawn over her head
	_show_view()
	_apply(_now)


func _joint(v: int, piece: StringName, parent: Node2D, parent_pivot: Vector2) -> Node2D:
	var info: Array = PIECES[v][piece]
	var joint := Node2D.new()
	joint.name = String(piece).to_pascal_case()
	joint.use_parent_material = true
	joint.position = (info[1] - parent_pivot) * _s
	var spr := Sprite2D.new()
	spr.texture = load(DIRS[v] + String(piece) + ".png")
	spr.centered = false
	spr.scale = Vector2(_s, _s)
	spr.position = (info[0] - info[1]) * _s
	spr.use_parent_material = true
	joint.add_child(spr)
	parent.add_child(joint)
	_joints[v][piece] = joint
	return joint


func _build(v: int) -> Node2D:
	var root := Node2D.new()
	root.name = "Front" if v == View.FRONT else "Side"
	root.use_parent_material = true
	add_child(root)
	var pieces: Dictionary = PIECES[v]
	var hip: Vector2 = pieces[&"body"][1]
	var origin := -_origin / _s # picture point at the Visual origin
	# The cape follows the body but is drawn behind the legs: it hangs from a
	# holder that copies the body's transform.
	var holder := Node2D.new()
	holder.name = "CapeHolder"
	holder.use_parent_material = true
	root.add_child(holder)
	_joints[v][&"cape_holder"] = holder
	var body := Node2D.new()
	body.name = "Body"
	body.use_parent_material = true
	body.position = (hip - origin) * _s
	_joints[v][&"body"] = body
	for piece: StringName in pieces:
		var parent: StringName = pieces[piece][2]
		if piece == &"cape":
			_joint(v, piece, holder, hip)
		elif piece == &"body":
			root.add_child(body)
			_body_sprite(v, body, hip)
		elif parent == &"body":
			_joint(v, piece, body, hip)
		else:
			_joint(v, piece, root, origin)
	var head: Node2D = _joints[v][&"head"]
	var neck: Vector2 = pieces[&"head"][1]
	var hat := Node2D.new()
	hat.name = "HatPoint"
	hat.position = (HAT_POINTS[v] - neck) * _s
	hat.rotation = HAT_TILTS[v]
	head.add_child(hat)
	_joints[v][&"hat"] = hat
	if v == View.FRONT:
		var mouth := HeroineMouth.new()
		mouth.name = "Mouth"
		mouth.position = (MOUTH_POINT - neck) * _s
		mouth.scale = Vector2(_s, _s)
		head.add_child(mouth)
		_joints[v][&"mouth"] = mouth
	return root


## The body picture itself, inside the body joint (which sits on the hip).
func _body_sprite(v: int, body: Node2D, hip: Vector2) -> void:
	var info: Array = PIECES[v][&"body"]
	var spr := Sprite2D.new()
	spr.name = "BodySprite"
	spr.texture = load(DIRS[v] + "body.png")
	spr.centered = false
	spr.scale = Vector2(_s, _s)
	spr.position = (info[0] - hip) * _s
	spr.use_parent_material = true
	body.add_child(spr)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_time += delta * maxf(_sprite.speed_scale, 0.1)
	var anim := posed_anim(_sprite.animation, skiing, riding)
	var want := view_for(anim)
	if want != _view and _turn <= 0.0:
		_turn = TURN_TIME
	if _turn > 0.0:
		var was_first_half := _turn > TURN_TIME / 2.0
		_turn -= delta
		if was_first_half and _turn <= TURN_TIME / 2.0:
			_view = want
			_show_view()
			_now = pose_for(anim, _time) # new picture: start from its pose
	var flip := -1.0 if _sprite.flip_h else 1.0
	scale.x = flip * turn_squeeze(_turn)
	_now = blend(_now, pose_for(anim, _time), 1.0 - exp(-BLEND_SPEED * delta))
	_apply(_now)


func _show_view() -> void:
	for v in _views.size():
		_views[v].visible = v == _view


func _apply(p: Dictionary) -> void:
	position = Vector2(p[&"bob_x"], p[&"bob_y"] + lift)
	var j: Dictionary = _joints[_view]
	var body: Node2D = j[&"body"]
	body.rotation = p[&"body"]
	body.scale = Vector2(2.0 - p[&"breath"], p[&"breath"])
	(j[&"cape_holder"] as Node2D).transform = body.transform
	var cape: Node2D = j[&"cape"]
	cape.rotation = p[&"cape"]
	cape.scale = Vector2(1.0, p[&"cape_sy"])
	(j[&"head"] as Node2D).rotation = p[&"head"]
	(j[&"leg_front"] as Node2D).rotation = p[&"leg_f"]
	(j[&"leg_back"] as Node2D).rotation = p[&"leg_b"]
	if j.has(&"arm_front"):
		(j[&"arm_front"] as Node2D).rotation = p[&"arm_f"]
		(j[&"arm_back"] as Node2D).rotation = p[&"arm_b"]
	if j.has(&"mouth"):
		(j[&"mouth"] as HeroineMouth).open = p[&"mouth"]
	# The hat follows the head of the picture shown.
	var point: Node2D = j[&"hat"]
	hat_anchor.transform = _rig_space(point)
	hat_anchor.scale *= HAT_SCALE


## `node`'s transform in this rig's own space.
func _rig_space(node: Node2D) -> Transform2D:
	var t := Transform2D.IDENTITY
	var n: Node = node
	while n != self and n is Node2D:
		t = (n as Node2D).transform * t
		n = n.get_parent()
	return t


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
