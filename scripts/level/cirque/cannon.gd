extends Node2D
## Circus world signature mechanic (world 11, docs/LEVEL_DESIGN.md): the
## CONFETTI CANNON. She walks (or falls, or flies) into it: she is loaded,
## the barrel wobbles and its fuse sparkles; A fires her (and a child who
## does nothing is fired anyway after AUTO_FIRE seconds). She flies along a
## fixed arc that always lands on `target` (her feet, relative to the
## cannon), spinning, in a trail of confetti. A cannon in the air (style
## "air", hung under balloons) catches her at the end of an arc: chains of
## cannons. With an `alt_target` the barrel swings slowly between both aims
## and A fires the way it points: aimed high = a secret; the auto-fire always
## takes the main path. Never a hurt, never a fall: the arc cannot miss.
## Origin: on the ground under the wheels (style "ground") or at the barrel
## pivot (style "air"). Drawn in code.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const Cull := preload("res://scripts/fx/cull.gd")

signal loaded
signal fired

const GROUP := &"cannons"
## Same gravity as her jumps: the flight feels like a giant jump.
const FLIGHT_GRAVITY := 2200.0
## Her body centre is this far above her feet.
const HALF_HEIGHT := 60.0
## Distance (px) from the barrel pivot that loads her: very generous.
const CATCH_RADIUS := 84.0
## Ground cannons: the column above the barrel that catches a jump over it.
const CATCH_COLUMN_HALF_WIDTH := 72.0
const CATCH_COLUMN_HEIGHT := 420.0
const BARREL_LENGTH := 92.0
## Pivot above the cannon's origin (ground style).
const PIVOT_GROUND := Vector2(0, -58)
const AUTO_FIRE := 1.3
## Seconds per swing of a cannon with two aims.
const SWING_PERIOD := 2.6
## After a flight the cannon that fired waits until she has left it, or has
## stood on the ground this long next to it, before loading her again.
const RELOAD_ON_FLOOR := 0.8
const SPIN_SPEED := 13.0
## A cannon that waits for A (boss ring): holding left or right this long
## rides her out of it with a little hop.
const RIDE_OUT_HOLD := 0.35
const RIDE_OUT_SPEED := Vector2(320.0, -520.0)
const TRAIL_EVERY := 0.07

const RED := Color("#e8394a")
const RED_DARK := Color("#a51f36")
const GOLD := Color("#ffd24a")
const BLUE := Color("#3f7fe0")
const BLUE_DARK := Color("#2a4f9e")
const INK := Color("#3a2638")
const A_BUTTON := Color("#3fbf4a")
const BALLOONS: Array[Color] = [Color("#ff6f91"), Color("#ffd24a"), Color("#6fd0ff"), Color("#9be06a")]

## Landing point of her feet, relative to the cannon's origin (px).
@export var target := Vector2(640, 0)
## Second landing point (zero = none): the barrel swings between both aims.
@export var alt_target := Vector2.ZERO
## How high the arc rises above the higher of its two ends (px).
@export var arc_height := 220.0
@export var alt_arc_height := 220.0
## "ground" (wheels on the floor) or "air" (hanging from balloons).
@export var style := "ground"
## Fires at once when she arrives (air chains keep the rhythm going).
@export var quick := false
## False in the boss ring: she picks her moment (A) to fire.
@export var auto_fire := true

var rider: CharacterBody2D = null
var flying := false
var aim := 0.0 ## barrel angle (rad, 0 = right)
var _time := 0.0
var _held := 0.0
var _flight := Vector3.ZERO ## vx, vy0, duration
var _start := Vector2.ZERO
var _end := Vector2.ZERO
var _t := 0.0
var _resting := false
var _rest_floor := 0.0
var _trail := 0.0
var _kick := 0.0
var _use_alt := false
var _out_hold := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	aim = _angle_for(false)


## Pure: [vx, vy0, duration] of an arc from `from` to `to` (her centre) whose
## top is `height` px above the higher end, under FLIGHT_GRAVITY.
static func flight(from: Vector2, to: Vector2, height: float) -> Vector3:
	var g := FLIGHT_GRAVITY
	var apex := minf(from.y, to.y) - maxf(height, 1.0)
	var vy0 := -sqrt(2.0 * g * (from.y - apex))
	var t_up := -vy0 / g
	var t_down := sqrt(2.0 * g * (to.y - apex)) / g
	var duration := t_up + t_down
	return Vector3((to.x - from.x) / duration, vy0, duration)


## Pure: position on that arc after `t` seconds.
static func arc_point(from: Vector2, f: Vector3, t: float) -> Vector2:
	return from + Vector2(f.x * t, f.y * t + 0.5 * FLIGHT_GRAVITY * t * t)


## Pure: does her centre at `rel` (from the pivot) get loaded? A ground
## cannon also catches her jumping over it (a tall column above the
## barrel): a child who hops over a cannon never lands in the pit behind it.
static func catches(rel: Vector2, ground: bool) -> bool:
	if rel.length() < CATCH_RADIUS:
		return true
	return ground and absf(rel.x) < CATCH_COLUMN_HALF_WIDTH and rel.y > -CATCH_COLUMN_HEIGHT and rel.y < 0.0


func pivot() -> Vector2:
	return global_position + (PIVOT_GROUND if style == "ground" else Vector2.ZERO)


func mouth(angle := aim) -> Vector2:
	return pivot() + Vector2.RIGHT.rotated(angle) * BARREL_LENGTH


## Her centre at the end of the main (or alt) arc.
func landing(alt := false) -> Vector2:
	var t := alt_target if alt else target
	return global_position + t + Vector2(0, -HALF_HEIGHT)


func has_alt() -> bool:
	return alt_target != Vector2.ZERO


func _angle_for(alt: bool) -> float:
	var from := pivot()
	var f := flight(from, landing(alt), alt_arc_height if alt else arc_height)
	return Vector2(f.x, f.y).angle()


func is_carrying(player: Node) -> bool:
	return rider != null and rider == player


func is_loaded() -> bool:
	return rider != null and not flying


func _physics_process(delta: float) -> void:
	_time += delta
	_kick = maxf(0.0, _kick - delta * 3.0)
	if rider == null:
		if has_alt():
			var s := 0.5 - 0.5 * cos(_time * TAU / SWING_PERIOD)
			aim = lerp_angle(_angle_for(false), _angle_for(true), s)
		_try_catch(delta)
	elif not is_instance_valid(rider) or rider.get(&"hanging_on") != self:
		_drop()
	elif flying:
		_fly(delta)
	else:
		_wait_fire(delta)
	if Cull.on_screen(self, 300.0):
		queue_redraw()


func _player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group(&"player") as CharacterBody2D


func _try_catch(delta: float) -> void:
	var p := _player()
	if p == null or p.get(&"hanging_on") != null:
		return
	if p.has_method(&"is_respawning") and p.call(&"is_respawning"):
		return
	var near := catches(p.global_position - pivot(), style == "ground")
	if _resting:
		if not near:
			_resting = false
		elif p.is_on_floor():
			_rest_floor += delta
			if _rest_floor >= RELOAD_ON_FLOOR:
				_resting = false
		return
	if near:
		_load(p)


func _load(p: CharacterBody2D) -> void:
	rider = p
	flying = false
	_held = 0.0
	_out_hold = 0.0
	p.set(&"hanging_on", self)
	p.velocity = Vector2.ZERO
	p.global_position = pivot()
	_visual(p).visible = false
	_kick = 1.0
	_sfx("boing")
	_fx(&"sparkle", pivot(), GOLD, 10)
	loaded.emit()


func _wait_fire(delta: float) -> void:
	_held += delta
	rider.global_position = pivot()
	rider.velocity = Vector2.ZERO
	var pressed: bool = rider.get(&"controls_enabled") and Input.is_action_just_pressed(Actions.JUMP)
	if quick and _held >= 0.12:
		fire(false)
	elif pressed and _held >= 0.05:
		fire(has_alt() and _swing_is_high())
	elif auto_fire and _held >= AUTO_FIRE:
		fire(false)
	elif not auto_fire:
		var dir: float = Input.get_axis(Actions.MOVE_LEFT, Actions.MOVE_RIGHT) if rider.get(&"controls_enabled") else 0.0
		_out_hold = _out_hold + delta if dir != 0.0 else 0.0
		if _out_hold >= RIDE_OUT_HOLD:
			ride_out(int(signf(dir)))


## Out of the cannon with a little hop (a cannon that waits for A).
func ride_out(dir: int) -> void:
	var p := rider
	_drop()
	p.global_position = mouth(-PI / 2.0) + Vector2(0, 20)
	p.velocity = Vector2(RIDE_OUT_SPEED.x * dir, RIDE_OUT_SPEED.y)
	p.set(&"facing", dir)
	_sfx("boing")


func _swing_is_high() -> bool:
	var a := _angle_for(false)
	var b := _angle_for(true)
	return absf(angle_difference(aim, b)) < absf(angle_difference(aim, a))


## Shoots her (alt = to the second target).
func fire(alt := false) -> void:
	if rider == null:
		return
	_use_alt = alt
	aim = _angle_for(alt)
	_start = mouth(aim)
	_end = landing(alt)
	_flight = flight(_start, _end, alt_arc_height if alt else arc_height)
	_t = 0.0
	flying = true
	rider.global_position = _start
	_visual(rider).visible = true
	if absf(_flight.x) > 1.0:
		rider.set(&"facing", int(signf(_flight.x)))
	_kick = 1.0
	_sfx("cannon")
	_sfx("whoosh")
	_fx(&"confetti", _start, 36)
	_fx(&"shake", 4.0, 0.15)
	fired.emit()


func _fly(delta: float) -> void:
	_t = minf(_t + delta, _flight.z)
	rider.global_position = arc_point(_start, _flight, _t)
	rider.velocity = Vector2(_flight.x, _flight.y + FLIGHT_GRAVITY * _t)
	var v := _visual(rider)
	v.rotation += SPIN_SPEED * delta * (1.0 if _flight.x >= 0.0 else -1.0)
	_trail -= delta
	if _trail <= 0.0:
		_trail = TRAIL_EVERY
		_fx(&"sparkle", rider.global_position, BALLOONS[int(_time * 10.0) % BALLOONS.size()], 4)
	if _t >= _flight.z:
		_land()


func _land() -> void:
	var p := rider
	_drop()
	p.global_position = _end
	# Keep only a little of the forward speed: she lands where the arc ends.
	p.velocity = Vector2(clampf(_flight.x, -200.0, 200.0), minf(_flight.y + FLIGHT_GRAVITY * _flight.z, 600.0))
	if p.has_method(&"reset_physics_interpolation"):
		p.reset_physics_interpolation()


func _drop() -> void:
	var p := rider
	rider = null
	flying = false
	_resting = true
	_rest_floor = 0.0
	if is_instance_valid(p):
		var v := _visual(p)
		v.visible = true
		v.rotation = 0.0
		if p.get(&"hanging_on") == self:
			p.set(&"hanging_on", null)


func _visual(p: Node) -> CanvasItem:
	var v := p.get_node_or_null(^"Visual") as CanvasItem
	return v if v != null else p as CanvasItem


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	var piv := pivot() - global_position
	if style == "air":
		_draw_balloons(piv)
	var wob := 0.0
	if is_loaded():
		wob = 0.08 * sin(_time * 30.0)
	var a := aim + wob
	var dir := Vector2.RIGHT.rotated(a)
	var nrm := dir.orthogonal()
	var recoil := -dir * 18.0 * _kick
	var base := piv + recoil - dir * 34.0
	var tip := piv + recoil + dir * BARREL_LENGTH
	var w0 := 30.0
	var w1 := 24.0 + 6.0 * _kick
	var body := PackedVector2Array([base + nrm * w0, tip + nrm * w1, tip - nrm * w1, base - nrm * w0])
	draw_colored_polygon(body, RED)
	draw_polyline(_closed(body), INK, 4.0, true)
	for k in [0.3, 0.62]:
		var c := base.lerp(tip, k)
		var w := lerpf(w0, w1, k)
		draw_line(c + nrm * w, c - nrm * w, GOLD, 9.0, true)
	# The mouth ring.
	draw_line(tip + nrm * (w1 + 6.0), tip - nrm * (w1 + 6.0), GOLD, 14.0, true)
	draw_circle(base, 16.0, RED_DARK)
	_star(piv + recoil + dir * 30.0, 11.0, GOLD)
	if style == "ground":
		draw_rect(Rect2(-40, -26, 80, 26), BLUE_DARK)
		for x in [-28.0, 28.0]:
			draw_circle(Vector2(x, -18), 20.0, BLUE)
			draw_arc(Vector2(x, -18), 20.0, 0.0, TAU, 20, INK, 3.0, true)
			draw_circle(Vector2(x, -18), 6.0, GOLD)
	if is_loaded():
		# Fuse spark at the back, and the A button over the barrel.
		var spark := base - dir * 18.0
		draw_circle(spark, 6.0 + 3.0 * absf(sin(_time * 25.0)), Color(1.0, 0.85, 0.3))
		var pulse := 0.55 + 0.45 * absf(sin(_time * 6.0))
		ButtonGlyph.draw_key(self, "A", piv + Vector2(0, -96), 16.0, A_BUTTON, pulse)


func _draw_balloons(piv: Vector2) -> void:
	for i in 3:
		var off := Vector2((i - 1) * 46.0, -190.0 - 22.0 * float(i % 2)) + Vector2(0, 6.0 * sin(_time * 2.0 + i))
		draw_line(piv + Vector2(0, -26), piv + off + Vector2(0, 34), Color(1, 1, 1, 0.8), 2.0, true)
		draw_circle(piv + off, 34.0, BALLOONS[i % BALLOONS.size()])
		draw_circle(piv + off + Vector2(-11, -12), 9.0, Color(1, 1, 1, 0.45))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.UP.rotated(i * TAU / 10.0) * rr)
	draw_colored_polygon(pts, col)


static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	q.append(p[0])
	return q


# Autoloads through the tree (this script is also loaded by the level builder).
func _sfx(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", sound)


func _fx(method: StringName, a: Variant, b: Variant = null, c: Variant = null) -> void:
	var fx := get_node_or_null(^"/root/Fx")
	if fx == null:
		return
	if c != null:
		fx.call(method, a, b, c)
	elif b != null:
		fx.call(method, a, b)
	else:
		fx.call(method, a)
