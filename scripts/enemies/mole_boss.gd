extends "res://scripts/enemies/trex_boss.gd"
## Garden boss: the Taupinosaure, a mole-dino who stole the doudou and plays
## HIDE-AND-SEEK in his molehills. No charge, no stun, no stomp: she wins by
## FINDING him three times. The mound he hides in trembles, pebbles fly and
## his pink star nose pokes out; she touches that mound (or screams at it)
## and he pops out, surprised, giggles, and digs away to another one (a
## bump of soil runs under the lawn: she can follow it with her eyes).
## The third time he hides on top of a giant flower pot, too high to jump:
## she grows the magic seed at its foot (the signature mechanic of the
## world) to climb up. While hidden he tosses soft carrots (a "!" first,
## then an orange ring where they land). After the third find he laughs,
## gives up and the doudou falls (calm). Everything is drawn in code
## (mole_art.gd), one drawing for every mood.

const Art := preload("res://scripts/enemies/mole_art.gd")
const Hill := preload("res://scripts/enemies/mole/molehill.gd")
const Carrot := preload("res://scripts/enemies/mole/carrot.gd")
const Seed := preload("res://scripts/level/magic_seed.gd")
const Scream := preload("res://scripts/player/scream.gd")

enum Phase { WAIT, PEEK, FOUND, DIG, CALM }

## Finds to win.
const FINDS := 3
## Molehills, px from the arena's left edge (setup: left = min_x - 120).
## The last one stands on the flower pot; the first two are left of it, on the
## side of the magic seed, so she never ends up on the far side of the pot.
const HILL_X: Array[float] = [1520.0, 820.0, 560.0, 1240.0]
const POT_HILL := 3
## Where he hides for each find, in order.
const ROUTE: Array[int] = [1, 2, 3]
const POT_X := 1240.0
const POT_SIZE := Vector2(200, 320)
const FOUND_TIME := 1.5
const DIG_TIME := 1.3
## After this long unfound, a bouncing arrow shows the mound (s).
const HELP_AFTER := 5.0
const THROW_EVERY := 3.8
const WARN_TIME := 1.0
const SCREAM_REACH := 320.0
const POT := Color("#d9774a")
const POT_DARK := Color("#a8522e")

signal found(finds: int)

var phase := Phase.WAIT
var finds := 0
var hills: Array[Hill] = []
var pot: StaticBody2D
var seed: Seed
var _phase_time := 0.0
var _throw_left := 0.0
var _warn_left := 0.0
var _dig_from := Vector2.ZERO
var _dig_to := Vector2.ZERO
var _art: Art
var _clip: Node2D


func _ready() -> void:
	super()
	_clip = Node2D.new()
	_clip.name = "GroundClip"
	_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_clip.draw.connect(func() -> void: _clip.draw_rect(Rect2(-400, -900, 800, 900), Color.WHITE))
	_visual.add_child(_clip)
	_art = Art.new()
	_art.name = "Art"
	_clip.add_child(_art)
	_sprite.visible = false
	_dust.visible = false


## Pure: the molehill he hides in for find number `n` (0-based).
static func hill_for_find(n: int) -> int:
	return ROUTE[clampi(n, 0, ROUTE.size() - 1)]


## Pure: top centre of molehill `i` in an arena whose left edge is `left`.
static func hill_position(i: int, left: float, floor_y: float) -> Vector2:
	return Vector2(left + HILL_X[i], floor_y - (POT_SIZE.y if i == POT_HILL else 0.0))


## Pure: soil bump position while digging from `from` to `to` (k 0..1).
static func dig_point(from: Vector2, to: Vector2, k: float) -> Vector2:
	return from.lerp(to, clampf(k, 0.0, 1.0))


## Pure: does a molehill need the arrow help after `peek_time` s?
static func needs_help(peek_time: float) -> bool:
	return peek_time >= HELP_AFTER


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	var left := min_x - 120.0
	var floor_y := global_position.y
	var parent := get_parent()
	pot = StaticBody2D.new()
	pot.name = "FlowerPot"
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = POT_SIZE
	shape.shape = rect
	shape.position = Vector2(0, -POT_SIZE.y / 2.0)
	pot.add_child(shape)
	var look := Node2D.new()
	look.draw.connect(_draw_pot.bind(look))
	pot.add_child(look)
	parent.add_child(pot)
	pot.global_position = Vector2(left + POT_X, floor_y)
	seed = Seed.new()
	seed.name = "BossSeed"
	seed.mode = Seed.Mode.STALK
	seed.height = POT_SIZE.y
	parent.add_child(seed)
	seed.global_position = Vector2(left + POT_X - POT_SIZE.x / 2.0 - 32.0, floor_y)
	for i in HILL_X.size():
		var hill := Hill.new()
		hill.name = "Molehill%d" % (i + 1)
		hill.z_index = 1
		parent.add_child(hill)
		hill.global_position = hill_position(i, left, floor_y)
		hills.append(hill)
	global_position = hills[hill_for_find(0)].global_position
	if player != null and player.has_signal(&"screamed"):
		player.screamed.connect(_on_screamed)


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	_sfx("dig", 1.0)
	Fx.shake(4.0, 0.3)
	_peek()


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_phase_time += delta
	match phase:
		Phase.PEEK:
			_art.rise = 0.55 + 0.06 * sin(_phase_time * 5.0)
			_art.mood = Art.Mood.THROW if _warn_left > 0.0 else Art.Mood.PEEK
			_check_touch()
			_update_throw(delta)
		Phase.FOUND:
			_art.rise = minf(1.0, _art.rise + delta * 5.0)
			_art.mood = Art.Mood.SURPRISED if _phase_time < 0.5 else Art.Mood.GIGGLE
			if _phase_time >= FOUND_TIME:
				if finds >= FINDS:
					_give_up()
				else:
					_dig()
		Phase.DIG:
			_art.rise = maxf(0.0, _art.rise - delta * 4.0)
			global_position = dig_point(_dig_from, _dig_to, (_phase_time - 0.25) / DIG_TIME)
			if _phase_time >= DIG_TIME + 0.25:
				global_position = _dig_to
				_peek()
		Phase.CALM:
			_art.rise = minf(1.0, _art.rise + delta * 3.0)
	brain.x = global_position.x
	queue_redraw()


func _peek() -> void:
	_sfx("mole_peek", 1.0)
	phase = Phase.PEEK
	_phase_time = 0.0
	_throw_left = THROW_EVERY
	_warn_left = 0.0
	for i in hills.size():
		hills[i].active = i == hill_for_find(finds)


func _check_touch() -> void:
	if not is_instance_valid(_player):
		return
	if _player.has_method(&"is_respawning") and _player.call(&"is_respawning"):
		return
	if Hill.is_touch(_player.global_position + Vector2(0, 60), global_position):
		find()


func _on_screamed() -> void:
	if phase != Phase.PEEK or not is_instance_valid(_player):
		return
	if Scream.in_wave(_player.global_position, int(_player.get(&"facing")), global_position + Vector2(0, -60), SCREAM_REACH):
		find()


## She found him: he pops out of his molehill.
func find() -> void:
	if phase != Phase.PEEK:
		return
	finds += 1
	brain.hits = finds
	phase = Phase.FOUND
	_phase_time = 0.0
	_warn_left = 0.0
	for hill in hills:
		hill.active = false
	var top := global_position + Vector2(0, -200)
	Fx.confetti(top, 40)
	Fx.sparkle(top, Color("#ff7ab8"), 30)
	Fx.pop_text(top + Vector2(0, -80), "Coucou !", Color("#ff7ab8"))
	Fx.shake(5.0, 0.2)
	_sfx("pop", 1.2)
	_sfx("boing", 1.0)
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", top)
	hit_taken.emit(finds)
	found.emit(finds)


func _dig() -> void:
	phase = Phase.DIG
	_phase_time = 0.0
	_dig_from = global_position
	_dig_to = hills[hill_for_find(finds)].global_position
	_sfx("dig", 1.0)


func _give_up() -> void:
	phase = Phase.CALM
	brain.state = Brain.State.CALM
	_art.mood = Art.Mood.HAPPY
	Fx.shake(6.0, 0.3)
	_sfx("roar", 1.6)
	remove_from_group(GROUP)
	calmed.emit()


func _update_throw(delta: float) -> void:
	if _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			_throw()
		return
	_throw_left -= delta
	if _throw_left <= 0.0:
		_warn_left = WARN_TIME
		_sfx("not_ready", 0.9)


func _throw() -> void:
	_throw_left = THROW_EVERY
	if not is_instance_valid(_player):
		return
	var feet := _player.global_position + Vector2(0, 60)
	var target_x := clampf(feet.x, brain.min_x - 60.0, brain.max_x + 60.0)
	if absf(target_x - global_position.x) < 160.0:
		target_x = global_position.x + (-220.0 if target_x < global_position.x else 220.0)
	var target_y := feet.y if (_player as CharacterBody2D).is_on_floor() else hills[0].global_position.y
	var carrot := Carrot.new()
	carrot.name = "Carrot"
	carrot.start = global_position + Vector2(0, -90)
	carrot.target = Vector2(target_x, target_y)
	carrot.player = _player
	get_parent().add_child(carrot)
	carrot.global_position = carrot.start
	_sfx("jump", 0.7)


func is_warning() -> bool:
	return _warn_left > 0.0


func is_peeking() -> bool:
	return phase == Phase.PEEK


# --- Contact: hide-and-seek never hurts, he is never hit --------------------

func _check_player_contact() -> void:
	pass


func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	pass


func stun_now(_seconds := Brain.DIZZY_TIME) -> bool:
	return false


func take_hit() -> bool:
	return false


func hug() -> void:
	hugging = true
	_art.hugging = true
	_art.mood = Art.Mood.HAPPY
	_squash(Vector2(0.9, 1.1))
	Fx.sparkle(global_position + Vector2(0, -200), Color("#ff7ab8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


func _draw() -> void:
	if phase == Phase.DIG and _phase_time > 0.25:
		# The soil bump running under the lawn.
		var bob := absf(sin(_phase_time * 18.0)) * 8.0
		draw_set_transform(Vector2(0, -bob * 0.5), 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 44.0, Color("#2b1a1a"))
		draw_circle(Vector2.ZERO, 40.0, Hill.SOIL)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if phase == Phase.PEEK and needs_help(_phase_time):
		var y := -300.0 + 14.0 * sin(_phase_time * 7.0)
		var arrow := PackedVector2Array([Vector2(-16, y - 50), Vector2(16, y - 50), Vector2(16, y - 20),
				Vector2(36, y - 20), Vector2(0, y + 16), Vector2(-36, y - 20), Vector2(-16, y - 20)])
		draw_colored_polygon(arrow, Color("#ffd93b"))
		arrow.append(arrow[0])
		draw_polyline(arrow, Color("#2b1a3a"), 4.0, true)
	if is_warning():
		var k := 1.0 + 0.15 * sin(_wobble_time * 12.0)
		var c := Vector2(0, -230)
		draw_circle(c, 30.0 * k, Color("#5a1414"))
		draw_circle(c, 25.0 * k, Color("#ff3b3b"))
		draw_rect(Rect2(c + Vector2(-4, -16) * k, Vector2(8, 20) * k), Color.WHITE)
		draw_circle(c + Vector2(0, 12) * k, 4.5 * k, Color.WHITE)


func _draw_pot(look: Node2D) -> void:
	var w := POT_SIZE.x
	var h := POT_SIZE.y
	var body := PackedVector2Array([Vector2(-w / 2.0 + 14, 0), Vector2(w / 2.0 - 14, 0),
			Vector2(w / 2.0, -h + 50), Vector2(-w / 2.0, -h + 50)])
	look.draw_colored_polygon(body, POT)
	body.append(body[0])
	look.draw_polyline(body, Color("#2b1a1a"), 6.0, true)
	look.draw_rect(Rect2(-w / 2.0 - 16, -h, w + 32, 54), POT_DARK)
	look.draw_rect(Rect2(-w / 2.0 - 16, -h, w + 32, 54), Color("#2b1a1a"), false, 6.0)
	look.draw_rect(Rect2(-w / 2.0 - 10, -h - 4, w + 20, 10), Color("#5a3a1c"))
	look.draw_circle(Vector2(-30, -h / 2.0), 18.0, Color("#ffd93b"))
	look.draw_circle(Vector2(30, -h / 2.0 + 40), 14.0, Color("#ff7aa8"))
