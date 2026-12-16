extends "res://tests/test_case.gd"
## Sonic scream (issue #11): cooldown rules, wave area, and enemies hit in a
## real tree (fake enemies following the enemy contract).

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Fury := preload("res://scripts/player/fury.gd")
const Scream := preload("res://scripts/player/scream.gd")
const ScreamWave := preload("res://scripts/fx/scream_wave.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")
const SfxScript := preload("res://scripts/audio/sfx.gd")

const TICKS_PER_SECOND := 120


## Minimal enemy: group "enemies", records push/pop calls.
class FakeEnemy extends Node2D:
	var alive := true
	var calls: Array[String] = []
	var push_from := Vector2.INF
	var push_strength := 0.0
	var pop_from := Vector2.INF

	func _ready() -> void:
		add_to_group(&"enemies")

	func is_alive() -> bool:
		return alive

	func push(from_position: Vector2, strength: float) -> void:
		calls.append("push")
		push_from = from_position
		push_strength = strength

	func pop(from_position: Vector2) -> void:
		calls.append("pop")
		pop_from = from_position
		alive = false


var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


# --- Pure rules ---------------------------------------------------------------

func test_issue_numbers() -> void:
	assert_eq(Scream.RANGE, 220.0, "range:")
	assert_eq(Scream.ACTIVE_TIME, 0.25, "active time:")
	assert_eq(Scream.COOLDOWN, 0.6, "cooldown:")


func test_can_scream_only_when_cooldown_is_over() -> void:
	assert_true(Scream.can_scream(0.0))
	assert_false(Scream.can_scream(0.01))
	assert_false(Scream.can_scream(Scream.COOLDOWN))


func test_tick_timer_never_negative() -> void:
	assert_almost_eq(Scream.tick_timer(0.6, 0.25), 0.35)
	assert_eq(Scream.tick_timer(0.1, 1.0), 0.0)
	assert_eq(Scream.tick_timer(0.0, 0.1), 0.0)


func test_cooldown_cycle() -> void:
	var s := Scream.new()
	assert_true(s.start(), "first scream")
	assert_true(s.is_active())
	assert_false(s.start(), "no second scream right away")
	s.tick(Scream.ACTIVE_TIME + 0.01)
	assert_false(s.is_active(), "wave over after 0.25 s")
	assert_false(s.start(), "still cooling down")
	s.tick(Scream.COOLDOWN - Scream.ACTIVE_TIME)
	assert_true(s.start(), "again after 0.6 s")
	s.reset()
	assert_false(s.is_active())
	assert_true(s.start(), "reset clears the cooldown")


func test_wave_reach_grows_to_range() -> void:
	assert_almost_eq(Scream.wave_reach(0.0), Scream.START_REACH)
	assert_true(Scream.wave_reach(0.1) > Scream.START_REACH)
	assert_almost_eq(Scream.wave_reach(Scream.ACTIVE_TIME), Scream.RANGE)
	assert_almost_eq(Scream.wave_reach(5.0), Scream.RANGE)


func test_in_wave_only_in_front() -> void:
	var o := Vector2(100, 100)
	assert_true(Scream.in_wave(o, 1, o + Vector2(200, 0)), "in front, right")
	assert_false(Scream.in_wave(o, 1, o + Vector2(-200, 0)), "behind")
	assert_true(Scream.in_wave(o, -1, o + Vector2(-200, 0)), "in front, left")
	assert_false(Scream.in_wave(o, 1, o + Vector2(230, 0)), "too far")
	assert_false(Scream.in_wave(o, 1, o + Vector2(100, 150)), "too low")
	assert_true(Scream.in_wave(o, 1, o + Vector2(-10, 0)), "overlapping her back")
	assert_false(Scream.in_wave(o, 1, o + Vector2(150, 0), 100.0), "not reached yet")


func test_wave_rings_expand() -> void:
	assert_eq(ScreamWave.ring_progress(0.0, 1), -1.0, "second ring not launched yet")
	var a := ScreamWave.ring_radius(ScreamWave.ring_progress(0.05, 0), 220.0)
	var b := ScreamWave.ring_radius(ScreamWave.ring_progress(0.2, 0), 220.0)
	assert_true(b > a, "ring grows: %s -> %s" % [a, b])
	assert_almost_eq(ScreamWave.ring_radius(1.0, 220.0), 220.0)


func test_sfx_maps_scream_and_super_fury_to_different_sounds() -> void:
	var map := SfxScript.PLAYER_SIGNAL_SOUNDS
	assert_eq(map[&"screamed"], "scream")
	assert_true(map[&"super_fury_started"] != map[&"screamed"], "distinct sounds")


# --- In the tree ----------------------------------------------------------------

func _spawn() -> Array:
	var level := Node2D.new()
	_tree.root.add_child(level)
	var player: CharacterBody2D = PlayerScene.instantiate()
	level.add_child(player)
	player.global_position = Vector2(500, 300)
	return [level, player]


func _enemy(level: Node, at: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	level.add_child(e)
	e.global_position = at
	return e


func test_scream_pushes_then_pops_enemies_in_front() -> void:
	var spawned := _spawn()
	var level: Node2D = spawned[0]
	var player: CharacterBody2D = spawned[1]
	await _frames(2)
	player.facing = 1
	var near := _enemy(level, player.global_position + Vector2(50, 0))
	var far := _enemy(level, player.global_position + Vector2(200, 20))
	var behind := _enemy(level, player.global_position + Vector2(-150, 0))
	var out := _enemy(level, player.global_position + Vector2(400, 0))
	var events: Array[String] = []
	player.screamed.connect(func() -> void: events.append("scream"))
	player.fury_not_ready.connect(func() -> void: events.append("not_ready"))

	assert_true(player.start_scream(), "scream starts")
	assert_eq(events, ["scream"] as Array[String], "screamed, no fury_not_ready:")
	assert_true(player.powering, "power pose")
	assert_eq(near.calls, ["push", "pop"] as Array[String], "near enemy hit at once:")
	assert_eq(near.push_strength, Scream.PUSH_STRENGTH)
	assert_eq(near.pop_from, player.global_position)
	await _frames(int(Scream.ACTIVE_TIME * TICKS_PER_SECOND) + 2)
	assert_eq(far.calls, ["push", "pop"] as Array[String], "far enemy hit when the wave arrives:")
	assert_eq(near.calls.size(), 2, "each enemy hit once")
	assert_eq(behind.calls.size(), 0, "nothing behind her")
	assert_eq(out.calls.size(), 0, "nothing out of range")
	await _frames(int((player.SCREAM_POSE_TIME - Scream.ACTIVE_TIME) * TICKS_PER_SECOND) + 2)
	assert_false(player.powering, "pose is short (~0.3 s)")
	level.queue_free()
	await _tree.process_frame


func test_scream_skips_popped_enemies_and_respects_cooldown() -> void:
	var spawned := _spawn()
	var level: Node2D = spawned[0]
	var player: CharacterBody2D = spawned[1]
	await _frames(2)
	player.facing = -1
	var dead := _enemy(level, player.global_position + Vector2(-50, 0))
	dead.alive = false
	assert_true(player.start_scream())
	assert_eq(dead.calls.size(), 0, "already popped enemies are ignored")
	assert_false(player.start_scream(), "cooldown")
	await _frames(int(Scream.COOLDOWN * TICKS_PER_SECOND) + 2)
	var fresh := _enemy(level, player.global_position + Vector2(-50, 0))
	assert_true(player.start_scream(), "ready again after 0.6 s")
	assert_eq(fresh.calls, ["push", "pop"] as Array[String])
	level.queue_free()
	await _tree.process_frame


func test_power_button_screams_and_rage_button_starts_super_fury() -> void:
	var spawned := _spawn()
	var level: Node2D = spawned[0]
	var player: CharacterBody2D = spawned[1]
	await _frames(2)
	var screams := [0]
	player.screamed.connect(func() -> void: screams[0] += 1)
	Input.action_press(Actions.POWER)
	await _frames(2)
	Input.action_release(Actions.POWER)
	assert_eq(screams[0], 1, "POWER screams:")
	assert_true(level.get_node_or_null("ScreamWave") != null, "wave drawn in the level")
	await _frames(int(Scream.COOLDOWN * TICKS_PER_SECOND) + 2)
	player.add_fury(Fury.MAX)
	Input.action_press(Actions.RAGE)
	await _frames(2)
	Input.action_release(Actions.RAGE)
	assert_true(player.is_super_furious(), "full meter: RAGE starts the super fury")
	assert_eq(screams[0], 1, "no scream when the super fury starts")
	level.queue_free()
	await _tree.process_frame
