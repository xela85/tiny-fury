extends "res://scripts/enemies/boss_base.gd"
## Beach boss: the Crab King. His shell is too hard to get dizzy by bumping
## into the wall ("Clac !"). Only a BIG WAVE washes him off his feet. A wave
## rolls over the sand every few seconds (a band + "Vague !" warns her): she
## jumps over it (otherwise it splashes her away, never hurts), and the crab
## is dizzy for her to jump on.

const Wave := preload("res://scripts/enemies/tidal_wave.gd")

const FIRST_WAVE_DELAY := 3.0
const WAVE_EVERY := 6.0

var _wave_timer := FIRST_WAVE_DELAY
var _wave_side := 1
var _arena_min := 0.0
var _arena_max := 0.0


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	_arena_min = min_x
	_arena_max = max_x


func _physics_process(delta: float) -> void:
	super(delta)
	if brain.is_waiting() or brain.is_calm():
		return
	_wave_timer -= delta
	if _wave_timer <= 0.0 and brain.is_dangerous() and not get_tree().get_nodes_in_group(&"waves").size() > 0:
		_wave_timer = WAVE_EVERY
		_send_wave()


func _send_wave() -> void:
	var wave := Wave.new()
	wave.add_to_group(&"waves")
	wave.direction = _wave_side
	wave.length = _arena_max - _arena_min
	wave.boss = self
	wave.player = _player
	get_parent().add_child(wave)
	wave.global_position = Vector2(_arena_min if _wave_side > 0 else _arena_max, global_position.y)
	_wave_side = -_wave_side


func _handle(events: Array[StringName]) -> void:
	var rest: Array[StringName] = []
	for ev in events:
		if ev == Brain.EV_BONK:
			_shake_off()
			continue
		rest.append(ev)
	super(rest)


## Bumping into the wall: his shell is hard, he just shakes it off.
func _shake_off() -> void:
	brain.state = Brain.State.IDLE
	brain.time_left = Brain.IDLE_TIME
	brain.next_attack = Brain.State.SCRATCH
	Fx.shake(4.0, 0.2)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 60), "Clac !", Color("#ff9f3b"))
