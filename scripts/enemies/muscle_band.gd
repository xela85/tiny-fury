extends Node2D
## The beach boss's orange workout band (child of bodybuilder_boss.gd). The
## heroine grabs the handle trailing on the sand just by touching it, then
## runs away from him: the band stretches (thinner, redder, wobbly).
## Round 1 (tied to his fist): stretched to the max it SNAPS back by itself.
## Round 2 (tied to his belt): it holds her back like a slingshot; she lets
## go with JUMP, and it only works while his belly is soft (golden target +
## button bubble). If she gets bumped, she lets go.
## Origin = the boss's feet (it moves with him).

const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const HintSign := preload("res://scripts/level/hint_sign.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")

enum State { REST, HELD, WHIP, BACK }

## Pull this far (px, from the post) and the band snaps.
const MAX_STRETCH := 480.0
## She grabs the handle when her centre is this close to it.
const GRAB_RANGE := 70.0
## Round 2: letting go counts from this tension on.
const RELEASE_TENSION := 0.6
## His back fist, from his feet (px, sideways): what the stretch is measured
## from. The band itself is drawn from the boss's `tie_point()`.
const FIST_X := 50.0
## Middle of his belly, from his feet.
const BELLY := Vector2(0, -122)
## The handle trails on the sand behind him.
const HANDLE_REST := Vector2(175, -18)
## Where she holds it, from her centre.
const HAND := Vector2(0, -6)
## The handle slides on the sand when he turns around (px/s).
const HANDLE_SPEED := 1400.0
const WHIP_TIME := 0.25
const BACK_TIME := 0.5
const COLOR_LOOSE := Color("#ff9a2e")
const COLOR_TIGHT := Color("#ff3d3d")
const OUTLINE := Color("#7a2e12")

## Fired when the whip reaches the boss.
signal whipped
signal grabbed

var state := State.REST
var player: CharacterBody2D
## bodybuilder_boss.gd.
var boss: Node2D
## Handle position (global) while held / flying.
var handle := Vector2.ZERO
var _time := 0.0
var _state_time := 0.0
var _whip_from := Vector2.ZERO
var _good := true
var _was_hurt := false


## Pure: how stretched the band is, 0 (loose) .. 1 (snap!).
static func tension(tie_x: float, hand_x: float) -> float:
	return clampf(absf(hand_x - tie_x) / MAX_STRETCH, 0.0, 1.0)


## Pure: band thickness for a tension.
static func thickness(t: float) -> float:
	return lerpf(16.0, 6.0, t)


func _ready() -> void:
	handle = _rest()
	z_index = 5


func _physics_process(delta: float) -> void:
	_time += delta
	_state_time += delta
	match state:
		State.REST:
			handle = handle.move_toward(_rest(), HANDLE_SPEED * delta)
			if _can_grab():
				_set_state(State.HELD)
				grabbed.emit()
				Sfx.play("stretch")
				Fx.sparkle(handle, COLOR_LOOSE, 10)
		State.HELD:
			if not is_instance_valid(player) or _player_lost_grip():
				_set_state(State.BACK)
				_whip_from = handle
			else:
				handle = player.global_position + HAND
				if boss.call(&"needs_release"):
					_hold_her_back()
					if Input.is_action_just_pressed(Actions.JUMP):
						release()
				elif current_tension() >= 1.0:
					_snap(true)
		State.WHIP:
			var k := clampf(_state_time / WHIP_TIME, 0.0, 1.0)
			handle = _whip_from.lerp(_boss_spot(), k * k)
			if k >= 1.0:
				if _good:
					Fx.pop_text(_boss_spot() + Vector2(-130, 40), "CLAC !", COLOR_TIGHT)
					Fx.shake(12.0, 0.3)
				if is_instance_valid(boss):
					boss.call(&"whip_hit", _good)
				whipped.emit()
				_whip_from = handle
				_set_state(State.BACK)
		State.BACK:
			var k := clampf(_state_time / BACK_TIME, 0.0, 1.0)
			handle = _whip_from.lerp(_rest(), 1.0 - (1.0 - k) * (1.0 - k))
			if k >= 1.0:
				_set_state(State.REST)


func _process(_delta: float) -> void:
	queue_redraw()


## Round 2: she lets go. Too loose: nothing happens, she keeps the handle.
func release() -> void:
	if state == State.HELD and current_tension() >= RELEASE_TENSION:
		_snap(boss.call(&"is_open"))


## Round 2: stretched to the max, the band does not let her go any further.
func _hold_her_back() -> void:
	var dx := player.global_position.x - _tie_x()
	if absf(dx) <= MAX_STRETCH:
		return
	player.global_position.x = _tie_x() + signf(dx) * MAX_STRETCH
	if player.velocity.x * dx > 0.0:
		player.velocity.x = 0.0
	handle = player.global_position + HAND


## Is it the moment to press the button?
func shows_button() -> bool:
	return state == State.HELD and current_tension() >= RELEASE_TENSION \
			and boss.call(&"needs_release") and boss.call(&"is_open")


func current_tension() -> float:
	return tension(_tie_x(), handle.x) if state == State.HELD else 0.0


func _snap(good: bool) -> void:
	_good = good
	_whip_from = handle
	_set_state(State.WHIP)
	Sfx.play("snap")
	Fx.sparkle(handle, COLOR_LOOSE, 12)


func _can_grab() -> bool:
	if not is_instance_valid(player) or not is_instance_valid(boss) or not boss.call(&"band_ready"):
		return false
	if player.has_method(&"is_respawning") and player.call(&"is_respawning"):
		return false
	return player.global_position.distance_to(handle) <= GRAB_RANGE


## She lets go when she is hurt or respawning.
func _player_lost_grip() -> bool:
	if player.has_method(&"is_respawning") and player.call(&"is_respawning"):
		return true
	if _was_hurt:
		_was_hurt = false
		return true
	return false


## Called by the boss once `player` is set.
func watch_player() -> void:
	if is_instance_valid(player) and player.has_signal(&"hurt") and not player.is_connected(&"hurt", _on_player_hurt):
		player.connect(&"hurt", _on_player_hurt)


func _on_player_hurt(_a = null, _b = null) -> void:
	_was_hurt = state == State.HELD


func _set_state(s: State) -> void:
	state = s
	_state_time = 0.0


## -1 = he faces left (his sprite's natural facing), 1 = right.
func _facing() -> int:
	return boss.brain.facing if is_instance_valid(boss) else -1


func _tie_x() -> float:
	return global_position.x - (0.0 if boss.call(&"needs_release") else FIST_X * _facing())


func _rest() -> Vector2:
	return global_position + Vector2(-HANDLE_REST.x * _facing(), HANDLE_REST.y)


func _boss_spot() -> Vector2:
	return global_position + BELLY


func _draw() -> void:
	var tie := to_local(boss.call(&"tie_point"))
	var hand := to_local(handle)
	# The band: a soft curve that tightens and trembles as it stretches.
	var t := current_tension()
	var col := COLOR_LOOSE.lerp(COLOR_TIGHT, t * t)
	var sag := 60.0 * (1.0 - t) if state != State.WHIP else 0.0
	var wobble := sin(_time * 50.0) * 4.0 * t
	var mid := (tie + hand) / 2.0 + Vector2(0, sag + wobble)
	var pts := PackedVector2Array()
	for i in 17:
		var k := i / 16.0
		pts.append(tie.lerp(mid, k).lerp(mid.lerp(hand, k), k))
	var w := thickness(t)
	draw_polyline(pts, OUTLINE, w + 5.0, true)
	draw_polyline(pts, col, w, true)
	if boss.get(&"phase") != 0:
		# Tied around his belt.
		var half := Vector2(boss.call(&"belt_half_width"), 0)
		draw_line(tie - half, tie + half, OUTLINE, 19.0)
		draw_line(tie - half, tie + half, col, 14.0)
		if boss.call(&"needs_release") and boss.call(&"is_open"):
			_draw_target()
	# Handle.
	draw_circle(hand, 15, OUTLINE)
	draw_circle(hand, 11, Color("#ffd23a"))
	# While resting, a bouncy arrow says "grab me!".
	if state == State.REST and is_instance_valid(boss) and boss.call(&"band_ready"):
		var y := hand.y - 70.0 + 10.0 * sin(_time * 7.0)
		var a := PackedVector2Array([Vector2(hand.x - 12, y - 40), Vector2(hand.x + 12, y - 40), Vector2(hand.x + 12, y - 16),
			Vector2(hand.x + 28, y - 16), Vector2(hand.x, y + 10), Vector2(hand.x - 28, y - 16), Vector2(hand.x - 12, y - 16)])
		draw_colored_polygon(a, Color("#ffd93b"))
		a.append(a[0])
		draw_polyline(a, Color("#5a2a14"), 4.0, true)
	# Stretch gauge over her head.
	if state == State.HELD:
		var g := hand + Vector2(-50, -110)
		draw_rect(Rect2(g, Vector2(100, 14)), Color(0.2, 0.1, 0.1, 0.6))
		draw_rect(Rect2(g, Vector2(100 * t, 14)), col)
		draw_rect(Rect2(g, Vector2(100, 14)), OUTLINE, false, 3.0)
	if shows_button():
		_draw_button(hand + Vector2(0, -175))


## Soft belly: a pulsing golden target, "here!".
func _draw_target() -> void:
	var k := 1.0 + 0.12 * sin(_time * 10.0)
	for ring: Array in [[34.0, OUTLINE], [30.0, Color("#ffd93b")], [20.0, COLOR_TIGHT], [10.0, Color.WHITE]]:
		draw_circle(BELLY, ring[0] * k, ring[1])


## The jump button in a bubble over her head: let go now!
func _draw_button(c: Vector2) -> void:
	var r := 34.0 * (1.0 + 0.12 * sin(_time * 14.0))
	var colour := HintSign.button_color("A")
	if ButtonGlyph.draw_key(self, "A", c, r, colour):
		return
	draw_circle(c, r + 6.0, OUTLINE)
	draw_circle(c, r, colour)
	draw_string(ThemeDB.fallback_font, c + Vector2(-20, 15), "A", HORIZONTAL_ALIGNMENT_CENTER, 40, 42, Color.WHITE)
