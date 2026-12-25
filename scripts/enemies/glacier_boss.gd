extends "res://scripts/enemies/boss_base.gd"
## Ice boss: the sled race. The Yéti rides his sled ahead of her on the snow
## run (sled_track.gd), she follows on her skis. She catches up with him by:
## - ramps: each one throws her up and gives a burst of speed;
## - his own ice blocks: a scream or a jump sends them back at him.
## A snowman she bumps into slows her down a little. Once caught (the gap is
## closed), his sled spins, he is dizzy and she jumps on his head. Then he
## speeds away and the next round is livelier. Three hits and he is calm.
## Nothing here ever costs a heart.

const SledBlock := preload("res://scripts/enemies/sled_block.gd")
const SledTrack := preload("res://scripts/fx/sled_track.gd")
const Snowman := preload("res://scripts/enemies/glacier/race_snowman.gd")
const PowerCue := preload("res://scripts/enemies/nuagosaure/power_cue.gd")
const SLED_BACK := preload("res://assets/ai/glacier/race/sled_back.png")
const SLED_FRONT := preload("res://assets/ai/glacier/race/sled_front.png")

enum Phase { INTRO, RACE, CAUGHT }
## What comes along the run.
enum Item { RAMP, BUMPS, SNOWMAN, BLOCK }

## One course per round, looped until he is caught: first the ramps, then his
## blocks, then everything faster.
const COURSES: Array = [
	[Item.RAMP, Item.BUMPS, Item.RAMP, Item.SNOWMAN, Item.RAMP],
	[Item.BLOCK, Item.BUMPS, Item.BLOCK, Item.RAMP, Item.SNOWMAN],
	[Item.BLOCK, Item.SNOWMAN, Item.BLOCK, Item.RAMP, Item.BLOCK, Item.BUMPS],
]
## Seconds between two items, per round.
const ITEM_EVERY: Array[float] = [1.5, 1.6, 1.35]
const FIRST_ITEM := 0.4
## How much of the gap (1 = far ahead, 0 = caught) each thing closes.
const RAMP_GAIN := 0.34
const BLOCK_GAIN := 0.34
const SNOWMAN_LOSS := 0.15
## He gets away if she does not jump on him in time: but not far.
const GAP_AFTER_ESCAPE := 0.5
## Where he rides (px from the arena's left edge), far ahead and caught.
const FAR_X := 1690.0
const NEAR_X := 1080.0
const RIDE_SPEED := 620.0
const CAUGHT_TIME := 6.0
const CAUGHT_PACE := 0.45
## The red "!" before he throws (s).
const THROW_WARNING := 0.55
## His blocks land this far in front of him (px).
const THROW_REACH := 430.0
const GRAVITY := 2200.0
const MAX_CLIMB := 620.0
const SLED_SCALE := 0.5
## Signs over his head go this much higher than in boss_base.gd (hat + sled).
const SIGN_LIFT := -72.0

var phase := Phase.INTRO
var phase_time := 0.0
var gap := 1.0
## Blocks sent back so far (the X bubble helps until the first one).
var returned := 0
var _item_t := FIRST_ITEM
var _item_i := 0
var _throw_t := -1.0
var _ground_y := 0.0
var _left := 0.0
var _vy := 0.0
var _in_air := false
var _snow_y := 0.0
var _tilt := 0.0
var _track: SledTrack
var _cue: PowerCue


func _ready() -> void:
	super()
	_make_sled()
	_cue = PowerCue.new()
	_cue.name = "PowerCue"
	_cue.top_level = true
	add_child(_cue)


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	_ground_y = global_position.y
	_snow_y = _ground_y
	_left = max_x - (SledTrack.WIDTH - 120.0)
	if _track == null:
		_track = SledTrack.new()
		_track.name = "SledTrack"
		_track.ramp_taken.connect(_on_ramp_taken)
		get_parent().add_child(_track)
		_track.global_position = Vector2(_left, _ground_y)
		# Snow behind him, and behind everything that rides on it.
		get_parent().move_child(_track, 0)


## Pure: where he rides for a gap (px from the arena's left edge).
static func ride_x(g: float) -> float:
	return lerpf(NEAR_X, FAR_X, clampf(g, 0.0, 1.0))


## Pure: the item number `i` of a round.
static func item_for(round_index: int, i: int) -> int:
	var course: Array = COURSES[mini(round_index, COURSES.size() - 1)]
	return course[i % course.size()]


func _physics_process(delta: float) -> void:
	var was_intro := phase == Phase.INTRO
	if was_intro or brain.is_calm() or brain.is_waiting():
		super(delta)
		if _track != null and not brain.is_waiting():
			_ride_snow(delta)
		if was_intro and brain.state == Brain.State.IDLE:
			_race(1.0)
		return
	phase_time += delta
	_wobble_time += delta
	match phase:
		Phase.RACE:
			_race_step(delta)
		Phase.CAUGHT:
			if brain.state == Brain.State.HURT:
				brain.time_left -= delta
				if brain.time_left <= 0.0:
					_race(1.0)
			elif phase_time >= CAUGHT_TIME:
				_race(GAP_AFTER_ESCAPE)
	var goal := _left + ride_x(gap)
	if phase == Phase.RACE:
		goal += sin(_wobble_time * 1.7) * 18.0
	var near := clampf(absf(goal - global_position.x) / 120.0, 0.12, 1.0)
	global_position.x = move_toward(global_position.x, goal, RIDE_SPEED * near * delta)
	brain.x = global_position.x
	if phase == Phase.CAUGHT:
		_check_player_contact()
	_update_sprite()
	_show_signal(delta)
	_ride_snow(delta)
	_update_cue()
	queue_redraw()


func _race_step(delta: float) -> void:
	# (The gap closes when she lands from the ramp or the block breaks.)
	if gap <= 0.0 and absf(global_position.x - _left - ride_x(0.0)) < 25.0:
		_caught()
		return
	if gap > 0.0:
		_item_t -= delta
		if _item_t <= 0.0:
			_item_t += ITEM_EVERY[mini(brain.hits, ITEM_EVERY.size() - 1)]
			_send(item_for(brain.hits, _item_i))
			_item_i += 1
	if _throw_t >= 0.0:
		_throw_t -= delta
		if _throw_t < 0.0 and gap > 0.0:
			_throw()


func _send(item: int) -> void:
	match item:
		Item.RAMP:
			_track.add_ramp()
		Item.BUMPS:
			_track.add_bump()
		Item.SNOWMAN:
			var man := Snowman.new()
			man.track = _track
			man.s = _track.scroll + SledTrack.SPAWN_X
			man.bumped.connect(_on_snowman_bumped)
			get_parent().add_child(man)
		Item.BLOCK:
			_throw_t = THROW_WARNING
			_sfx("roar", 1.6)


## He speeds away: a new round, or a second chance.
func _race(from_gap: float) -> void:
	phase = Phase.RACE
	phase_time = 0.0
	gap = from_gap
	brain.state = Brain.State.HURT # neither dizzy nor dangerous
	brain.facing = -1
	_item_t = FIRST_ITEM
	_item_i = 0
	_throw_t = -1.0
	if _track != null:
		_track.racing = true
		_track.pace = 1.0
	_sfx("whoosh", 0.8)


## Closer! (or further, with a negative gain)
func _gain(amount: float) -> void:
	if phase != Phase.RACE:
		return
	gap = clampf(gap - amount, 0.0, 1.0)
	if gap < 0.05:
		gap = 0.0


func _on_ramp_taken() -> void:
	if phase != Phase.RACE:
		return
	_gain(RAMP_GAIN)
	if is_instance_valid(_player):
		Fx.sparkle(_player.global_position + Vector2(0, 50), Color("#ffd93b"), 18)
	_sfx("whoosh", 1.0)
	_sfx("star", 1.2 + 0.4 * (1.0 - gap))


func _on_snowman_bumped() -> void:
	_gain(-SNOWMAN_LOSS)


func _throw() -> void:
	var block := SledBlock.new()
	block.track = _track
	block.start = global_position + Vector2(-90, -150)
	block.land_x = global_position.x - _left - THROW_REACH
	block.target = func() -> Vector2: return global_position + Vector2(-20, -110)
	get_parent().add_child(block)
	block.global_position = block.start
	block.reset_physics_interpolation()
	block.sent_back.connect(_on_block_sent_back)
	block.landed.connect(_on_block_landed)
	_squash(Vector2(1.1, 0.9))
	_sfx("jump", 1.3)


func _on_block_sent_back() -> void:
	returned += 1


## His own block on his head.
func _on_block_landed() -> void:
	if phase != Phase.RACE or brain.is_calm():
		return
	_gain(BLOCK_GAIN)
	Fx.flash(_sprite)
	Fx.shake(8.0, 0.2)
	Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y), Color("#bff4ff"), 20)
	_squash(Vector2(1.2, 0.8))
	_sfx("boss_hit", 1.2)
	_vy = minf(_vy, -320.0) # the sled jolts
	_in_air = true


func _caught() -> void:
	phase = Phase.CAUGHT
	phase_time = 0.0
	brain.state = Brain.State.DIZZY
	brain.time_left = CAUGHT_TIME
	_throw_t = -1.0
	_clear_run()
	_track.racing = false
	_track.pace = CAUGHT_PACE
	Fx.shake(BONK_SHAKE, 0.4)
	Fx.sparkle(global_position + Vector2(0, -40), Color("#e8f8ff"), 30)
	_sfx("land", 0.5)
	_sfx("boing", 0.8)


## Nothing left in the way of her jump.
func _clear_run() -> void:
	_track.clear_ahead()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is SledBlock:
			(e as SledBlock).call(&"_poof")
		elif e is Snowman:
			(e as Snowman).burst()


## Only on his head while he is caught.
func take_hit() -> bool:
	if phase != Phase.CAUGHT or not super():
		return false
	if brain.is_calm():
		_cue.show_kind("")
		_clear_run()
		_track.stop()
	return true


# --- On the snow --------------------------------------------------------------

## His runners stay on the snow; a ramp sends him flying a little.
func _ride_snow(delta: float) -> void:
	var x := global_position.x - _left
	var snow := _ground_y
	var slope := 0.0
	if is_instance_valid(_track):
		snow -= _track.height_at(x)
		slope = _track.slope_at(x)
	var climb := (snow - _snow_y) / delta
	_snow_y = snow
	if _in_air:
		_vy += GRAVITY * delta
		global_position.y += _vy * delta
	elif climb > 900.0 and _vy < -100.0:
		_in_air = true # over the lip
	else:
		global_position.y = snow
		_vy = maxf(climb, -MAX_CLIMB)
	if _in_air and global_position.y >= snow:
		global_position.y = snow
		_in_air = false
		_vy = 0.0
		_squash(Vector2(1.08, 0.92))
		Fx.sparkle(global_position, Color("#e8f8ff"), 6)
	var lean := clampf(_vy / 3000.0, -0.2, 0.2) if _in_air else slope
	_tilt = lerpf(_tilt, lean, minf(1.0, delta * 14.0))
	_visual.rotation += _tilt


func _update_sprite() -> void:
	if phase != Phase.RACE:
		super()
		return
	_sprite.flip_h = false # looks back at her
	_sprite.speed_scale = 1.0
	var anim := &"roar" if _throw_t >= 0.0 else &"idle"
	if _sprite.animation != anim:
		_sprite.play(anim)


func current_signal() -> StringName:
	if phase == Phase.RACE:
		return SIGNAL_WARNING if _throw_t >= 0.0 else SIGNAL_NONE
	return super()


## The X bubble over the block that comes, until she has sent one back.
func _update_cue() -> void:
	var block: SledBlock = null
	if returned == 0 and phase == Phase.RACE:
		for e in get_tree().get_nodes_in_group(&"enemies"):
			if e is SledBlock and (e as SledBlock).is_alive():
				block = e as SledBlock
	_cue.show_kind(PowerCue.SCREAM if block != null else "")
	if block != null:
		_cue.global_position = block.global_position + Vector2(0, -190)


func _draw() -> void:
	draw_set_transform(Vector2(0, SIGN_LIFT))
	super()


## His blue sled: one picture behind him, one in front (his paws are inside).
func _make_sled() -> void:
	for tex: Texture2D in [SLED_BACK, SLED_FRONT]:
		var part := Sprite2D.new()
		part.name = "SledBack" if tex == SLED_BACK else "SledFront"
		part.texture = tex
		part.scale = Vector2.ONE * SLED_SCALE
		# Runner bottoms on the origin.
		part.position = Vector2(10, 5)
		part.offset = Vector2(0, -90)
		_visual.add_child(part)
		if tex == SLED_BACK:
			_visual.move_child(part, 0)
