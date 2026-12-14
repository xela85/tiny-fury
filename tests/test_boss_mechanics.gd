extends "res://tests/test_case.gd"
## Each boss has its own trick (rocks, ice, waves, sky). Pure rules + smoke.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Rock := preload("res://scripts/enemies/falling_rock.gd")
const WaveScript := preload("res://scripts/enemies/tidal_wave.gd")
const Ankylo := preload("res://scripts/enemies/ankylosaure_boss.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_brain_stun_only_while_on_the_move() -> void:
	var brain := Brain.new(1000.0, 100.0, 1800.0)
	assert_true(not brain.stun(), "no stun while waiting")
	brain.start()
	assert_true(not brain.stun(), "no stun during the roar")
	brain.state = Brain.State.CHARGE
	assert_true(brain.stun(6.0), "stun while charging")
	assert_eq(brain.state, Brain.State.DIZZY)
	assert_eq(brain.time_left, 6.0)
	assert_true(not brain.stun(), "already dizzy")


func test_charge_speed_is_adjustable() -> void:
	var brain := Brain.new(1000.0, 100.0, 1800.0)
	brain.state = Brain.State.CHARGE
	brain.facing = 1
	brain.charge_speed = 100.0
	brain.tick(1.0, 0.0)
	assert_eq(brain.x, 1100.0)


func test_rock_height_and_hit_zone() -> void:
	assert_eq(Rock.height_at(0.5, 1.0, 0.25, 700.0), 700.0, "waits in the sky:")
	assert_eq(Rock.height_at(1.25, 1.0, 0.25, 700.0), 0.0, "on the ground:")
	assert_true(Rock.height_at(1.1, 1.0, 0.25, 700.0) < 700.0, "falling")
	assert_true(Rock.is_under(100.0, 150.0, 0.0, 0.0, 90.0), "standing under it")
	assert_true(not Rock.is_under(100.0, 300.0, 0.0, 0.0, 90.0), "stepped aside")
	assert_true(not Rock.is_under(100.0, 100.0, -300.0, 0.0, 90.0), "jumping over it")


func test_ankylosaure_boulder_limit() -> void:
	assert_eq(Ankylo.boulder_limit(500.0, 1, 1000.0, 110.0), 890.0, "stops before it:")
	assert_eq(Ankylo.boulder_limit(1500.0, -1, 1000.0, 110.0), 1110.0, "from the right:")
	assert_true(is_nan(Ankylo.boulder_limit(500.0, 1, 300.0, 110.0)), "boulder behind him")
	assert_true(is_nan(Ankylo.boulder_limit(500.0, 1, 560.0, 110.0)), "too close")


func test_ankylosaure_charge_bumps_into_the_boulder() -> void:
	var boss := (load("res://scenes/enemies/ankylosaure_boss.tscn") as PackedScene).instantiate() as Ankylo
	_tree.root.add_child(boss)
	boss.position = Vector2(300, 0)
	boss.setup(null, 100.0, 1800.0)
	var rock := Rock.new()
	_tree.root.add_child(rock)
	rock.position = Vector2(1000, 0)
	boss._boulder = rock
	boss.brain.facing = 1
	boss.brain.state = Brain.State.CHARGE
	boss.brain.x = 300.0
	boss._handle([Brain.EV_CHARGE] as Array[StringName])
	assert_eq(boss.brain.max_x, 890.0, "charge stops at the boulder:")
	for i in 140:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.DIZZY, "bumped, dizzy:")
	assert_eq(boss.brain.max_x, 1800.0, "limits restored:")
	assert_true(boss.brain.time_left > Brain.DIZZY_TIME - 1.0, "dizzy longer:")
	boss.queue_free()


func test_glacier_slides_back_once_then_dizzy() -> void:
	var Glacier := load("res://scripts/enemies/glacier_boss.gd")
	assert_true(Glacier.should_ricochet(1, 0), "one bounce left")
	assert_true(not Glacier.should_ricochet(0, 0), "none left")
	var boss := (load("res://scenes/enemies/glacier_boss.tscn") as PackedScene).instantiate()
	_tree.root.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	boss.brain.facing = 1
	boss.brain.state = Brain.State.CHARGE
	boss.brain.x = 1790.0
	for i in 20:
		await _tree.physics_frame
	assert_eq(boss.brain.facing, -1, "bounced off the right wall:")
	assert_eq(boss.brain.state, Brain.State.CHARGE, "still sliding:")
	boss.brain.x = 120.0
	for i in 20:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.DIZZY, "second wall: dizzy")
	boss.queue_free()


func test_wave_rules() -> void:
	var Wave := WaveScript
	assert_eq(Wave.wave_x(0.5, 1.4, 500.0), 0.0, "warning first:")
	assert_eq(Wave.wave_x(2.4, 1.4, 500.0), 500.0, "then it rolls:")
	assert_true(Wave.catches(500.0, 560.0, 0.0), "on the sand: caught")
	assert_true(not Wave.catches(500.0, 560.0, 200.0), "jumping over it")
	assert_true(not Wave.catches(500.0, 900.0, 0.0), "far away")


func test_crab_shakes_off_bumps_and_is_washed_by_waves() -> void:
	var boss := (load("res://scenes/enemies/crab_king_boss.tscn") as PackedScene).instantiate()
	_tree.root.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	boss.brain.facing = 1
	boss.brain.state = Brain.State.CHARGE
	boss.brain.x = 1795.0
	for i in 10:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.IDLE, "wall bump: not dizzy")
	var wave := WaveScript.new()
	wave.direction = -1
	wave.length = 1700.0
	wave.warn_time = 0.0
	wave.speed = 2000.0
	wave.boss = boss
	_tree.root.add_child(wave)
	wave.global_position = Vector2(1800, 0)
	boss.brain.state = Brain.State.SCRATCH
	for i in 60:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.DIZZY, "washed by the wave:")
	boss.queue_free()


func test_nuagosaure_flies_and_comes_down_when_dizzy() -> void:
	var Nuago := load("res://scripts/enemies/nuagosaure_boss.gd")
	assert_eq(Nuago.hover_target(Brain.State.CHARGE), Nuago.HOVER_HIGH, "high while charging:")
	assert_eq(Nuago.hover_target(Brain.State.DIZZY), Nuago.HOVER_DIZZY, "low when dizzy:")
	assert_eq(Nuago.hover_target(Brain.State.CALM), 0.0, "on the ground when calm:")
	assert_true(Nuago.is_airborne(Nuago.HOVER_HIGH), "airborne up there")
	assert_true(not Nuago.is_airborne(Nuago.HOVER_DIZZY), "reachable when dizzy")
	var boss := (load("res://scenes/enemies/nuagosaure_boss.tscn") as PackedScene).instantiate()
	_tree.root.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	boss.brain.facing = 1
	boss.brain.state = Brain.State.CHARGE
	boss.brain.x = 1795.0
	for i in 120:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.DIZZY, "bumped the wall")
	assert_true(boss.position.y < 0.0 and boss.position.y > -Nuago.HOVER_HIGH, "coming down:")
	boss.queue_free()


func test_boss_fight_has_its_own_music() -> void:
	var arena_script: GDScript = load("res://scripts/level/boss_arena.gd")
	var sfx_script: GDScript = load("res://scripts/audio/sfx.gd")
	assert_eq(arena_script.BOSS_MUSIC, "boss_loop", "boss track:")
	assert_true(sfx_script.load_stream(sfx_script.MUSIC_DIR, "boss_loop") != null, "boss_loop.ogg exists")
