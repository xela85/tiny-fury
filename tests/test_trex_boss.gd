extends "res://tests/test_case.gd"
## T-Rex boss (issue #14): the pure state machine, the pure helpers, and the
## whole fight in jungle 1-1 (arena locks, vines, 3 fruits, doudou, flag).

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Boss := preload("res://scripts/enemies/boss_base.gd")
const Arena := preload("res://scripts/level/boss_arena.gd")
const TRex := preload("res://scripts/enemies/trex_boss.gd")
const FruitVine := preload("res://scripts/enemies/trex/fruit_vine.gd")
const Vine := preload("res://scripts/level/vine.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")

const SCENE := "res://scenes/levels/jungle_1_1.tscn"
const TICKS_PER_SECOND := 120
const DT := 1.0 / 120.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


## Ticks `brain` for `seconds`, returns every event seen.
static func _run(brain: Brain, seconds: float, player_x: float) -> Array[StringName]:
	var events: Array[StringName] = []
	for i in int(seconds / DT):
		events.append_array(brain.tick(DT, player_x))
	return events


## Hits freeze time for a few ms (hitstop): never leave it to the next suite.
func _wait_hitstop_end() -> void:
	var fx := _tree.root.get_node_or_null(^"Fx")
	while fx != null and fx.is_hitstop_active():
		await _tree.process_frame


# --- State machine ------------------------------------------------------------

func test_waits_until_started_then_roars() -> void:
	var brain := Brain.new(1000.0, 100.0, 1800.0)
	assert_true(brain.is_waiting(), "waiting at first")
	assert_true(_run(brain, 5.0, 200.0).is_empty(), "nothing happens before the start")
	assert_eq(brain.start(), [Brain.EV_ROAR] as Array[StringName], "intro roar:")
	assert_eq(brain.state, Brain.State.ROAR)
	var events := _run(brain, Brain.ROAR_TIME + 0.05, 200.0)
	assert_eq(events.count(Brain.EV_ROAR_WAVE), 1, "one wave per roar:")
	assert_eq(brain.state, Brain.State.IDLE, "idle after the roar:")
	assert_true(brain.start().is_empty(), "start only once")


func test_scratch_warns_one_second_before_the_charge() -> void:
	var brain := Brain.new(1000.0, 100.0, 1800.0)
	brain.start()
	_run(brain, Brain.ROAR_TIME + 0.01, 200.0)
	var events := _run(brain, Brain.IDLE_TIME + 0.01, 200.0)
	assert_true(events.has(Brain.EV_SCRATCH), "scratches after idling")
	assert_eq(brain.facing, -1, "turned towards the heroine on his left:")
	assert_almost_eq(brain.time_left, Brain.SCRATCH_TIME, 0.02, "scratch lasts ~1 s")
	var x := brain.x
	events = _run(brain, Brain.SCRATCH_TIME - 0.05, 200.0)
	assert_false(events.has(Brain.EV_CHARGE), "no charge during the warning")
	assert_almost_eq(brain.x, x, 0.001, "does not move while scratching")
	events = _run(brain, 0.1, 200.0)
	assert_true(events.has(Brain.EV_CHARGE), "then charges")


func test_charge_is_slow_and_ends_dizzy_at_the_wall() -> void:
	var brain := Brain.new(1000.0, 100.0, 1800.0)
	brain.state = Brain.State.CHARGE
	brain.time_left = Brain.CHARGE_MAX_TIME
	brain.facing = -1
	assert_true(Brain.CHARGE_SPEED < 420.0, "slower than the heroine runs")
	var events := _run(brain, 1.0, 0.0)
	assert_almost_eq(brain.x, 1000.0 - Brain.CHARGE_SPEED, 5.0, "moved left at charge speed")
	events = _run(brain, 3.0, 0.0)
	assert_true(events.has(Brain.EV_BONK), "bonks into the wall")
	assert_eq(brain.x, 100.0, "stops at the wall:")
	assert_eq(brain.state, Brain.State.DIZZY)
	assert_true(brain.is_vulnerable(), "can be hit while dizzy")
	assert_false(brain.is_dangerous(), "harmless while dizzy")


func test_dizzy_lasts_long_enough_then_roar() -> void:
	var brain := Brain.new(500.0, 100.0, 1800.0)
	brain.state = Brain.State.DIZZY
	brain.time_left = Brain.DIZZY_TIME
	assert_almost_eq(Brain.DIZZY_TIME, 4.5)
	_run(brain, 4.4, 0.0)
	assert_eq(brain.state, Brain.State.DIZZY, "still dizzy at 4.4 s:")
	var events := _run(brain, 0.2, 0.0)
	assert_true(events.has(Brain.EV_RECOVERED), "recovers")
	assert_eq(brain.next_attack, Brain.State.ROAR, "next attack is a roar:")
	events = _run(brain, Brain.IDLE_TIME + 0.05, 0.0)
	assert_true(events.has(Brain.EV_ROAR), "roars after idling")


func test_three_hits_only_while_dizzy_make_him_calm() -> void:
	var brain := Brain.new(500.0, 100.0, 1800.0)
	brain.start()
	assert_false(brain.hit(), "no hit while roaring")
	for i in Brain.MAX_HITS:
		brain.state = Brain.State.DIZZY
		assert_true(brain.hit(), "hit %d counts while dizzy" % (i + 1))
		if i < Brain.MAX_HITS - 1:
			assert_eq(brain.state, Brain.State.HURT)
			assert_false(brain.hit(), "no double hit while hurt")
	assert_eq(brain.hits, 3)
	assert_true(brain.is_calm(), "calm after 3 hits")
	assert_false(brain.is_dangerous(), "a calm T-Rex never hurts")
	assert_true(_run(brain, 10.0, 0.0).is_empty(), "calm forever")


func test_dangerous_states() -> void:
	for s: Brain.State in [Brain.State.IDLE, Brain.State.SCRATCH, Brain.State.CHARGE, Brain.State.ROAR]:
		assert_true(Brain.is_dangerous_state(s), "dangerous: %d" % s)
	for s: Brain.State in [Brain.State.WAITING, Brain.State.DIZZY, Brain.State.HURT, Brain.State.CALM]:
		assert_false(Brain.is_dangerous_state(s), "harmless: %d" % s)


func test_full_loop_without_hits_keeps_cycling() -> void:
	var brain := Brain.new(1500.0, 100.0, 1800.0)
	brain.start()
	var events := _run(brain, 40.0, 900.0)
	assert_true(events.count(Brain.EV_CHARGE) >= 2, "charges again and again")
	assert_true(events.count(Brain.EV_ROAR) >= 2, "roars again")
	assert_true(events.count(Brain.EV_BONK) >= 2, "bonks each charge")
	assert_true(brain.x >= 100.0 and brain.x <= 1800.0, "stays in the arena")


# --- Pure helpers ---------------------------------------------------------------

func test_facing_towards() -> void:
	assert_eq(Brain.facing_towards(500.0, 900.0, 0.0, 1000.0), 1)
	assert_eq(Brain.facing_towards(500.0, 100.0, 0.0, 1000.0), -1)
	assert_eq(Brain.facing_towards(800.0, 800.0, 0.0, 1000.0), -1, "more room on the left:")
	assert_eq(Brain.facing_towards(200.0, 200.0, 0.0, 1000.0), 1, "more room on the right:")


func test_roar_pushes_away_and_never_hurts() -> void:
	var push := Brain.roar_push(1000.0, 800.0, 900.0, 650.0)
	assert_true(push.x < 0.0, "pushed left when on his left")
	assert_true(push.y < 0.0, "small hop")
	assert_true(Brain.roar_push(1000.0, 1300.0, 900.0, 650.0).x > 0.0, "pushed right when on his right")
	assert_eq(Brain.roar_push(1000.0, 3000.0, 900.0, 650.0), Vector2.ZERO, "too far:")


func test_animation_for_states() -> void:
	assert_eq(Brain.animation_for(Brain.State.CHARGE), &"walk")
	assert_eq(Brain.animation_for(Brain.State.ROAR), &"roar")
	assert_eq(Brain.animation_for(Brain.State.DIZZY), &"dizzy")
	assert_eq(Brain.animation_for(Brain.State.CALM), &"hug")
	assert_eq(Brain.animation_for(Brain.State.IDLE), &"idle")


func test_stomp_needs_falling_feet_above_his_back() -> void:
	assert_true(Boss.is_stomp(800.0, 300.0, 1000.0), "falling on his head")
	assert_false(Boss.is_stomp(800.0, -300.0, 1000.0), "rising: not a stomp")
	assert_false(Boss.is_stomp(990.0, 300.0, 1000.0), "feet too low: a bump")


func test_arena_helpers() -> void:
	assert_false(Arena.should_start(100.0, 260.0, 1920.0), "too close to the edge")
	assert_true(Arena.should_start(300.0, 260.0, 1920.0), "inside")
	assert_false(Arena.should_start(-500.0, 260.0, 1920.0), "before the arena")
	var c := Arena.camera_centre(7040.0, 1920.0, 1024.0, Vector2(1920, 1080))
	assert_eq(c, Vector2(8000, 484), "centred on the arena, ground at the bottom:")


# --- The fight in jungle 1-1 ----------------------------------------------------

## Loads the jungle with her inside the arena, the fight on.
func _start_fight() -> Node:
	Actions.register_actions()
	var level: Node = load(SCENE).instantiate()
	level.restart_delay = 100.0
	_tree.root.add_child(level)
	await _frames(5)
	assert_false(level.get_node("BossArena").started, "no fight at the start of the level")
	assert_true(level.get_node("Finish").locked, "finish flag locked")
	level.get_node("Player").global_position = level.get_node("BossArena").global_position + Vector2(400, -70)
	await _frames(3)
	return level


## Ends the roar at once: he plods after her, the vines are down.
func _skip_roar(boss: Node2D) -> void:
	await _frames(int((Brain.ROAR_TIME + 0.2) * TICKS_PER_SECOND))
	assert_eq(boss.phase, TRex.Phase.PROWL, "plods after the roar:")
	for vine in boss.vines:
		assert_true(vine.usable, "vine unrolled")


## Puts her hands on `vine`, in the air.
func _grab(player: CharacterBody2D, vine: Node2D) -> void:
	player.global_position = vine.global_position + Vector2(0, vine.length - 40.0 + Vine.HANG_OFFSET)
	player.velocity = Vector2.ZERO
	for i in 200:
		await _tree.physics_frame
		if player.hanging_on == vine:
			break
		player.global_position = vine.global_position + Vector2(0, vine.length - 40.0 + Vine.HANG_OFFSET)
	assert_eq(player.hanging_on, vine, "on the vine:")


func _end(level: Node) -> void:
	Input.action_release(Actions.JUMP)
	level.queue_free()
	await _tree.process_frame
	await _wait_hitstop_end()


func test_fight_in_jungle_1_1() -> void:
	var level: Node = await _start_fight()
	var player: CharacterBody2D = level.get_node("Player")
	var arena: Node2D = level.get_node("BossArena")
	var finish: Area2D = level.get_node("Finish")
	var boss: Node2D = arena.boss
	var finished: Array[bool] = []
	level.finished.connect(func() -> void: finished.append(true))
	assert_true(arena.started, "fight started inside the arena")
	assert_true(arena.camera.is_current(), "arena camera locked")
	assert_true(arena.get_node_or_null("ArenaWall") is StaticBody2D, "wall closed behind her")
	assert_true(player.respawn_point.x > arena.global_position.x, "respawns inside the arena")
	assert_true(boss.is_in_group(&"enemies"), "the scream can find him")
	var hearts: int = player.health.current
	await _skip_roar(boss)
	assert_eq(player.health.current, hearts, "the roar never hurts:")

	for n in 3:
		var vine: Node2D = boss.vines[n]
		await _grab(player, vine)
		# He trots below and hops; she is pulled up over his head.
		for i in 8 * TICKS_PER_SECOND:
			await _tree.physics_frame
			if vine.boss_below and boss._hops >= 1:
				break
		assert_true(vine.boss_below, "he waits below vine %d" % n)
		assert_true(player.global_position.y + 60.0 < boss.global_position.y - 260.0, "her feet are over his head")
		assert_eq(boss.pile.size(), n, "nothing falls while she hangs:")
		Input.action_press(Actions.JUMP)
		await _frames(2)
		Input.action_release(Actions.JUMP)
		assert_eq(player.hanging_on, null, "jumped off:")
		await _frames(int((vine.FALL_TIME + 0.3) * TICKS_PER_SECOND))
		await _wait_hitstop_end()
		assert_eq(boss.pile.size(), n + 1, "BONK:")
		assert_eq(boss.brain.hits, n + 1)
		assert_false(vine.usable, "this vine is used up")
		if n < 2:
			assert_eq(boss.phase, TRex.Phase.BONKED, "dizzy:")
			for i in 6 * TICKS_PER_SECOND:
				await _tree.physics_frame
				if boss.phase == TRex.Phase.PROWL:
					break
			assert_eq(boss.phase, TRex.Phase.PROWL, "back after her:")
	assert_eq(player.health.current, hearts, "no heart lost:")

	# Calm: the doudou falls, he hugs it, the flag opens.
	assert_true(boss.brain.is_calm(), "calm now")
	assert_false(boss.is_in_group(&"enemies"), "no longer an enemy")
	await _frames(int(2.6 * TICKS_PER_SECOND))
	assert_true(arena.is_won, "doudou landed")
	assert_true(boss.hugging, "the T-Rex hugs his doudou")
	assert_false(finish.locked, "finish flag open")
	player.global_position = finish.global_position + Vector2(-20, -70)
	await _frames(4)
	assert_eq(finished.size(), 1, "level finished at the flag:")
	await _end(level)


func test_a_child_who_just_hangs_on_still_wins_the_fruit() -> void:
	var level: Node = await _start_fight()
	var player: CharacterBody2D = level.get_node("Player")
	var boss: Node2D = level.get_node("BossArena").boss
	await _skip_roar(boss)
	await _grab(player, boss.vines[1])
	await _frames(int((TRex.HOPS_TO_SHAKE * TRex.HOP_TIME + 5.0) * TICKS_PER_SECOND))
	assert_eq(boss.pile.size(), 1, "his own hops shook the fruit loose:")
	assert_eq(player.hanging_on, null, "the vine rolled up and let her go:")
	await _end(level)


func test_letting_go_too_early_costs_nothing() -> void:
	var level: Node = await _start_fight()
	var player: CharacterBody2D = level.get_node("Player")
	var boss: Node2D = level.get_node("BossArena").boss
	await _skip_roar(boss)
	boss.brain.x = boss.brain.max_x
	var vine: Node2D = boss.vines[0]
	await _grab(player, vine)
	await _frames(5)
	assert_false(vine.boss_below, "he is still far")
	# Holding the stick does not throw her off before he comes.
	assert_false(vine._may_auto_release(), "no auto release yet")
	vine._let_go(true)
	await _frames(90)
	assert_true(vine.has_fruit and vine.usable, "the fruit waits for the next try")
	assert_eq(boss.pile.size(), 0)
	await _end(level)


func test_touching_him_hurts_once_but_his_head_is_a_trampoline() -> void:
	var level: Node = await _start_fight()
	var player: CharacterBody2D = level.get_node("Player")
	var boss: Node2D = level.get_node("BossArena").boss
	await _skip_roar(boss)
	# Between two vines, so she does not grab one on the way down.
	boss.brain.x = level.get_node("BossArena").global_position.x + 1190.0
	await _frames(2)
	player.health.invincible_left = 0.0
	var hearts: int = player.health.current
	player.global_position = boss.global_position + Vector2(0, -260)
	player.velocity = Vector2(0, 400)
	var bounced := false
	var bounce_feet := 0.0
	for i in 40:
		await _tree.physics_frame
		if not bounced and player.velocity.y < -500.0:
			bounced = true
			bounce_feet = player.global_position.y + 60.0
	assert_true(bounced, "bounced off his head")
	assert_true(bounce_feet < boss.global_position.y - 150.0, "on top of the picture, not inside it")
	assert_eq(player.health.current, hearts, "head bounce is safe:")
	assert_eq(boss.pile.size(), 0, "stomping is not the way to win:")
	player.health.invincible_left = 0.0
	player.global_position = boss.global_position + Vector2(-60, -60)
	player.velocity = Vector2.ZERO
	await _frames(3)
	assert_eq(player.health.current, hearts - 1, "bumping him costs one heart:")
	assert_eq(boss.phase, TRex.Phase.TAUNT, "then he stops, she can get away:")
	# He sets off again while she stands against him: no unfair hit.
	boss._enter(TRex.Phase.PROWL)
	player.health.invincible_left = 0.0
	player._knockback_timer = 0.0
	player.velocity = Vector2.ZERO
	player.global_position = boss.global_position + Vector2(-60, -62)
	await _frames(20)
	assert_eq(player.health.current, hearts - 1, "no hit when he starts walking against her:")
	await _end(level)


func test_a_scream_makes_him_step_back() -> void:
	var level: Node = await _start_fight()
	var player: CharacterBody2D = level.get_node("Player")
	var boss: Node2D = level.get_node("BossArena").boss
	await _skip_roar(boss)
	player.global_position = Vector2(boss.global_position.x - 170, boss.global_position.y - 62)
	player.velocity = Vector2.ZERO
	player.facing = 1
	player.scream.reset()
	var x := boss.global_position.x
	assert_true(player.start_scream(), "scream started")
	await _frames(60)
	assert_true(boss.global_position.x > x + 30.0, "pushed away: %.0f" % (boss.global_position.x - x))
	assert_eq(boss.pile.size(), 0)
	await _end(level)


func test_trex_rules() -> void:
	assert_true(TRex.prowl_speed(0) < TRex.prowl_speed(2), "a bit faster each time")
	assert_true(TRex.prowl_speed(9) < 420.0 * 0.6, "always much slower than her")
	assert_true(TRex.hurts(TRex.Phase.PROWL))
	for p: int in [TRex.Phase.ROAR, TRex.Phase.REACH, TRex.Phase.LOOK_UP, TRex.Phase.BONKED, TRex.Phase.TAUNT, TRex.Phase.CALM]:
		assert_false(TRex.hurts(p), "harmless: %d" % p)
	assert_true(TRex.is_below(1000.0, 1050.0))
	assert_false(TRex.is_below(1000.0, 1200.0))
	assert_eq(FruitVine.fall_point(Vector2(0, 0), Vector2(50, 400), 1.0), Vector2(50, 400), "lands on his head:")
	assert_eq(FruitVine.climb(400.0, 10.0), FruitVine.SAFE_GRIP, "pulled up to the safe height:")
	assert_eq(FruitVine.climb(200.0, 0.1), 200.0, "never pulled down:")


func test_hint_arrow_only_while_he_can_be_hit() -> void:
	assert_true(Boss.shows_hint(true, false), "arrow while dizzy")
	assert_false(Boss.shows_hint(false, false), "no arrow while dangerous")
	assert_false(Boss.shows_hint(true, true), "no arrow once calm")


func test_signals_dizzy_and_warning_for_a_child() -> void:
	var S := Brain.State
	assert_eq(Boss.signal_for(S.DIZZY, true, false, 2.0), Boss.SIGNAL_DIZZY, "dizzy shows stars")
	assert_eq(Boss.signal_for(S.SCRATCH, false, false, 0.5), Boss.SIGNAL_WARNING, "scratch warns")
	assert_eq(Boss.signal_for(S.ROAR, false, false, Brain.ROAR_TIME - 0.1), Boss.SIGNAL_WARNING, "roar wind-up warns")
	assert_eq(Boss.signal_for(S.ROAR, false, false, Brain.ROAR_TIME - Brain.ROAR_WAVE_AT - 0.1), Boss.SIGNAL_NONE, "wave gone: no more warning")
	assert_eq(Boss.signal_for(S.IDLE, false, false, 1.0), Boss.SIGNAL_NONE, "idle: nothing")
	assert_eq(Boss.signal_for(S.DIZZY, true, true, 1.0), Boss.SIGNAL_NONE, "calm: nothing")
	assert_true(Brain.ROAR_WAVE_AT >= 1.0, "at least 1 s of warning before the roar wave")
	assert_true(Brain.SCRATCH_TIME >= 1.0, "at least 1 s of warning before the charge")
