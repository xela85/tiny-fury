extends Node2D
## The heroine's pony (Pony world): a cut-out puppet made of ONE drawing
## (tools/pony_svg.py -> assets/sprites/pony/*.svg) whose pieces turn around
## their joints, so the pony is the same in every pose. Child of the
## player's Visual (its origin is on the hooves), drawn behind her.
## It reads its rider each frame: gallops when she moves, tucks its legs in
## the air (like a show jumper over a bar), swishes its tail when it waits.

const DIR := "res://assets/sprites/pony/"
## The SVGs are rendered at this scale (tools/pony_svg.py SCALE).
const SVG_SCALE := 3.0
## Top-left of each picture in pony pixels (tools/pony_svg.py BOXES).
const BOXES := {
	&"body": Vector2(-90, -104), &"head": Vector2(18, -160),
	&"tail": Vector2(-112, -98), &"leg": Vector2(-10, -58),
}
## Joints in pony pixels: the body turns around its middle, the head around
## the base of the neck, the tail around its root, legs around hip/shoulder.
const BODY_PIVOT := Vector2(0, -70)
const HEAD_PIVOT := Vector2(38, -82)
const TAIL_PIVOT := Vector2(-62, -84)
const LEG_PIVOT := Vector2(0, -52) ## in the leg picture
## Where the legs hang: [x, far (darker, behind the body)].
const LEGS: Array = [[-48.0, true], [38.0, true], [-40.0, false], [46.0, false]]
const FAR_SHADE := Color(0.82, 0.78, 0.84)
## Gallop strides per second at full speed / walking.
const STRIDE_FAST := 2.6
const STRIDE_SLOW := 1.4
const SPEED_FULL := 560.0

var rider: CharacterBody2D
var gallop_phase := 0.0
var _time := 0.0
var _body: Node2D
var _head: Node2D
var _tail: Node2D
var _legs: Array[Node2D] = []
var _clop_phase := 0.0
## Seconds until the next dropping (she is delighted, so it is fairly often).
var _poop_in := 4.0
const Crottin := preload("res://scripts/fx/crottin.gd")


func _ready() -> void:
	_body = _joint(&"body", self, BODY_PIVOT, Vector2.ZERO)
	_tail = _joint(&"tail", _body, TAIL_PIVOT, BODY_PIVOT)
	for leg: Array in LEGS:
		if leg[1]:
			_legs.append(_leg(float(leg[0]), true))
	_body.move_child(_tail, 0)
	_sprite_of(&"body", _body, BODY_PIVOT)
	_head = _joint(&"head", _body, HEAD_PIVOT, BODY_PIVOT)
	for leg: Array in LEGS:
		if not leg[1]:
			_legs.append(_leg(float(leg[0]), false))


## A joint node holding piece `piece`'s picture (pivot in pony pixels).
func _joint(piece: StringName, parent: Node2D, pivot: Vector2, parent_pivot: Vector2) -> Node2D:
	var joint := Node2D.new()
	joint.name = String(piece).to_pascal_case()
	joint.position = pivot - parent_pivot
	parent.add_child(joint)
	if piece != &"body":
		_sprite_of(piece, joint, pivot)
	return joint


func _sprite_of(piece: StringName, joint: Node2D, pivot: Vector2) -> void:
	var spr := Sprite2D.new()
	spr.name = "Picture"
	spr.texture = load(DIR + String(piece) + ".svg")
	spr.centered = false
	spr.scale = Vector2.ONE / SVG_SCALE
	spr.position = BOXES[piece] - pivot
	joint.add_child(spr)


func _leg(x: float, far: bool) -> Node2D:
	var joint := Node2D.new()
	joint.name = "Leg%s%d" % ["Far" if far else "Near", _legs.size() + 1]
	joint.position = Vector2(x, LEG_PIVOT.y) - BODY_PIVOT
	if far:
		joint.modulate = FAR_SHADE
	_body.add_child(joint)
	var spr := Sprite2D.new()
	spr.texture = load(DIR + "leg.svg")
	spr.centered = false
	spr.scale = Vector2.ONE / SVG_SCALE
	spr.position = BOXES[&"leg"] - LEG_PIVOT
	joint.add_child(spr)
	return joint


## Pure: the pose at gallop phase `phase` (radians), speed ratio `ratio`
## (0 = standing, 1 = full gallop), in the air or not and rising or not.
## Angles in radians, positive = clockwise (a leg going back). Keys:
## legs (far back, far front, near back, near front), body, head, tail, bob.
static func pose_for(phase: float, t: float, ratio: float, on_floor: bool, rising: bool) -> Dictionary:
	var p := {&"legs": [0.0, 0.0, 0.0, 0.0], &"body": 0.0, &"head": 0.0, &"tail": 0.0, &"bob": 0.0}
	if not on_floor:
		# Over a bar: front legs folded forward, back legs stretched behind.
		p[&"legs"] = [0.75, -1.1, 0.6, -1.25]
		p[&"body"] = -0.14 if rising else 0.1
		p[&"head"] = -0.1 if rising else 0.08
		p[&"tail"] = 0.55
		return p
	var a := 0.55 * ratio
	var s := sin(phase)
	# A canter: back legs together, then front legs, near a beat after far.
	p[&"legs"] = [a * sin(phase + PI), a * s, a * sin(phase + PI + 0.7), a * sin(phase + 0.7)]
	p[&"body"] = 0.05 * ratio * sin(phase * 2.0 + 0.5)
	p[&"bob"] = -absf(sin(phase)) * 5.0 * ratio
	p[&"head"] = 0.06 * ratio * sin(phase * 2.0) + (1.0 - ratio) * 0.05 * sin(t * 1.4)
	p[&"tail"] = 0.35 * ratio + 0.12 * sin(t * (3.0 + 4.0 * ratio))
	return p


func _process(delta: float) -> void:
	_time += delta
	var vel := rider.velocity if rider != null else Vector2.ZERO
	var on_floor := rider == null or rider.is_on_floor()
	var ratio := clampf(absf(vel.x) / SPEED_FULL, 0.0, 1.0)
	gallop_phase += delta * TAU * lerpf(STRIDE_SLOW, STRIDE_FAST, ratio) * (1.0 if ratio > 0.02 else 0.0)
	var p := pose_for(gallop_phase, _time, ratio, on_floor, vel.y < 0.0)
	var w := 1.0 - exp(-18.0 * delta)
	_body.position.y = lerpf(_body.position.y, BODY_PIVOT.y + float(p[&"bob"]), w)
	_body.rotation = lerpf(_body.rotation, float(p[&"body"]), w)
	_head.rotation = lerpf(_head.rotation, float(p[&"head"]), w)
	_tail.rotation = lerpf(_tail.rotation, float(p[&"tail"]), w)
	for i in _legs.size():
		_legs[i].rotation = lerpf(_legs[i].rotation, float(p[&"legs"][i]), w)
	# Clip-clop on the grass, once a stride.
	if on_floor and ratio > 0.3:
		if floorf(gallop_phase / TAU) != floorf(_clop_phase / TAU):
			_sfx("clop")
	_clop_phase = gallop_phase
	_poop_in -= delta
	if _poop_in <= 0.0 and on_floor:
		_poop_in = next_poop_delay(randf())
		_drop_crottin()


## Pure: seconds before the next dropping, from a random number 0..1.
static func next_poop_delay(r: float) -> float:
	return lerpf(6.0, 12.0, clampf(r, 0.0, 1.0))


## A dropping falls out of the pony's behind onto the ground behind it.
func _drop_crottin() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var c := Crottin.new()
	scene.add_child(c)
	# The tail root is at x = -62 in pony space (to_global follows any flip).
	c.global_position = to_global(Vector2(-70, 0))
	# The pony looks back, a little embarrassed.
	_head.rotation = -0.25


func _sfx(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)
