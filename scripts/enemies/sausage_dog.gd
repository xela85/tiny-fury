extends "res://scripts/enemies/raptor.gd"
## Volcano sausage dog (scene: res://scenes/enemies/sausage_dog.tscn): a
## dachshund whose middle is a real sausage. Origin at its FEET. Trots like a
## raptor (never falls off a ledge); when it sees the heroine in front of it, it
## stops to bark "wouf-wouf!", makes a short happy dash, then sits panting
## for a moment (an easy time to stomp it).

enum State { TROT, BARK, DASH, PANT }

const TROT_SPEED := 80.0
const DASH_SPEED := 210.0
const BARK_TIME := 0.6
const DASH_TIME := 0.8
const PANT_TIME := 1.4
## It notices the heroine this far ahead (px), on about the same level.
const SEE_RANGE := 360.0
const SEE_HEIGHT := 96.0

var state := State.TROT
var _state_time := 0.0


## Pure: does a dog at `pos` facing `dir` see the heroine at `player_pos`?
static func sees(dir: int, pos: Vector2, player_pos: Vector2) -> bool:
	var dx := (player_pos.x - pos.x) * dir
	return dx > 0.0 and dx <= SEE_RANGE and absf(player_pos.y - pos.y) <= SEE_HEIGHT


## Pure: state after `elapsed` seconds in `current`.
static func next_state(current: State, elapsed: float, sees_player: bool) -> State:
	match current:
		State.TROT:
			return State.BARK if sees_player else State.TROT
		State.BARK:
			return State.DASH if elapsed >= BARK_TIME else State.BARK
		State.DASH:
			return State.PANT if elapsed >= DASH_TIME else State.DASH
		State.PANT:
			return State.TROT if elapsed >= PANT_TIME else State.PANT
	return State.TROT


## Pure: walking speed in a state.
static func speed_in(s: State) -> float:
	match s:
		State.TROT:
			return TROT_SPEED
		State.DASH:
			return DASH_SPEED
	return 0.0


func _move(delta: float) -> void:
	_state_time += delta
	var player := find_player()
	var seen := player != null and not player.is_respawning() \
		and sees(direction, global_position, player.global_position)
	var next := next_state(state, _state_time, seen)
	if next != state:
		_enter(next)
	super(delta)


func _speed() -> float:
	return speed_in(state)


func _enter(next: State) -> void:
	state = next
	_state_time = 0.0
	match next:
		State.BARK:
			_sprite.play(&"bark")
			Sfx.play("bark")
			var tween := create_tween()
			tween.tween_property(_visual, "scale", Vector2(0.9, 1.12), 0.1)
			tween.tween_property(_visual, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		State.DASH:
			_sprite.play(&"walk")
			_sprite.speed_scale = 2.2
			Fx.sparkle(global_position + Vector2(-direction * 20, -8), Color("#ffe0b0"), 6)
		State.PANT:
			_sprite.play(&"bark")
			_sprite.speed_scale = 1.0
		State.TROT:
			_sprite.play(&"walk")
			_sprite.speed_scale = 1.0
