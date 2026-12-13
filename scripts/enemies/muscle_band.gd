extends Node2D
## The beach boss's orange workout band (created by bodybuilder_boss.gd).
## One end is tied to a post in the middle of the arena, the other end has a
## handle lying on the sand. The heroine grabs the handle just by touching it,
## then runs away from the post: the band stretches (thinner, redder, wobbly).
## Stretched to the max, it SNAPS and whips the bodybuilder: "CLAC !".
## If she gets bumped while pulling, she lets go and the band springs back.
## Origin = foot of the post, on the ground.

enum State { REST, HELD, WHIP, BACK }

## Pull this far (px, from the post) and the band snaps.
const MAX_STRETCH := 560.0
## She grabs the handle when her centre is this close to it.
const GRAB_RANGE := 70.0
const POST_HEIGHT := 130.0
## The band is tied this high on the post; the handle rests beside it.
const TIE := Vector2(0, -POST_HEIGHT + 18.0)
const HANDLE_REST := Vector2(70, -18)
## Where she holds it, from her centre.
const HAND := Vector2(0, -6)
const WHIP_TIME := 0.25
const BACK_TIME := 0.5
const COLOR_LOOSE := Color("#ff9a2e")
const COLOR_TIGHT := Color("#ff3d3d")
const OUTLINE := Color("#7a2e12")
const HINT_TEXT := "Attrape l'élastique et tire !"

## Fired when the whip reaches the boss.
signal whipped
signal grabbed

var state := State.REST
var player: CharacterBody2D
## Node2D with `whip_hit()` and `is_alive()`.
var boss: Node2D
## Handle position (global) while held / flying.
var handle := Vector2.ZERO
var _time := 0.0
var _state_time := 0.0
var _whip_from := Vector2.ZERO
var _hint_shown := false
var _was_hurt := false


## Pure: how stretched the band is, 0 (loose) .. 1 (snap!).
static func tension(tie_x: float, hand_x: float) -> float:
	return clampf(absf(hand_x - tie_x) / MAX_STRETCH, 0.0, 1.0)


## Pure: band thickness for a tension.
static func thickness(t: float) -> float:
	return lerpf(16.0, 6.0, t)


func _ready() -> void:
	handle = global_position + HANDLE_REST
	z_index = 5


func _physics_process(delta: float) -> void:
	_time += delta
	_state_time += delta
	match state:
		State.REST:
			handle = global_position + HANDLE_REST
			if _can_grab():
				_set_state(State.HELD)
				grabbed.emit()
				Sfx.play("stretch")
				Fx.pop_text(handle + Vector2(0, -80), "Tire !", COLOR_LOOSE)
		State.HELD:
			if not is_instance_valid(player) or _player_lost_grip():
				_set_state(State.BACK)
				_whip_from = handle
			else:
				handle = player.global_position + HAND
				if tension(_tie().x, handle.x) >= 1.0:
					_snap()
		State.WHIP:
			var k := clampf(_state_time / WHIP_TIME, 0.0, 1.0)
			handle = _whip_from.lerp(_boss_spot(), k * k)
			if k >= 1.0:
				Fx.pop_text(_boss_spot() + Vector2(-130, 40), "CLAC !", COLOR_TIGHT)
				Fx.shake(12.0, 0.3)
				if is_instance_valid(boss):
					boss.call(&"whip_hit")
				whipped.emit()
				_whip_from = handle
				_set_state(State.BACK)
		State.BACK:
			var k := clampf(_state_time / BACK_TIME, 0.0, 1.0)
			handle = _whip_from.lerp(global_position + HANDLE_REST, 1.0 - (1.0 - k) * (1.0 - k))
			if k >= 1.0:
				_set_state(State.REST)
	queue_redraw()


func show_hint() -> void:
	if _hint_shown:
		return
	_hint_shown = true
	Fx.pop_text(global_position + Vector2(0, -POST_HEIGHT - 90), HINT_TEXT, Color("#ffd93b"))


func current_tension() -> float:
	return tension(_tie().x, handle.x) if state == State.HELD else 0.0


func _snap() -> void:
	_whip_from = handle
	_set_state(State.WHIP)
	Sfx.play("snap")
	Fx.sparkle(handle, COLOR_LOOSE, 12)


func _can_grab() -> bool:
	if not is_instance_valid(player) or not is_instance_valid(boss) or not boss.call(&"is_alive"):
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


func _tie() -> Vector2:
	return global_position + TIE


func _boss_spot() -> Vector2:
	if is_instance_valid(boss):
		return boss.global_position + Vector2(0, -150)
	return _tie()


func _draw() -> void:
	var tie := TIE
	var hand := to_local(handle)
	# Wooden post with a metal ring.
	draw_rect(Rect2(-12, -POST_HEIGHT, 24, POST_HEIGHT), Color("#b9773f"))
	draw_rect(Rect2(-12, -POST_HEIGHT, 24, POST_HEIGHT), Color("#6b3a1a"), false, 4.0)
	draw_circle(Vector2(0, -POST_HEIGHT), 16, Color("#b9773f"))
	draw_arc(Vector2(0, -POST_HEIGHT), 16, 0, TAU, 24, Color("#6b3a1a"), 4.0)
	draw_arc(tie, 10, 0, TAU, 20, Color("#c9d2dc"), 5.0)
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
	# Handle.
	draw_circle(hand, 15, OUTLINE)
	draw_circle(hand, 11, Color("#ffd23a"))
	# While resting, a bouncy arrow says "grab me!".
	if state == State.REST and is_instance_valid(boss) and boss.call(&"is_alive"):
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
