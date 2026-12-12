extends "res://scripts/enemies/trex_boss.gd"
## Sky boss: the Nuagosaure FLIES. While he is on the move he hovers high
## above her (a shadow on the ground shows where he is) and drops hail
## (a mark on the ground warns her, she steps aside). When he bumps the wall
## he is dizzy and floats low: she jumps (or bounces on a cloud) onto him.

const FallingRock := preload("res://scripts/enemies/falling_rock.gd")

const HOVER_HIGH := 320.0
## Dizzy: low enough to be reached by a jump (her jump is ~218 px).
const HOVER_DIZZY := 70.0
const HOVER_SPEED := 450.0
## Safe on the ground below him above this height.
const SAFE_HEIGHT := 140.0
const HAIL_EVERY := 1.1
const HAIL_WARN := 0.7

var hover := 0.0
var _ground_y := 0.0
var _hail_timer := HAIL_EVERY


func _ready() -> void:
	super()
	_ground_y = position.y
	hover = HOVER_HIGH


func _physics_process(delta: float) -> void:
	hover = move_toward(hover, hover_target(brain.state), HOVER_SPEED * delta)
	position.y = _ground_y - hover
	super(delta)
	if brain.state == Brain.State.CHARGE and hover >= SAFE_HEIGHT:
		_hail_timer -= delta
		if _hail_timer <= 0.0:
			_hail_timer = HAIL_EVERY
			_drop_hail()


## Pure: how high he floats in each state.
static func hover_target(s: Brain.State) -> float:
	match s:
		Brain.State.DIZZY, Brain.State.HURT:
			return HOVER_DIZZY
		Brain.State.CALM:
			return 0.0
	return HOVER_HIGH


## Pure: is he too high to touch the ground below (nothing hurts her from him)?
static func is_airborne(h: float) -> bool:
	return h >= SAFE_HEIGHT


func _drop_hail() -> void:
	var hail := FallingRock.new()
	hail.warn_time = HAIL_WARN
	hail.fall_time = 0.2
	hail.radius = 70.0
	hail.color = Color("#cfe9ff")
	hail.warn_color = Color("#8ee3ff")
	get_parent().add_child(hail)
	hail.global_position = Vector2(global_position.x, _ground_y)


## While he flies high, touching him is impossible and harmless.
func _check_player_contact() -> void:
	if is_airborne(hover):
		return
	super()


func _draw() -> void:
	super()
	# Shadow on the ground under him: where he is, and where hail will fall.
	var k := clampf(1.0 - hover / (HOVER_HIGH * 1.4), 0.3, 1.0)
	draw_set_transform(Vector2(0, hover), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 110.0 * k, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
