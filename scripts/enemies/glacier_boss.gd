extends "res://scripts/enemies/trex_boss.gd"
## Ice boss: the sled race. The Yéti rides his sled down the big slope, far
## ahead of her (small, high up in the distance: out of reach) and throws ice
## blocks back at her. Each block she breaks (scream X, or jump on it) brings
## him a bit closer. After BLOCKS_NEEDED blocks he is caught: his sled skids
## right next to her, he is dizzy and she jumps on his head. Then he speeds
## away again. Three hits and he is calm. A block that bumps into her only
## pushes her back a little; nothing bad ever happens.

const SledBlock := preload("res://scripts/enemies/sled_block.gd")
const SledTrack := preload("res://scripts/fx/sled_track.gd")

enum Phase { INTRO, FAR, COME, CAUGHT, LEAVE }

const BLOCKS_NEEDED := 3
const THROW_EVERY := 2.3
const FIRST_THROW := 1.0
## Far away: small and high up the slope (px above the ground).
const FAR_SCALE := 0.55
const FAR_RISE := 330.0
## Each broken block: this much closer (scale and height move towards near).
const COME_TIME := 0.9
const LEAVE_TIME := 0.8
const CAUGHT_TIME := 5.5
## Where he is caught / runs away, from the right end of his run (px).
const NEAR_BACK := 260.0
const FAR_BACK := 120.0
## Blocks land this far from the right end of his run (px).
const LAND_BACK := 420.0
const SLED := Color("#4a7fd0")
const SLED_DARK := Color("#1f3a66")

var phase := Phase.INTRO
var phase_time := 0.0
var caught_blocks := 0
var _throw_t := FIRST_THROW
var _ground_y := 0.0
var _from := Vector2.ZERO
var _from_scale := 1.0
var _track: Node2D


func _ready() -> void:
	super()
	_make_sled()


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	_ground_y = global_position.y
	if _track == null:
		_track = SledTrack.new()
		_track.name = "SledTrack"
		get_parent().add_child.call_deferred(_track)


## Pure: how far he is (0 = caught, 1 = far away) after `blocks` broken blocks.
static func distance_for(blocks: int, needed: int) -> float:
	return clampf(1.0 - float(blocks) / needed, 0.0, 1.0)


## Pure: his scale and rise (px) at distance `d` (0..1).
static func depth_scale(d: float) -> float:
	return lerpf(1.0, FAR_SCALE, d)


static func depth_rise(d: float) -> float:
	return FAR_RISE * d


func _far_spot(d: float) -> Vector2:
	return Vector2(brain.max_x - lerpf(NEAR_BACK, FAR_BACK, d), _ground_y - depth_rise(d))


func _physics_process(delta: float) -> void:
	if phase == Phase.INTRO or brain.is_calm() or brain.is_waiting():
		super(delta)
		if phase == Phase.INTRO and brain.state == Brain.State.IDLE:
			_leave()
		return
	phase_time += delta
	_wobble_time += delta
	match phase:
		Phase.FAR:
			var d := distance_for(caught_blocks, BLOCKS_NEEDED)
			var spot := _far_spot(d)
			# Riding along: a little bump and sway on the slope.
			global_position = spot + Vector2(sin(_wobble_time * 2.0) * 30.0, sin(_wobble_time * 9.0) * 4.0)
			scale = scale.lerp(Vector2.ONE * depth_scale(d), minf(1.0, delta * 4.0))
			_throw_t -= delta
			if _throw_t <= 0.0:
				_throw_t = THROW_EVERY
				_throw()
		Phase.COME, Phase.LEAVE:
			var dur := COME_TIME if phase == Phase.COME else LEAVE_TIME
			var k := clampf(phase_time / dur, 0.0, 1.0)
			var to_d := 0.0 if phase == Phase.COME else 1.0
			var to := _far_spot(to_d)
			global_position = _from.lerp(to, k) + Vector2(0, -sin(k * PI) * 80.0)
			scale = Vector2.ONE * lerpf(_from_scale, depth_scale(to_d), k)
			if k >= 1.0:
				if phase == Phase.COME:
					_caught()
				else:
					_enter_phase(Phase.FAR)
		Phase.CAUGHT:
			if brain.state == Brain.State.HURT:
				brain.time_left -= delta
				if brain.time_left <= 0.0:
					_leave()
			elif phase_time >= CAUGHT_TIME:
				_leave()
	brain.x = global_position.x
	z_index = 3 if phase == Phase.CAUGHT else 1
	if phase == Phase.CAUGHT:
		_check_player_contact()
	_update_sprite()
	_show_signal(delta)
	if phase == Phase.FAR:
		_sprite.play(&"roar" if _throw_t < 0.5 else &"idle")
	queue_redraw()


func _enter_phase(p: Phase) -> void:
	phase = p
	phase_time = 0.0


func _leave() -> void:
	caught_blocks = 0
	brain.state = Brain.State.HURT
	brain.facing = -1
	_from = global_position
	_from_scale = scale.x
	_throw_t = FIRST_THROW + LEAVE_TIME
	_enter_phase(Phase.LEAVE)
	_sfx("jump", 0.7)


func _throw() -> void:
	var block := SledBlock.new()
	block.start = global_position + Vector2(-40, -150) * scale.x
	block.land = Vector2(brain.max_x - LAND_BACK, _ground_y)
	block.gone_x = brain.min_x - 60.0
	get_parent().add_child(block)
	block.global_position = block.start
	block.broken.connect(_on_block_broken)
	_squash(Vector2(1.1, 0.9))
	_sfx("jump", 1.3)


func _on_block_broken() -> void:
	if phase != Phase.FAR or brain.is_calm():
		return
	caught_blocks += 1
	Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y * scale.y), Color("#bff4ff"), 10)
	_sfx("star", 1.2 + 0.2 * caught_blocks)
	if caught_blocks >= BLOCKS_NEEDED:
		_from = global_position
		_from_scale = scale.x
		_enter_phase(Phase.COME)
		for b in get_tree().get_nodes_in_group(&"enemies"):
			if b is SledBlock:
				(b as SledBlock).call(&"_poof")


func _caught() -> void:
	global_position = Vector2(global_position.x, _ground_y)
	scale = Vector2.ONE
	_enter_phase(Phase.CAUGHT)
	brain.state = Brain.State.DIZZY
	brain.time_left = CAUGHT_TIME
	Fx.shake(BONK_SHAKE, 0.4)
	Fx.sparkle(global_position + Vector2(0, -40), Color("#e8f8ff"), 30)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 200), HINT_TEXT, Color("#ffd93b"))
	_sfx("land", 0.5)


## Only on his head while he is caught.
func take_hit() -> bool:
	if phase != Phase.CAUGHT:
		return false
	return super()


## His blue sled, drawn in code under his feet.
func _make_sled() -> void:
	var sled := Node2D.new()
	sled.name = "Sled"
	var body := Polygon2D.new()
	body.color = SLED
	body.polygon = PackedVector2Array([Vector2(110, -26), Vector2(-90, -26), Vector2(-118, -48),
		Vector2(-128, -20), Vector2(-100, -6), Vector2(110, -6)])
	var rim := Line2D.new()
	rim.points = body.polygon
	rim.closed = true
	rim.width = 5.0
	rim.default_color = SLED_DARK
	var runner := Line2D.new()
	runner.points = PackedVector2Array([Vector2(104, 2), Vector2(-112, 2), Vector2(-134, -16)])
	runner.width = 7.0
	runner.default_color = SLED_DARK
	sled.add_child(body)
	sled.add_child(rim)
	sled.add_child(runner)
	_visual.add_child(sled)
	_visual.move_child(sled, 0)
