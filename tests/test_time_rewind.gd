extends "res://tests/test_case.gd"
## Clock world: time rewind rules (pure functions) and a real rewind in the
## level: hold the rewind button and she goes back where she was.

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
const ClockPlatform := preload("res://scripts/level/horloge/clock_platform.gd")
const Crumble := preload("res://scripts/level/horloge/crumble_floor.gd")
const Egg := preload("res://scripts/enemies/coucou_egg.gd")
const Coucou := preload("res://scripts/enemies/coucou_boss.gd")
const CameraZone := preload("res://scripts/level/horloge/camera_zone.gd")
const Prompt := preload("res://scripts/level/horloge/rewind_prompt.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")
const SfxScript := preload("res://scripts/audio/sfx.gd")

const SCENE := "res://scenes/levels/horloge_12_1.tscn"

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_rewind_speeds_up_after_a_second() -> void:
	assert_eq(TimeRewind.speed_for(0.2), 1)
	assert_eq(TimeRewind.speed_for(1.5), TimeRewind.FAST_SPEED)
	assert_eq(TimeRewind.speed_for(4.0), TimeRewind.FASTER_SPEED)
	assert_true(TimeRewind.HISTORY_SECONDS >= 30.0, "30 s of past")


func test_golden_things_are_immune() -> void:
	var n := Node2D.new()
	assert_true(not TimeRewind.is_immune(n), "plain node follows time")
	n.set_meta(TimeRewind.IMMUNE, true)
	assert_true(TimeRewind.is_immune(n), "golden node ignores time")
	assert_true(not TimeRewind.is_immune(null))
	n.free()


func test_music_mirror_position() -> void:
	assert_almost_eq(SfxScript.mirror_position(2.0, 10.0), 8.0, 0.001)
	assert_almost_eq(SfxScript.mirror_position(0.0, 10.0), 0.0, 0.001)
	assert_almost_eq(SfxScript.mirror_position(3.0, 0.0), 0.0, 0.001)
	assert_true(ResourceLoader.exists("res://assets/audio/music/horloge_loop_rev.ogg"), "reversed music")
	assert_true(ResourceLoader.exists("res://assets/audio/music/boss_loop_rev.ogg"), "reversed boss music")


func test_clock_planks_are_functions_of_time() -> void:
	var a := ClockPlatform.offset_at("orbit", 1.0, 200.0, 8.0, 0.0, 0.0)
	var b := ClockPlatform.offset_at("orbit", 1.0 + 8.0, 200.0, 8.0, 0.0, 0.0)
	assert_true(a.distance_to(b) < 0.01, "one turn later, same place")
	assert_almost_eq(a.length(), 200.0, 0.01)
	assert_almost_eq(ClockPlatform.swing_angle(0.0, 3.0, 0.0, 0.8), 0.0, 0.001)
	assert_true(ClockPlatform.offset_at("swing", 0.0, 256.0, 3.0, 0.0, 0.8).y > 255.0, "hangs down")


func test_crumbled_floor_rebuilds_and_rewinds() -> void:
	assert_true(not Crumble.is_broken_at(0.9, 1.0), "whole before")
	assert_true(Crumble.is_broken_at(1.5, 1.0), "broken after")
	assert_true(not Crumble.is_broken_at(1.0 + Crumble.REBUILD + 0.1, 1.0), "rebuilt later")
	assert_almost_eq(Crumble.scatter(1.0, 1.0), 0.0, 0.001)
	assert_almost_eq(Crumble.scatter(1.0 + Crumble.FALL_TIME, 1.0), 1.0, 0.001)


func test_eggs_fly_then_roll_and_only_bump_while_falling() -> void:
	var a := Vector2(1000, -600)
	var b := Vector2(500, 0)
	assert_true(Egg.path(0.0, a, b, 100.0).distance_to(a) < 0.01, "starts in the beak")
	assert_true(Egg.path(Egg.FLIGHT * 0.5, a, b, 100.0).y < -Egg.RADIUS - 100.0, "arcs up")
	var rolled := Egg.path(Egg.FLIGHT + 2.0, a, b, 100.0)
	assert_true(rolled.x < b.x, "rolls away from him")
	assert_true(Egg.path(Egg.FLIGHT + 99.0, a, b, 100.0).x >= 100.0, "stops at the wall")
	assert_true(not Egg.dangerous(0.1) and Egg.dangerous(0.8) and not Egg.dangerous(2.0))


func test_coucou_only_swallows_when_out_and_aims_away() -> void:
	assert_true(Coucou.can_swallow(Coucou.Phase.OUT))
	assert_true(not Coucou.can_swallow(Coucou.Phase.HIDDEN))
	assert_true(not Coucou.can_swallow(Coucou.Phase.DIZZY))
	assert_almost_eq(Coucou.throw_target(1000.0, 950.0, 0.0, 2000.0), 1000.0 - Coucou.MIN_THROW_DIST, 0.01)
	assert_almost_eq(Coucou.throw_target(1000.0, 300.0, 400.0, 2000.0), 400.0, 0.01)


func test_camera_stays_in_the_tower_below_the_top() -> void:
	assert_eq(CameraZone.right_limit(0.0, -2000.0, 1920.0, 4000.0), 1920.0)
	assert_eq(CameraZone.right_limit(-2100.0, -2000.0, 1920.0, 4000.0), 4000.0)


func test_prompt_shows_until_learned() -> void:
	assert_true(Prompt.should_show(false, 1.0))
	assert_true(not Prompt.should_show(true, 1.0))


func test_holding_rewind_brings_her_back() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	for i in 20:
		await _tree.physics_frame
	var tr: Node = TimeRewind.find(level)
	assert_true(tr != null, "the level has time rewind")
	var player: CharacterBody2D = level.get_node("Player")
	var start := player.global_position
	Input.action_press(Actions.MOVE_RIGHT)
	for i in 90:
		await _tree.physics_frame
	Input.action_release(Actions.MOVE_RIGHT)
	for i in 10:
		await _tree.physics_frame
	var moved := player.global_position
	assert_true(moved.x - start.x > 100.0, "she walked: %s -> %s" % [start, moved])
	var t_before: float = tr.get(&"world_time")
	Input.action_press(Actions.REWIND)
	for i in 120:
		await _tree.physics_frame
	assert_true(bool(tr.get(&"rewinding")), "rewinding while held")
	assert_true(float(tr.get(&"world_time")) < t_before, "clock time goes back")
	Input.action_release(Actions.REWIND)
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(player.global_position.x - start.x < 60.0, "back near the start: %s" % player.global_position)
	assert_true(not bool(tr.get(&"rewinding")), "stops on release")
	level.queue_free()
	await _tree.process_frame


func test_backwards_music_is_ready_before_the_first_rewind() -> void:
	# Regression: on the web the reversed song was decoded on the first press
	# (a long freeze). The level now loads it up front.
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.process_frame
	var sfx: Node = _tree.root.get_node("Sfx")
	var cache: Dictionary = sfx.get(&"_rev_cache")
	assert_true(cache.has("horloge_loop"), "level music reversed in advance")
	assert_true(cache.has("boss_loop"), "boss music reversed in advance")
	level.queue_free()
	await _tree.process_frame


func test_coucou_fight_is_longer_and_gets_cross() -> void:
	assert_eq(Coucou.HITS, 5, "five eggs to swallow")
	assert_eq(Coucou.throws_for(0).size(), 3)
	assert_eq(Coucou.throws_for(Coucou.CROSS_FROM).size(), 4, "more eggs when cross")


func test_cassette_whirr_rises_with_speed() -> void:
	assert_true(ResourceLoader.exists("res://assets/audio/sfx/tape.wav"), "tape loop")
	assert_true(SfxScript.tape_pitch(3.0) > SfxScript.tape_pitch(2.0))
	assert_true(SfxScript.tape_pitch(2.0) > SfxScript.tape_pitch(1.0))


func test_egg_knocks_coucou_back() -> void:
	# The returning egg visibly hits him: a jolt back into his clock, then still.
	assert_true(Coucou.knockback(1.0).x > 50.0, "knocked back at the hit")
	assert_eq(Coucou.knockback(0.0), Vector2.ZERO, "still afterwards")
