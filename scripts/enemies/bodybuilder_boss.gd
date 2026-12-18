extends "res://scripts/enemies/boss_base.gd"
## Beach boss: the Champion, a giant (but friendly) bodybuilder. He jogs back
## and forth and shows off his muscles; bumping a wall never makes him dizzy
## ("Même pas mal !"). The ONLY way to win: the orange workout band he trains
## with (muscle_band.gd). Its handle trails behind him: she grabs it and runs
## away to stretch it to the max (he stops and strains, "Vas-y, tire !"), and
## the band snaps back and whips him: CLAC! Three whips and he gives up, happy
## to get his plush dumbbell back.

const Band := preload("res://scripts/enemies/muscle_band.gd")

## A friendly jog, slower than the T-Rex's charge.
const JOG_SPEED := 240.0
## While she pulls, he slowly steps away from her (px/s).
const PULL_STEP_SPEED := 200.0

var band: Band


func _ready() -> void:
	super()
	brain.charge_speed = JOG_SPEED
	band = Band.new()
	band.name = "MuscleBand"
	band.boss = self
	add_child(band)


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	band.player = player
	band.watch_player()


## While she pulls his band he stops to watch and cheer her on (a gym
## coach at heart): no jogging, no bumping into her.
func _physics_process(delta: float) -> void:
	if band != null and band.state == Band.State.HELD and not brain.is_calm():
		if brain.state != Brain.State.IDLE:
			brain.state = Brain.State.IDLE
			brain.next_attack = Brain.State.SCRATCH
			Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 80), "Vas-y, tire !", Color("#ffd93b"))
		brain.time_left = Brain.IDLE_TIME
		if is_instance_valid(_player):
			# Back hand towards her: he steps away and pulls, so the band
			# stretches even when she is stuck against a wall.
			brain.facing = -Brain.facing_towards(brain.x, _player.global_position.x, brain.min_x, brain.max_x)
			brain.x = clampf(brain.x + brain.facing * PULL_STEP_SPEED * delta, brain.min_x, brain.max_x)
			global_position.x = brain.x
		_sprite.flip_h = brain.facing > 0
		if _sprite.animation != &"roar":
			_sprite.play(&"roar")
		return
	super(delta)


func start_fight() -> void:
	super()
	if band != null:
		band.show_hint()


## Can she grab his band? Only during the fight.
func band_ready() -> bool:
	return not brain.is_waiting() and not brain.is_calm()


## The band reached him: a hit, whatever he was doing.
func whip_hit() -> bool:
	if brain.is_calm() or brain.is_waiting():
		return false
	if not brain.is_vulnerable():
		brain.state = Brain.State.DIZZY
	_squash(Vector2(1.25, 0.8))
	return take_hit()


func _handle(events: Array[StringName]) -> void:
	var rest: Array[StringName] = []
	for ev in events:
		match ev:
			Brain.EV_BONK:
				_shrug()
			Brain.EV_SCRATCH:
				Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 80), "Hop hop !", Color("#ff9f3b"))
			Brain.EV_ROAR_WAVE:
				_show_off()
			_:
				rest.append(ev)
	super(rest)


## Bumping into the wall: no dizzy, he just shrugs.
func _shrug() -> void:
	brain.state = Brain.State.IDLE
	brain.time_left = Brain.IDLE_TIME
	brain.next_attack = Brain.State.SCRATCH
	Fx.shake(4.0, 0.2)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 80), "Même pas mal !", Color("#ff9f3b"))


## His "roar": a big flex with sparkles that gently pushes her back.
func _show_off() -> void:
	Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y - 40), Color("#fff27a"), 30)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 120), "Regarde mes muscles !", Color("#ffd93b"))
	Fx.shake(5.0, 0.4)
	_sfx("flex", 0.8)
	if is_instance_valid(_player):
		var push := Brain.roar_push(global_position.x, _player.global_position.x, ROAR_REACH * 0.5, ROAR_PUSH * 0.4)
		if push != Vector2.ZERO:
			_player.velocity = push
	roared.emit()
