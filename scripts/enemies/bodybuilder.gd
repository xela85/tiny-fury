extends "res://scripts/enemies/raptor.gd"
## Beach bodybuilder (scene: res://scenes/enemies/bodybuilder.tscn). Origin at
## his FEET. Walks proudly back and forth like a raptor (turns at walls and
## ledges) and, every few seconds, stops to flex his biceps with a sparkle and a
## "hmmmm-PF!". Standing still while flexing, he is the easiest target there is.

const WALK_SPEED := 70.0
## Taller than a raptor (must match scenes/enemies/bodybuilder.tscn).
const BODY_HEIGHT := 114.0
## One cycle: walk for FLEX_EVERY - FLEX_TIME seconds, then flex for FLEX_TIME.
const FLEX_EVERY := 3.6
const FLEX_TIME := 1.3
## He only grunts when the heroine is near (no sound spam from off-screen).
const SOUND_RANGE := 900.0

## Time in the walk/flex cycle; exported so levels can desync neighbours.
@export var cycle_offset := 0.0
var _time := 0.0
var _was_flexing := false


func _ready() -> void:
	super()
	_time = cycle_offset


## Pure: is he flexing at `time` seconds into his cycle?
static func is_flexing_at(time: float) -> bool:
	return fposmod(time, FLEX_EVERY) >= FLEX_EVERY - FLEX_TIME


func is_flexing() -> bool:
	return is_flexing_at(_time)


func _move(delta: float) -> void:
	_time += delta
	var flexing := is_flexing()
	if flexing != _was_flexing:
		_was_flexing = flexing
		_sprite.play(&"flex" if flexing else &"walk")
		if flexing:
			_show_off()
	super(delta)


func _speed() -> float:
	return 0.0 if is_flexing() else WALK_SPEED


func _centre() -> Vector2:
	return global_position + Vector2(0, -BODY_HEIGHT / 2.0)


func _show_off() -> void:
	var player := find_player()
	if player == null or player.global_position.distance_to(global_position) > SOUND_RANGE:
		return
	Fx.sparkle(_centre() + Vector2(0, -30), Color("#fff27a"), 10)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector2(1.12, 0.92), 0.12).set_trans(Tween.TRANS_BACK)
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Sfx.play("flex")
