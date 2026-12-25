extends Node2D
## Swinging jungle vine, world 1's signature mechanic (docs/LEVEL_DESIGN.md).
## The node's origin is the hook at the top. The vine swings by itself;
## touching its lower part while in the air grabs it, A lets go with a push
## forward and up, down lets go without a push. Very forgiving: the release
## always sends her the way she faces, whatever the swing does, and a child
## who just holds the stick forward is let go automatically near the forward
## end of the swing (issue #80). A blinking A button shows near her hands
## while she hangs. Painted, moved in code.

signal grabbed
signal released

const Cull := preload("res://scripts/fx/cull.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")

## Hand-to-rope distance (px) that still grabs it: very generous.
const GRAB_RADIUS := 72.0
## Only the lower part of the rope can be grabbed (fraction of its length).
const GRAB_FROM := 0.4
## Her hands are on the rope; her body centre hangs this far below them.
const HANG_OFFSET := 48.0
## After a release the same vine can't grab her again for this long (s).
const REGRAB_DELAY := 0.5
const RELEASE_BOOST := 1.15
## Horizontal push of a release, at least (px/s), towards where she faces.
const MIN_RELEASE_SPEED := 300.0
const RELEASE_LIFT := -820.0
## Auto-release: she hangs at least this long (s) before it can happen...
const AUTO_RELEASE_MIN_HANG := 0.4
## ...and the swing must be this far (fraction of the amplitude) toward the
## held direction, still moving that way.
const AUTO_RELEASE_SWING := 0.55
## Colour of the A button on the hint signs.
const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const A_BUTTON := Color("#3fbf4a")
const BRANCH := preload("res://assets/ai/objets/branch.png")
const ROPE := preload("res://assets/ai/objets/rope.png")
const TUFT := preload("res://assets/ai/objets/tuft.png")
const LEAF := preload("res://assets/ai/objets/leaf.png")
const ROPE_DARK := Color("#2f5a1a")
const LEAF_COLOR := Color("#7cc843")

## Rope length (px), swing amplitude (rad), round trip (s), start (0..1).
@export var length := 224.0
@export var amplitude := deg_to_rad(35.0)
@export var period := 2.4
@export var phase := 0.0

var time := 0.0
var angle := 0.0
## Angular speed (rad/s), positive when swinging to the right.
var omega := 0.0
## The heroine while she hangs here, else null.
var rider: CharacterBody2D = null
var _grab_r := 0.0
var _cooldown := 0.0
var _hang_time := 0.0


func _ready() -> void:
	add_to_group(&"vines")
	_update_swing(0.0)


func _physics_process(delta: float) -> void:
	_update_swing(delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	if rider != null:
		_carry()
	else:
		_try_grab()
	if Cull.on_screen(self, length + 600.0):
		queue_redraw()


func _update_swing(delta: float) -> void:
	time += delta
	angle = swing_angle(time, amplitude, period, phase)
	omega = swing_speed(time, amplitude, period, phase)


## Pure: the angle (rad, 0 = straight down, positive = to the right).
static func swing_angle(t: float, amp: float, per: float, ph: float) -> float:
	return amp * sin(TAU * (t / per + ph))


## Pure: the angular speed (rad/s) matching swing_angle().
static func swing_speed(t: float, amp: float, per: float, ph: float) -> float:
	return amp * TAU / per * cos(TAU * (t / per + ph))


## Pure: the point at distance `r` down the rope, relative to the hook.
static func rope_point(a: float, r: float) -> Vector2:
	return Vector2(sin(a), cos(a)) * r


## Pure: the velocity of that point.
static func tangent_velocity(a: float, w: float, r: float) -> Vector2:
	return Vector2(cos(a), -sin(a)) * w * r


## Pure: her velocity when she lets go with A. The swing's speed counts when it
## goes her way, but she always gets at least MIN_RELEASE_SPEED forward and a
## jump upward: a child can press A at any moment.
static func release_velocity(tangent: Vector2, facing: int) -> Vector2:
	var forward := maxf(MIN_RELEASE_SPEED, tangent.x * float(facing) * RELEASE_BOOST)
	return Vector2(forward * float(facing), RELEASE_LIFT)


## Pure: distance along the rope of the grabbable point nearest to `hand`
## (relative to the hook), or -1 if the hand is too far from the rope.
static func grab_distance(hand: Vector2, a: float, rope_length: float) -> float:
	var dir := Vector2(sin(a), cos(a))
	var along := clampf(hand.dot(dir), rope_length * GRAB_FROM, rope_length)
	if hand.distance_to(dir * along) > GRAB_RADIUS:
		return -1.0
	return along


## Pure: a good moment for a bot to let go towards the right (swinging right,
## past the bottom).
static func is_good_release(a: float, w: float) -> bool:
	return w > 0.0 and a > 0.0


## Pure: let go by itself? `held` is the stick direction (-1, 0, 1). True once
## she has hung `hang_time` >= AUTO_RELEASE_MIN_HANG and the swing is well
## toward `held` and still going that way: the best launch, at most one swing
## after she starts holding.
static func should_auto_release(held: float, hang_time: float, a: float, w: float, amp: float) -> bool:
	if held == 0.0 or hang_time < AUTO_RELEASE_MIN_HANG:
		return false
	var d := signf(held)
	return a * d >= amp * AUTO_RELEASE_SWING and w * d > 0.0


func _try_grab() -> void:
	if _cooldown > 0.0 or not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as CharacterBody2D
		if player == null or player.is_on_floor() or player.get(&"hanging_on") != null:
			continue
		if player.has_method(&"is_respawning") and player.call(&"is_respawning"):
			continue
		var hand := player.global_position - global_position + Vector2(0, -HANG_OFFSET)
		var r := grab_distance(hand, angle, length)
		if r < 0.0:
			continue
		rider = player
		_grab_r = r
		_hang_time = 0.0
		player.set(&"hanging_on", self)
		_carry()
		Sfx.play("stretch")
		Fx.sparkle(player.global_position + Vector2(0, -HANG_OFFSET), LEAF_COLOR, 10)
		grabbed.emit()
		return


func _carry() -> void:
	if not is_instance_valid(rider) or rider.get(&"hanging_on") != self:
		_let_go(false)
		return
	rider.global_position = global_position + rope_point(angle, _grab_r) + Vector2(0, HANG_OFFSET)
	rider.velocity = tangent_velocity(angle, omega, _grab_r)
	_hang_time += get_physics_process_delta_time()
	if not rider.get(&"controls_enabled"):
		return
	var dir := Input.get_axis(Actions.MOVE_LEFT, Actions.MOVE_RIGHT)
	if dir != 0.0:
		rider.set(&"facing", int(signf(dir)))
	if Input.is_action_just_pressed(Actions.JUMP):
		_let_go(true)
	elif _may_auto_release() and should_auto_release(dir, _hang_time, angle, omega, amplitude):
		_let_go(true)
	elif Input.is_action_just_pressed(Actions.MOVE_DOWN):
		_let_go(false)


## Hooks for special vines (the T-Rex's, scripts/enemies/trex/fruit_vine.gd).
func _may_auto_release() -> bool:
	return true


func _shows_button() -> bool:
	return rider != null


func _let_go(push: bool) -> void:
	var player := rider
	rider = null
	_cooldown = REGRAB_DELAY
	if not is_instance_valid(player):
		return
	if player.get(&"hanging_on") == self:
		player.set(&"hanging_on", null)
	if push:
		player.velocity = release_velocity(player.velocity, int(player.get(&"facing")))
		player.emit_signal(&"jumped")
	released.emit()


func _draw() -> void:
	var tip := rope_point(angle, length)
	var bend := Vector2(cos(angle), -sin(angle)) * (omega * -6.0)
	var points := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		points.append(tip * t + bend * sin(PI * t))
	# The branch it hangs from, with a tuft of leaves at each end.
	draw_set_transform(Vector2(-4, -2), 0.1)
	draw_texture_rect(BRANCH, Rect2(-92, -15, 184, 30), false)
	draw_set_transform(Vector2.ZERO)
	for tuft: Vector2 in [Vector2(-92, -14), Vector2(84, 6)]:
		draw_texture_rect(TUFT, Rect2(tuft - Vector2(32, 31), Vector2(64, 62)), false)
	draw_circle(Vector2.ZERO, 8.0, ROPE_DARK)
	# The vine, one painted piece per segment so it bends.
	for i in points.size() - 1:
		var step := points[i + 1] - points[i]
		draw_set_transform(points[i], step.angle())
		draw_texture_rect(ROPE, Rect2(-2, -7, step.length() + 4.0, 14), false)
	for i in range(2, 13, 2):
		var side := 1.0 if i % 4 == 0 else -1.0
		draw_set_transform(points[i], 0.45 * side, Vector2(side, 1))
		draw_texture_rect(LEAF, Rect2(1, -7, 28, 14), false)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(TUFT, Rect2(tip - Vector2(12, 12), Vector2(24, 24)), false)
	if _shows_button():
		# Blinking A button above her hands: "press A to jump off".
		var pulse := 0.6 + 0.4 * sin(time * 8.0)
		var at := rope_point(angle, _grab_r) + Vector2(0, -40)
		if ButtonGlyph.draw_key(self, "A", at, 15.0, A_BUTTON, pulse):
			return
		draw_circle(at, 17.0 * (0.9 + 0.1 * pulse), Color(0.1, 0.1, 0.1, 0.8 * pulse))
		draw_circle(at, 14.0 * (0.9 + 0.1 * pulse), Color(A_BUTTON, pulse))
		draw_string(ThemeDB.fallback_font, at + Vector2(-6, 7), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, pulse))
