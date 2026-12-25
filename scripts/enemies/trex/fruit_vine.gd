extends "res://scripts/level/vine.gd"
## A vine of the T-Rex arena (trex_boss.gd) with a giant fruit hanging from
## its branch. It works like every jungle vine, plus: it unrolls from the
## trees when he roars, pulls her up out of his reach once she holds it, and
## when she jumps off while he hops below, the branch springs back and its
## fruit falls on his head. Then the vine rolls up again.

## Her hands end up this far down the rope (px): her feet over his head.
const SAFE_GRIP := 205.0
const CLIMB_SPEED := 420.0
const ROLLED_LENGTH := 30.0
const UNROLL_TIME := 0.7
## The fruit hangs here, next to the rope.
const FRUIT_AT := Vector2(74, 14)
const FALL_TIME := 0.5
## The fruits look giant up in the tree; on his head they are this much smaller.
const ON_HEAD_SCALE := 0.75
const INK := Color("#2b1a3a")

## The fruit reached his head.
signal fruit_landed(vine: Node2D)

var fruit_texture: Texture2D
var fruit_size := Vector2(100, 100)
var full_length := 460.0
## True while the boss is right below: letting go drops the fruit.
var boss_below := false
## A bouncing arrow says "jump here".
var show_hint := false
var usable := false
var has_fruit := true
var _fall_target: Callable
var _fall_t := -1.0
var _fall_from := Vector2.ZERO
var _rustle := 0.0


func _ready() -> void:
	super()
	length = ROLLED_LENGTH


## The roar shook the trees: the vine rolls down.
func unroll() -> void:
	var tween := create_tween()
	tween.tween_property(self, "length", full_length, UNROLL_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: usable = true)


func roll_up() -> void:
	usable = false
	show_hint = false
	if rider != null:
		_let_go(false)
	create_tween().tween_property(self, "length", ROLLED_LENGTH, 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


## He bumps the tree: leaves rustle, the fruit wobbles.
func rustle() -> void:
	_rustle = 1.0
	Fx.sparkle(global_position + Vector2(0, 20), LEAF_COLOR, 6)


## The fruit comes off and falls on the point `target` gives (his head, even
## if he moves). True if there was a fruit to drop.
func drop_fruit(target: Callable) -> bool:
	if not has_fruit or _fall_t >= 0.0:
		return false
	_fall_target = target
	_fall_from = _fruit_centre()
	_fall_t = 0.0
	usable = false
	rustle()
	return true


func is_falling() -> bool:
	return _fall_t >= 0.0


## Pure: where the falling fruit is, `k` 0..1: straight over his head while
## it speeds up.
static func fall_point(from: Vector2, to: Vector2, k: float) -> Vector2:
	var u := clampf(k, 0.0, 1.0)
	return Vector2(lerpf(from.x, to.x, u), lerpf(from.y, to.y, u * u))


## Pure: her grip slides up the rope towards the safe height.
static func climb(grip: float, delta: float) -> float:
	return maxf(minf(grip, SAFE_GRIP), grip - CLIMB_SPEED * delta)


func _physics_process(delta: float) -> void:
	_rustle = move_toward(_rustle, 0.0, delta * 1.5)
	super(delta)
	if _fall_t >= 0.0:
		_fall_t += delta / FALL_TIME
		if _fall_t >= 1.0:
			_fall_t = -1.0
			has_fruit = false
			fruit_landed.emit(self)


func _try_grab() -> void:
	if usable:
		super()


func _carry() -> void:
	_grab_r = climb(_grab_r, get_physics_process_delta_time())
	super()


## A child who runs with the stick held must not be thrown off before he comes.
func _may_auto_release() -> bool:
	return boss_below


## The A button blinks only when it is the right moment.
func _shows_button() -> bool:
	return rider != null and boss_below


func _fruit_centre() -> Vector2:
	return global_position + FRUIT_AT + Vector2(0, fruit_size.y / 2.0)


func _draw() -> void:
	super()
	if has_fruit and _fall_t >= 0.0:
		var at := fall_point(_fall_from, _fall_target.call(), _fall_t) - global_position
		draw_set_transform(at, sin(_fall_t * 9.0) * 0.12, Vector2(0.95, 1.08) * lerpf(1.0, ON_HEAD_SCALE, _fall_t))
		draw_texture_rect(fruit_texture, Rect2(-fruit_size / 2.0, fruit_size), false)
		draw_set_transform(Vector2.ZERO)
	elif has_fruit:
		var sway := 0.05 * sin(time * 2.0) + _rustle * 0.35 * sin(time * 26.0)
		draw_set_transform(FRUIT_AT, sway)
		draw_texture_rect(fruit_texture, Rect2(Vector2(-fruit_size.x / 2.0, 0), fruit_size), false)
		draw_set_transform(Vector2.ZERO)
	if show_hint and rider == null:
		var y := length + 74.0 + 14.0 * sin(time * 8.0)
		var arrow := PackedVector2Array([Vector2(0, y - 36), Vector2(40, y + 4), Vector2(18, y + 4),
				Vector2(18, y + 44), Vector2(-18, y + 44), Vector2(-18, y + 4), Vector2(-40, y + 4)])
		draw_colored_polygon(arrow, Color("#ffd93b"))
		arrow.append(arrow[0])
		draw_polyline(arrow, INK, 5.0, true)
