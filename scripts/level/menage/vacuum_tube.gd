extends Node2D
## Flat world (world 13): a transparent VACUUM HOSE. Walk to (or jump over)
## its funnel: whoosh, she is sucked in, whirls along the hose and pops out
## at the other end. Like a circus cannon it cannot miss and nothing can hurt
## her inside. Its Marker2D children = the hose (first = funnel,
## last = the way out). Drawn once with Line2D; origin on the floor.

const Cannon := preload("res://scripts/level/cirque/cannon.gd")
const MOUTH := preload("res://assets/ai/menage/tube_mouth.png")
const EXIT := preload("res://assets/ai/menage/tube_exit.png")
const Bubble := preload("res://scripts/level/menage/bubble.gd")

signal swallowed
signal popped_out

const SPEED := 1000.0
const WIDTH := 124.0
const EXIT_SPEED := 420.0
const SPIN := 11.0
const INK := Color("#2f2030")

## Kept in the scene as Marker2D children, not as an exported packed array:
## the web export drops script properties of packed types (test_exported_levels.gd).
var points: PackedVector2Array:
	get:
		var out := PackedVector2Array()
		for c in get_children():
			if c is Marker2D:
				out.append((c as Marker2D).position)
		return out

var curve: Curve2D
var rider: CharacterBody2D = null
var _along := 0.0
var _resting := false
var _pump := 0.0
var _ends: Array[Sprite2D] = []


## Pure: a smooth curve through `pts` (handles that make four points a round loop).
static func smooth_curve(pts: PackedVector2Array) -> Curve2D:
	var c := Curve2D.new()
	c.bake_interval = 14.0
	for i in pts.size():
		var before := pts[maxi(i - 1, 0)]
		var after := pts[mini(i + 1, pts.size() - 1)]
		var handle := (after - before) * 0.276 if i > 0 and i < pts.size() - 1 else (after - before) / 3.0
		c.add_point(pts[i], -handle, handle)
	return c


func _ready() -> void:
	# In the "cannons" group: inside it she is untouchable (Player.take_hit).
	add_to_group(&"cannons")
	curve = smooth_curve(points)
	var baked := curve.get_baked_points()
	z_index = 2
	_line(baked, WIDTH - 6.0, Color(0.72, 0.92, 1.0, 0.26))
	for side: float in [-1.0, 1.0]:
		_line(_offset(baked, side * WIDTH / 2.0), 9.0, INK)
		_line(_offset(baked, side * (WIDTH / 2.0 - 5.0)), 4.0, Color("#8fd4ee"))
	_line(_offset(baked, -WIDTH * 0.3), 8.0, Color(1, 1, 1, 0.5))
	_ends = [_end(MOUTH, 0.0, 0.92, 50.0), _end(EXIT, curve.get_baked_length(), 0.92, -40.0)]
	var wind := CPUParticles2D.new()
	wind.texture = Bubble.texture()
	wind.amount = 14
	wind.lifetime = 0.7
	wind.position = points[0] + Vector2(-230, 0)
	wind.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wind.emission_rect_extents = Vector2(40, 110)
	wind.direction = Vector2.RIGHT
	wind.spread = 0.0
	wind.gravity = Vector2.ZERO
	wind.initial_velocity_min = 240.0
	wind.initial_velocity_max = 300.0
	wind.scale_amount_min = 0.15
	wind.scale_amount_max = 0.35
	wind.color = Color(1, 1, 1, 0.8)
	add_child(wind)


func _line(pts: PackedVector2Array, width: float, color: Color) -> void:
	var l := Line2D.new()
	l.points = pts
	l.width = width
	l.default_color = color
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(l)


static func _offset(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		out.append(pts[i] + dir.orthogonal() * by)
	return out


func _end(picture: Texture2D, at: float, size: float, shift: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = picture
	s.scale = Vector2(size, size)
	var dir := direction_at(at)
	s.rotation = dir.angle() - PI / 2.0
	s.position = curve.sample_baked(at) + dir * shift
	add_child(s)
	return s


## Unit vector of the flow, `at` px along the hose.
func direction_at(at: float) -> Vector2:
	var a := curve.sample_baked(clampf(at - 8.0, 0.0, curve.get_baked_length()))
	var b := curve.sample_baked(clampf(at + 8.0, 0.0, curve.get_baked_length()))
	return (b - a).normalized()


func way_out() -> Vector2:
	return global_position + points[-1]


func _physics_process(delta: float) -> void:
	_pump = maxf(0.0, _pump - delta * 3.0)
	for s in _ends:
		var k := 0.92 * (1.0 + 0.16 * sin(_pump * PI))
		if not is_equal_approx(s.scale.x, k):
			s.scale = Vector2(k, k)
	if rider == null:
		_try_swallow()
	elif not is_instance_valid(rider) or rider.get(&"hanging_on") != self:
		_drop()
	else:
		_carry(delta)


func _try_swallow() -> void:
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p == null or p.get(&"hanging_on") != null or (p.has_method(&"is_respawning") and p.call(&"is_respawning")):
		return
	var near := Cannon.catches(p.global_position - global_position - points[0], true)
	if _resting:
		_resting = near
		return
	if not near:
		return
	rider = p
	_along = 0.0
	_pump = 1.0
	p.set(&"hanging_on", self)
	p.velocity = Vector2.ZERO
	Sfx.play("suck")
	Fx.shake(3.0, 0.15)
	swallowed.emit()


func _carry(delta: float) -> void:
	_along += SPEED * delta
	var length := curve.get_baked_length()
	var v := _visual(rider)
	v.rotation += SPIN * delta
	if _along < length:
		rider.global_position = global_position + curve.sample_baked(_along)
		return
	var p := rider
	var dir := direction_at(length)
	_drop()
	p.global_position = way_out() + dir * 50.0
	p.velocity = dir * EXIT_SPEED
	if absf(dir.x) > 0.1:
		p.set(&"facing", int(signf(dir.x)))
	p.reset_physics_interpolation()
	_pump = 1.0
	Sfx.play("plop")
	Fx.sparkle(way_out() + dir * 60.0, Color("#dff8ff"), 26)
	popped_out.emit()


func _drop() -> void:
	var p := rider
	rider = null
	_resting = true
	if is_instance_valid(p):
		_visual(p).rotation = 0.0
		if p.get(&"hanging_on") == self:
			p.set(&"hanging_on", null)


func _visual(p: Node) -> Node2D:
	return p.get_node(^"Visual") as Node2D
