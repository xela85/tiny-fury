extends "res://scripts/enemies/boss_base.gd"
## The T-Rex boss (jungle), "les bras trop courts": he wants to catch her but
## his arms are far too short. No charge, no stomp: she wins with the VINES
## (the signature mechanic of the world). His first roar shakes three vines
## down from the trees, each with a giant fruit above it. He plods after her;
## she jumps onto a vine, which pulls her up out of reach; he trots below and
## hops, waving his tiny arms. She jumps off (A): the branch springs back and
## the fruit lands on his head, BONK! The fruits pile up on his head (that is
## the score). After the third he is tangled in the last vine and laughs: the
## doudou falls.
## Kind to a child: he is slower than her, his head is always safe to bounce
## on, a scream makes him step back, letting go too early costs nothing, and
## if she just keeps hanging his own hops shake the fruit loose.

const FruitVine := preload("res://scripts/enemies/trex/fruit_vine.gd")
const FRUITS: Array[Texture2D] = [
	preload("res://assets/ai/objets/fruit_banana.png"),
	preload("res://assets/ai/objets/fruit_pineapple.png"),
	preload("res://assets/ai/objets/fruit_melon.png"),
]
const ROPE := preload("res://assets/ai/objets/rope.png")
const TUFT := preload("res://assets/ai/objets/tuft.png")

enum Phase { WAIT, ROAR, PROWL, REACH, LOOK_UP, BONKED, TAUNT, CALM }

## Vines, px from the arena's left edge, and hook height above the floor.
const VINE_X: Array[float] = [500.0, 960.0, 1420.0]
const HOOK_HEIGHT := 690.0
const VINE_LENGTH := 450.0
## Drawn size of each fruit, and how much taller it makes the pile
## (there it is drawn at FruitVine.ON_HEAD_SCALE).
const FRUIT_SIZES: Array[Vector2] = [Vector2(132, 99), Vector2(87, 150), Vector2(140, 116)]
const FRUIT_STEP: Array[float] = [46.0, 90.0, 72.0]
## Plodding after her (px/s), a bit faster after each fruit. She runs at 420.
const PROWL_SPEEDS: Array[float] = [150.0, 180.0, 210.0]
## Trotting to the vine she hangs from.
const REACH_SPEED := 300.0
## "Right below" the vine (px).
const BELOW := 90.0
const HOP_TIME := 0.6
const HOP_HEIGHT := 46.0
## After this many hops the fruit falls by itself.
const HOPS_TO_SHAKE := 11
const BONKED_TIME := 2.6
const TAUNT_TIME := 1.6
const FLINCH_TIME := 0.8
const FLINCH_SPEED := 170.0
## On the ground this long without touching a vine: the arrow shows one (s).
const HELP_AFTER := 2.0
## Top of his head in the picture (365x408), and in the "head" rig piece.
const CROWN_IN_PICTURE := Vector2(150, 12)
const CROWN_IN_HEAD := Vector2(124, 4)
const PICTURE_SIZE := Vector2(365, 408)

## Touching hurts only this close (centre to centre, px): his belly, not
## the tip of his nose or tail.
const HURT_REACH := 80.0
## The first fruit sits this deep on his head (px).
const SEAT := 26.0

## A fruit landed on his head (1..3).
signal bonked(count: int)

var phase := Phase.WAIT
var vines: Array[FruitVine] = []
## Which fruits are piled on his head, bottom first.
var pile: Array[int] = []
var _phase_time := 0.0
var _waved := false
var _flinch := 0.0
var _hops := 0
var _ground_time := 0.0
## He never hurts her by starting to walk against her: she must have been
## clear of him first.
var _armed := false
var _vine: FruitVine
var _pile_node: Node2D
var _ropes: Node2D
var _pile_squash := 0.0


func _ready() -> void:
	super()
	_ropes = Node2D.new()
	_ropes.name = "Tangle"
	_ropes.visible = false
	_ropes.draw.connect(_draw_tangle)
	_visual.add_child(_ropes)
	_pile_node = Node2D.new()
	_pile_node.name = "FruitPile"
	_pile_node.draw.connect(_draw_pile)
	add_child(_pile_node)


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	var parent := get_parent() as Node2D
	for i in VINE_X.size():
		var vine := FruitVine.new()
		vine.name = "FruitVine%d" % (i + 1)
		vine.full_length = VINE_LENGTH
		vine.amplitude = deg_to_rad(12.0)
		vine.phase = i * 0.3
		vine.fruit_texture = FRUITS[i]
		vine.fruit_size = FRUIT_SIZES[i]
		vine.z_index = 1
		parent.add_child(vine)
		vine.global_position = Vector2(parent.global_position.x + VINE_X[i], global_position.y - HOOK_HEIGHT)
		vine.released.connect(_on_vine_released.bind(vine))
		vine.fruit_landed.connect(_on_fruit_landed)
		vines.append(vine)
	if player != null and player.has_signal(&"screamed"):
		player.connect(&"screamed", _on_player_screamed)


func start_fight() -> void:
	_enter(Phase.ROAR)


# --- Pure rules ---------------------------------------------------------------

## Pure: plodding speed after `count` fruits.
static func prowl_speed(count: int) -> float:
	return PROWL_SPEEDS[clampi(count, 0, PROWL_SPEEDS.size() - 1)]


## Pure: is he right below a vine hooked at `hook_x`?
static func is_below(boss_x: float, hook_x: float) -> bool:
	return absf(boss_x - hook_x) <= BELOW


## Pure: height (px) of his hop `t` s after he started hopping.
static func hop_height(t: float) -> float:
	return HOP_HEIGHT * absf(sin(PI * t / HOP_TIME))


## Pure: can touching him hurt in this phase?
static func hurts(p: int) -> bool:
	return p == Phase.PROWL


# --- The fight ----------------------------------------------------------------

func _enter(new_phase: Phase) -> void:
	phase = new_phase
	_armed = false
	_phase_time = 0.0
	_visual.position.y = 0.0
	_hops = 0
	# The base class reads the brain: only IDLE can hurt here.
	match phase:
		Phase.WAIT:
			brain.state = Brain.State.WAITING
		Phase.PROWL:
			brain.state = Brain.State.IDLE
			_ground_time = 0.0 if pile.size() > 0 else HELP_AFTER
		Phase.CALM:
			brain.state = Brain.State.CALM
		_:
			brain.state = Brain.State.HURT
	if phase == Phase.ROAR:
		_waved = false
		_squash(Vector2(1.1, 1.1))


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_phase_time += delta
	_flinch = maxf(_flinch - delta, 0.0)
	_pile_squash = move_toward(_pile_squash, 0.0, delta * 2.5)
	match phase:
		Phase.ROAR:
			_face_player()
			if not _waved and _phase_time >= Brain.ROAR_WAVE_AT:
				_waved = true
				_roar_wave()
				if vines.all(func(v: FruitVine) -> bool: return not v.usable):
					for vine in vines:
						vine.unroll()
			if _phase_time >= Brain.ROAR_TIME:
				_enter(Phase.PROWL)
		Phase.PROWL:
			_prowl(delta)
		Phase.REACH:
			_reach(delta)
		Phase.BONKED:
			if _phase_time >= BONKED_TIME:
				_enter(Phase.TAUNT)
		Phase.TAUNT:
			_face_player()
			if _phase_time >= TAUNT_TIME:
				_enter(Phase.PROWL)
	global_position.x = brain.x
	_update_vines(delta)
	_check_player_contact()
	_update_sprite()
	queue_redraw()


func _process(_delta: float) -> void:
	var crown := _crown()
	_pile_node.transform = Transform2D(crown.get_rotation(), crown.origin)
	_pile_node.queue_redraw()
	if _ropes.visible:
		_ropes.queue_redraw()


func _prowl(delta: float) -> void:
	var vine := _held_vine()
	if vine != null:
		_vine = vine
		_enter(Phase.REACH)
		return
	if not is_instance_valid(_player):
		return
	_ground_time += delta
	if _flinch > 0.0:
		_move(-brain.facing * FLINCH_SPEED * delta)
		return
	_face_player()
	var dx := _player.global_position.x - brain.x
	if absf(dx) > 8.0:
		_move(brain.facing * prowl_speed(pile.size()) * delta)


## Trots under her vine, then hops with his tiny arms up.
func _reach(delta: float) -> void:
	if _vine == null or _vine.rider == null:
		_enter(Phase.PROWL)
		return
	var dx := _vine.global_position.x - brain.x
	if absf(dx) > 6.0:
		brain.facing = 1 if dx > 0.0 else -1
		_move(clampf(dx, -REACH_SPEED * delta, REACH_SPEED * delta))
		_phase_time = 0.0
		return
	_visual.position.y = -hop_height(_phase_time)
	var hops := int(_phase_time / HOP_TIME)
	if hops > _hops:
		_hops = hops
		_squash(Vector2(1.12, 0.86))
		_vine.rustle()
		Fx.shake(3.0, 0.12)
		_sfx("land", 0.7)
		if _hops >= HOPS_TO_SHAKE:
			_drop(_vine)


func _move(dx: float) -> void:
	brain.x = clampf(brain.x + dx, brain.min_x, brain.max_x)


func _face_player() -> void:
	if is_instance_valid(_player) and absf(_player.global_position.x - brain.x) > 40.0:
		brain.facing = 1 if _player.global_position.x > brain.x else -1


func _held_vine() -> FruitVine:
	for vine in vines:
		if vine.rider != null:
			return vine
	return null


func _update_vines(_delta: float) -> void:
	var hint := _hint_vine()
	for vine in vines:
		vine.boss_below = phase == Phase.REACH and vine == _vine and is_below(brain.x, vine.global_position.x)
		vine.show_hint = vine == hint


## The vine the arrow points at: the nearest one she can still use.
func _hint_vine() -> FruitVine:
	if phase != Phase.PROWL or _ground_time < HELP_AFTER or not is_instance_valid(_player):
		return null
	var best: FruitVine = null
	for vine in vines:
		if vine.usable and (best == null or absf(vine.global_position.x - _player.global_position.x)
				< absf(best.global_position.x - _player.global_position.x)):
			best = vine
	return best


## She let go: the branch springs back. The fruit falls only if he is below.
func _on_vine_released(vine: FruitVine) -> void:
	if phase == Phase.REACH and vine == _vine and is_below(brain.x, vine.global_position.x):
		_drop(vine)
	else:
		vine.rustle()


func _on_player_screamed() -> void:
	if phase == Phase.REACH and _vine != null and is_below(brain.x, _vine.global_position.x):
		_drop(_vine)


func _drop(vine: FruitVine) -> void:
	if not vine.drop_fruit(_pile_top):
		return
	_enter(Phase.LOOK_UP)
	_sfx("candy_drop", 0.9)
	_sfx("stretch", 1.3)


## Global point where the next fruit lands: on top of the pile.
func _pile_top() -> Vector2:
	var index := vines.find(_vine)
	var up := _pile_height() + FRUIT_SIZES[index].y * FruitVine.ON_HEAD_SCALE / 2.0
	return _pile_node.global_transform * Vector2(0, -up)


func _pile_height() -> float:
	var h := -SEAT # the first fruit sits down on his head
	for i in pile:
		h += FRUIT_STEP[i]
	return h


func _on_fruit_landed(vine: FruitVine) -> void:
	pile.append(vines.find(vine))
	brain.hits = pile.size()
	_pile_squash = 1.0
	var head := _pile_node.global_position
	Fx.flash(_sprite)
	Fx.shake(HIT_SHAKE, 0.3)
	Fx.hitstop(HIT_HITSTOP)
	Fx.confetti(head, 40)
	Fx.sparkle(head, Color("#ffd93b"), 24)
	_squash(Vector2(1.3, 0.68))
	_sfx("boss_hit", 1.0)
	_sfx("boing", 0.8)
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", global_position)
	vine.roll_up()
	hit_taken.emit(pile.size())
	bonked.emit(pile.size())
	if pile.size() < Brain.MAX_HITS:
		_enter(Phase.BONKED)
		return
	# Tangled in the last vine: he gives up, laughing.
	_ropes.visible = true
	_enter(Phase.CALM)
	remove_from_group(GROUP)
	calmed.emit()


# --- Contact ------------------------------------------------------------------

## His head is always a trampoline; his body hurts only while he plods after
## her, and then he stops to gloat so she has time to get away.
func _check_player_contact() -> void:
	if phase in [Phase.WAIT, Phase.CALM]:
		return
	if _lands_on_head():
		_bounce(_player)
		_pile_squash = 1.0
		return
	var touching := false
	for body in _hurtbox.get_overlapping_bodies():
		if body != _player or _player.get(&"hanging_on") != null or _player.call(&"is_respawning"):
			continue
		var feet_y := _player.global_position.y + 60.0
		if is_stomp(feet_y, _player.velocity.y, global_position.y):
			_bounce(_player)
		elif absf(_player.global_position.x - global_position.x) < HURT_REACH and not is_on_head(feet_y, global_position.y):
			touching = true
	if not touching:
		_armed = true
	elif _armed and hurts(phase) and _player.call(&"take_hit", global_position):
		_enter(Phase.TAUNT)


## Falling on the top of his picture: his head, or the fruits piled on it.
func _lands_on_head() -> bool:
	if not is_instance_valid(_player) or _player.velocity.y <= 0.0:
		return false
	if _player.get(&"hanging_on") != null or _player.is_on_floor():
		return false
	var top := _pile_node.global_transform * Vector2(0, -_pile_height())
	var feet := _player.global_position + Vector2(0, 60)
	return absf(feet.x - top.x) < 60.0 and feet.y > top.y and feet.y < top.y + _pile_height() + 40.0


## Only fruits count.
func take_hit() -> bool:
	return false


func stun_now(_seconds := Brain.DIZZY_TIME) -> bool:
	return false


## A scream makes him step back, startled.
func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	if phase != Phase.PROWL or _flinch > 0.0:
		return
	_flinch = FLINCH_TIME
	_squash(Vector2(0.85, 1.12))
	_sfx("boing", 1.3)


func hug() -> void:
	super()
	_sfx("munch", 0.9)


# --- Look ---------------------------------------------------------------------

func _update_sprite() -> void:
	_sprite.flip_h = brain.facing > 0
	var anim := &"idle"
	match phase:
		Phase.ROAR, Phase.TAUNT:
			anim = &"roar"
		Phase.PROWL:
			anim = &"dizzy" if _flinch > 0.0 else &"walk"
		Phase.REACH:
			anim = &"roar" if is_below(brain.x, _vine.global_position.x) else &"walk"
		Phase.BONKED:
			anim = &"dizzy"
		Phase.CALM:
			anim = &"hug" if hugging else &"dizzy"
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = 1.6 if phase == Phase.REACH else 1.0


## Top of his head in this node's space, following the skeleton.
func _crown() -> Transform2D:
	var flip := -1.0 if _sprite.flip_h else 1.0
	var to_me := global_transform.affine_inverse()
	var head := _sprite.get_node_or_null(^"Rig/head") as Sprite2D
	var xf := to_me * _sprite.global_transform
	var at := CROWN_IN_PICTURE - PICTURE_SIZE / 2.0
	at = xf * (_sprite.offset + Vector2(at.x * flip, at.y))
	if head != null and head.is_visible_in_tree():
		xf = to_me * head.global_transform
		at = xf * CROWN_IN_HEAD
	var up := xf.basis_xform(Vector2.UP)
	return Transform2D(up.angle() + PI / 2.0, at)


func _draw_pile() -> void:
	var y := SEAT
	var squash := Vector2(1.0 + 0.25 * _pile_squash, 1.0 - 0.3 * _pile_squash)
	for n in pile.size():
		var i := pile[n]
		var size := FRUIT_SIZES[i] * FruitVine.ON_HEAD_SCALE
		var lean := 0.05 * (n + 1) * sin(_wobble_time * 5.0 + n)
		_pile_node.draw_set_transform(Vector2(lean * 60.0 * n, y), lean, squash)
		_pile_node.draw_texture_rect(FRUITS[i], Rect2(-size.x / 2.0, -size.y, size.x, size.y), false)
		y -= FRUIT_STEP[i] * squash.y
	_pile_node.draw_set_transform(Vector2.ZERO)


## The last vine wrapped around his belly.
func _draw_tangle() -> void:
	var flip := -1.0 if _sprite.flip_h else 1.0
	for band: Array in [[-98.0, 44.0, 0.12], [-72.0, 54.0, -0.1], [-46.0, 58.0, 0.08]]:
		var points: Array[Vector2] = []
		for k in 9:
			var a := PI * k / 8.0
			points.append(Vector2(-6.0 * flip - cos(a) * float(band[1]), float(band[0]) + sin(a) * 12.0).rotated(float(band[2]) * flip))
		for k in points.size() - 1:
			var step := points[k + 1] - points[k]
			_ropes.draw_set_transform(points[k], step.angle())
			_ropes.draw_texture_rect(ROPE, Rect2(-2, -7, step.length() + 4.0, 14), false)
		_ropes.draw_set_transform(Vector2.ZERO)
		_ropes.draw_texture_rect(TUFT, Rect2(points[0] - Vector2(13, 13), Vector2(26, 26)), false)
		_ropes.draw_texture_rect(TUFT, Rect2(points[8] - Vector2(13, 13), Vector2(26, 26)), false)


func _show_signal(_delta: float) -> void:
	pass


## Stars around a dizzy head come from sprite_juice.gd; no "jump on me" arrow.
func _draw() -> void:
	pass
