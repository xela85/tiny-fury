extends "res://scripts/enemies/trex_boss.gd"
## Ice boss (banquise). His own trick: he SLIDES on the ice. After the
## scratching warning he toboggans across the arena, bounces off the wall
## (ice shards, "Ricochet !") and slides back to the other wall before he
## gets dizzy: two passes to jump over, the second one is the last.

const RICOCHETS := 1
const SLIDE_SPEED := 400.0
const ICE := Color(0.7, 0.92, 1.0, 0.9)

var _bounces_left := RICOCHETS


func _ready() -> void:
	super()
	brain.charge_speed = SLIDE_SPEED
	_dust.color = ICE


func _handle(events: Array[StringName]) -> void:
	var rest: Array[StringName] = []
	for ev in events:
		if ev == Brain.EV_SCRATCH:
			_bounces_left = RICOCHETS
		if ev == Brain.EV_BONK and should_ricochet(_bounces_left, brain.hits):
			_ricochet()
			continue
		rest.append(ev)
	super(rest)


func _ricochet() -> void:
	_bounces_left -= 1
	brain.state = Brain.State.CHARGE
	brain.time_left = Brain.CHARGE_MAX_TIME
	brain.facing = -brain.facing
	Fx.shake(6.0, 0.25)
	Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y * 0.5), ICE, 30)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 60), "Ricochet !", Color("#8ee3ff"))
	_dust.emitting = true


## Pure: does a wall bump send him sliding back (instead of dizzy)?
static func should_ricochet(bounces_left: int, _hits: int) -> bool:
	return bounces_left > 0
