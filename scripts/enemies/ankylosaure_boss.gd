extends "res://scripts/enemies/trex_boss.gd"
## Volcano boss: the Ankylosaurus. His own trick: ROCKS FALL where she stands
## (a pulsing orange circle warns her, she just steps aside). The rock stays
## as a boulder. If he charges towards a boulder he bumps into it and gets
## dizzy early (and longer): "lure him into the boulder, then jump on him".

const FallingRock := preload("res://scripts/enemies/falling_rock.gd")

const FIRST_ROCK_DELAY := 1.5
const ROCK_EVERY := 3.2
const ROCK_MARGIN := 200.0
## He stops this far before the boulder (px).
const BOULDER_GAP := 110.0
const BOULDER_STAYS := 7.0
const BOULDER_DIZZY := 6.0

var _rock_timer := FIRST_ROCK_DELAY
var _boulder: Node2D
var _arena_min := 0.0
var _arena_max := 0.0
var _limited_by_boulder := false


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	_arena_min = min_x
	_arena_max = max_x


func _physics_process(delta: float) -> void:
	super(delta)
	if brain.is_waiting() or brain.is_calm() or not is_instance_valid(_player):
		return
	_rock_timer -= delta
	if _rock_timer <= 0.0 and not is_instance_valid(_boulder) and brain.is_dangerous():
		_rock_timer = ROCK_EVERY
		_drop_rock(_player.global_position.x)


func _drop_rock(player_x: float) -> void:
	var rock := FallingRock.new()
	rock.stays = BOULDER_STAYS
	rock.radius = 90.0
	rock.warn_color = Color("#ff6b3b")
	var parent := get_parent()
	parent.add_child(rock)
	rock.global_position = Vector2(clampf(player_x, _arena_min + ROCK_MARGIN, _arena_max - ROCK_MARGIN), global_position.y)
	rock.landed.connect(_on_rock_landed)
	_boulder = rock


func _on_rock_landed(rock: Node2D) -> void:
	_boulder = rock
	Fx.pop_text(rock.global_position + Vector2(0, -150), "Un rocher !", Color("#ffb43b"))


func _handle(events: Array[StringName]) -> void:
	super(events)
	for ev in events:
		if ev == Brain.EV_CHARGE:
			_aim_at_boulder()
		elif ev == Brain.EV_BONK and _limited_by_boulder:
			_limited_by_boulder = false
			brain.min_x = _arena_min
			brain.max_x = _arena_max
			brain.time_left = BOULDER_DIZZY
			if is_instance_valid(_boulder) and _boulder.has_method(&"pop"):
				_boulder.call(&"pop")
			Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 130), "CRAC !", Color("#ff9f3b"))


## If a boulder lies ahead, the charge ends against it.
func _aim_at_boulder() -> void:
	if not is_instance_valid(_boulder):
		return
	var limit := boulder_limit(brain.x, brain.facing, _boulder.global_position.x, BOULDER_GAP)
	if is_nan(limit):
		return
	_limited_by_boulder = true
	if brain.facing > 0:
		brain.max_x = limit
	else:
		brain.min_x = limit


## Pure: where a charge towards `boulder_x` must stop (NAN if the boulder is
## behind him or too close to be in his way).
static func boulder_limit(boss_x: float, facing: int, boulder_x: float, gap: float) -> float:
	var ahead := (boulder_x - boss_x) * facing
	if ahead <= gap:
		return NAN
	return boulder_x - facing * gap
