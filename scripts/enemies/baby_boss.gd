extends "res://scripts/enemies/boss_base.gd"
## Candy-world boss: the Bébé Glouton, a giant baby dinosaur crying in his
## high chair because he is HUNGRY. No charge, no stun, no stomp: she wins by
## FEEDING him. One candy jar at a time lights up above the arena belt; she
## bumps it from below (or screams at it) and a giant candy drops on the belt,
## which carries it to his mouth. Miam! Three candies and he burps, yawns and
## falls asleep (calm): the arena drops his doudou.
## While waiting he throws cream puffs (a pink ring shows where they land,
## after a red "!" of 1.2 s). After the second candy he sulks and the belt
## runs BACKWARDS: she pulls the lollipop lever (scream or touch), the
## signature mechanic of the world, to send the candy to him again.
## Arena layout is built by the boss itself in setup(); everything is drawn
## in code (baby_art.gd), one drawing for every mood.

const Art := preload("res://scripts/enemies/baby_art.gd")
const Belt := preload("res://scripts/level/conveyor_belt.gd")
const Lever := preload("res://scripts/level/candy_lever.gd")
const Jar := preload("res://scripts/enemies/baby/candy_jar.gd")
const Candy := preload("res://scripts/enemies/baby/candy_drop.gd")
const Puff := preload("res://scripts/enemies/baby/cream_puff.gd")

## Candies to put him to sleep.
const MEALS := 3
## Arena layout, px from the arena's left limit (setup min_x = left + 120).
const BELT_FROM := 260.0
const BELT_TILES := 17
const BELT_SPEED := 220.0
const LEVER_AT := 150.0
const JAR_X: Array[float] = [440.0, 720.0, 1000.0]
## Jar bottoms this high above the floor (her head reaches ~350 px).
const JAR_HEIGHT := 300.0
## Seconds between two throws, after the first and second candy.
const THROW_EVERY: Array[float] = [4.5, 3.8, 3.2]
const WARN_TIME := 1.2
const EAT_TIME := 1.6
const SULK_LINE := 2
const CHAIN := 99
const CANDY_COLORS: Array[Color] = [Color("#ff5fa2"), Color("#7fd6c8"), Color("#ffd93b")]

signal fed(meals: int)

var meals := 0
var belt: Belt
var lever: Lever
var jars: Array[Jar] = []
var candy: Candy
var _throw_left := 0.0
var _warn_left := 0.0
var _eat_left := 0.0
var _sulked := false
var _art: Art


func _ready() -> void:
	super()
	_art = Art.new()
	_art.name = "Art"
	_visual.add_child(_art)
	_sprite.visible = false
	_dust.visible = false


## Pure: which jar lights up for meal number `meal` (0-based).
static func jar_for_meal(meal: int) -> int:
	return clampi(meal, 0, JAR_X.size() - 1)


## Pure: seconds between throws after `eaten` candies.
static func throw_interval(eaten: int) -> float:
	return THROW_EVERY[clampi(eaten, 0, THROW_EVERY.size() - 1)]


## Pure: is the candy at his mouth (end of the belt)?
static func candy_arrived(candy_x: float, belt_right: float) -> bool:
	return candy_x >= belt_right - Candy.RADIUS - 2.0


## Pure: does the belt run backwards after `eaten` candies (until the lever)?
static func sulks_after(eaten: int) -> bool:
	return eaten == SULK_LINE


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	var left := min_x - 120.0
	var floor_y := global_position.y
	var parent := get_parent()
	belt = Belt.new()
	belt.name = "BossBelt"
	belt.tiles = BELT_TILES
	belt.speed = BELT_SPEED
	belt.chain = CHAIN
	belt.direction = 1
	parent.add_child(belt)
	belt.global_position = Vector2(left + BELT_FROM + belt.width() / 2.0, floor_y)
	lever = Lever.new()
	lever.name = "BossLever"
	lever.chain = CHAIN
	lever.one_way = 1
	parent.add_child(lever)
	lever.global_position = Vector2(left + LEVER_AT, floor_y)
	for i in JAR_X.size():
		var jar := Jar.new()
		jar.name = "Jar%d" % (i + 1)
		jar.candy_color = CANDY_COLORS[i]
		parent.add_child(jar)
		jar.global_position = Vector2(left + JAR_X[i], floor_y - JAR_HEIGHT)
		jars.append(jar)
	if player != null and player.has_signal(&"screamed"):
		player.screamed.connect(_on_screamed)


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	_throw_left = throw_interval(0)
	_light_jar()
	_art.mood = Art.Mood.CRY
	_sfx("roar", 1.8)
	Fx.shake(5.0, 0.4)


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	if brain.is_waiting() or brain.is_calm():
		queue_redraw()
		return
	_check_jar_bump()
	_update_candy(delta)
	_update_throw(delta)
	_update_mood()
	queue_redraw()


func _light_jar() -> void:
	for i in jars.size():
		jars[i].lit = i == jar_for_meal(meals) and candy == null


func _check_jar_bump() -> void:
	if candy != null or not is_instance_valid(_player):
		return
	var jar := jars[jar_for_meal(meals)]
	var head := _player.global_position + Vector2(0, -60)
	if Jar.is_head_bump(head, _player.velocity.y, jar.global_position):
		_player.velocity.y = 120.0
		drop_candy()


func _on_screamed() -> void:
	if candy != null or brain.is_calm() or brain.is_waiting() or not is_instance_valid(_player):
		return
	var jar := jars[jar_for_meal(meals)]
	var centre := jar.global_position + Vector2(0, -Jar.HEIGHT / 2.0)
	if Lever.hit_by_scream(_player.global_position, int(_player.get(&"facing")), centre, 260.0):
		drop_candy()


## The lit jar lets a candy fall onto the belt.
func drop_candy() -> void:
	if candy != null or brain.is_calm():
		return
	var jar := jars[jar_for_meal(meals)]
	candy = Candy.new()
	candy.name = "Candy"
	candy.color = CANDY_COLORS[jar_for_meal(meals)]
	candy.belt = belt
	get_parent().add_child(candy)
	candy.global_position = jar.global_position + Vector2(0, 30)
	_light_jar()
	_squash_node(jar, Vector2(1.2, 0.85))
	Fx.sparkle(jar.global_position, candy.color, 20)
	_sfx("candy_drop", 1.0)
	if sulks_after(meals) and not _sulked:
		_sulked = true
		belt.set_direction(-1)
		lever.call(&"_sync_direction")
		Fx.pop_text(global_position + Vector2(-120, -620), "Non !", Color("#ff6fd8"))
		_sfx("roar", 2.0)


func _update_candy(delta: float) -> void:
	if _eat_left > 0.0:
		_eat_left -= delta
		if _eat_left <= 0.0:
			_after_meal()
		return
	if candy == null or not candy.landed:
		return
	var right := belt.global_position.x + belt.width() / 2.0
	if candy_arrived(candy.global_position.x, right):
		_eat()


func _eat() -> void:
	candy.queue_free()
	candy = null
	meals += 1
	brain.hits = meals
	_eat_left = EAT_TIME
	_warn_left = 0.0
	_art.mood = Art.Mood.CHEW
	_art.fullness = meals
	_squash(Vector2(1.15, 0.9))
	var mouth := global_position + Art.MOUTH
	Fx.confetti(mouth, 30)
	Fx.sparkle(mouth, Color("#ff9fcf"), 30)
	Fx.pop_text(mouth + Vector2(0, -80), "Miam !", Color("#ff6fd8"))
	_sfx("munch", 1.0)
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", mouth)
	hit_taken.emit(meals)
	fed.emit(meals)


func _after_meal() -> void:
	if meals >= MEALS:
		_fall_asleep()
		return
	_throw_left = throw_interval(meals)
	belt.set_direction(1)
	lever.call(&"_sync_direction")
	_light_jar()


func _fall_asleep() -> void:
	brain.state = Brain.State.CALM
	for jar in jars:
		jar.lit = false
	_art.mood = Art.Mood.SLEEP
	Fx.pop_text(global_position + Vector2(-120, -600), "BUUURP !", Color("#7fd6c8"))
	Fx.shake(8.0, 0.4)
	_sfx("roar", 0.6)
	remove_from_group(GROUP)
	calmed.emit()


func _update_throw(delta: float) -> void:
	if _eat_left > 0.0:
		return
	if _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			_throw()
		return
	_throw_left -= delta
	if _throw_left <= 0.0:
		_warn_left = WARN_TIME
		_sfx("not_ready", 0.8)


func _throw() -> void:
	_throw_left = throw_interval(meals)
	if not is_instance_valid(_player):
		return
	var target_x := clampf(_player.global_position.x, brain.min_x - 60.0, global_position.x - 120.0)
	var puff := Puff.new()
	puff.name = "CreamPuff"
	puff.start = global_position + Art.HAND_UP
	puff.target = Vector2(target_x, global_position.y)
	puff.player = _player
	get_parent().add_child(puff)
	puff.global_position = puff.start
	_sfx("jump", 0.6)


func _update_mood() -> void:
	if _eat_left > 0.0:
		_art.mood = Art.Mood.CHEW
	elif _warn_left > 0.0:
		_art.mood = Art.Mood.THROW
	elif candy != null and belt.direction < 0:
		_art.mood = Art.Mood.SULK
	elif candy != null and candy.landed:
		_art.mood = Art.Mood.OPEN
	else:
		_art.mood = Art.Mood.CRY


func is_warning() -> bool:
	return _warn_left > 0.0


# --- Contact: a baby never hurts, a scream just makes him giggle ------------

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
	_art.mood = Art.Mood.SLEEP
	_squash(Vector2(0.9, 1.1))
	Fx.sparkle(global_position + Vector2(0, -400), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


func _draw() -> void:
	if not is_warning():
		return
	var k := 1.0 + 0.15 * sin(_wobble_time * 12.0)
	var c := Vector2(-30, -640)
	draw_circle(c, 30.0 * k, Color("#5a1414"))
	draw_circle(c, 25.0 * k, Color("#ff3b3b"))
	draw_rect(Rect2(c + Vector2(-4, -16) * k, Vector2(8, 20) * k), Color.WHITE)
	draw_circle(c + Vector2(0, 12) * k, 4.5 * k, Color.WHITE)


func _squash_node(node: Node2D, target: Vector2) -> void:
	var tween := node.create_tween()
	tween.tween_property(node, "scale", target, 0.06)
	tween.tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
