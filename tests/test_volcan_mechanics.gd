extends "res://tests/test_case.gd"
## Volcano gadgets: the lava raft (pure helpers + it carries her) and the
## rhythmic geyser (state at time t, no launch while resting).

const Geyser := preload("res://scripts/hazards/geyser.gd")
const LavaRaft := preload("res://scripts/level/lava_raft.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


# --- Raft (pure) ------------------------------------------------------------

func test_raft_period_matches_its_ferry_speed() -> void:
	var period := LavaRaft.period_for_speed(450.0)
	assert_almost_eq(period, 900.0 / LavaRaft.SPEED, 0.001)
	# Mean speed over a full round trip.
	assert_almost_eq(2.0 * 450.0 / period, LavaRaft.SPEED, 0.001)


func test_raft_trip_is_flush_with_both_banks() -> void:
	# Pit from x=1000 to x=1640 (10 tiles), raft 3 tiles wide (192 px).
	var trip := LavaRaft.trip_between(1000.0, 1640.0, 3)
	assert_almost_eq(trip.x, 1096.0, 0.001, "origin x:")
	assert_almost_eq(trip.y, 448.0, 0.001, "travel:")
	var start := LavaRaft.offset_at(0.0, Vector2(trip.y, 0), 10.0)
	assert_almost_eq(trip.x + start.x - 96.0, 1000.0, 0.001, "left edge on the left bank:")
	var end := LavaRaft.offset_at(5.0, Vector2(trip.y, 0), 10.0)
	assert_almost_eq(trip.x + end.x + 96.0, 1640.0, 0.001, "right edge on the right bank:")


func test_raft_comes_back_to_the_start() -> void:
	var back := LavaRaft.offset_at(10.0, Vector2(448, 0), 10.0)
	assert_almost_eq(back.x, 0.0, 0.001, "round trip:")


func test_ferry_waits_until_she_boards() -> void:
	assert_eq(LavaRaft.next_target(0.0, 0.0, false, false, 99.0), 0.0, "empty at home: waits")
	assert_eq(LavaRaft.next_target(0.0, 0.0, true, false, 0.0), 1.0, "she boards: leaves")


func test_ferry_never_turns_around_mid_lava() -> void:
	assert_eq(LavaRaft.next_target(0.4, 1.0, false, false, 9.0), 1.0, "keeps going without her")
	assert_eq(LavaRaft.next_target(0.4, 0.0, true, false, 0.0), 0.0, "keeps going home")


func test_ferry_waits_at_far_bank_then_goes_home() -> void:
	assert_eq(LavaRaft.next_target(1.0, 1.0, true, true, 0.0), 1.0, "just arrived with her: waits")
	assert_eq(LavaRaft.next_target(1.0, 1.0, false, false, 0.5), 1.0, "just emptied: waits")
	assert_eq(LavaRaft.next_target(1.0, 1.0, false, false, LavaRaft.RETURN_DELAY), 0.0, "empty long enough: home")
	assert_eq(LavaRaft.next_target(1.0, 1.0, true, false, 0.0), 0.0, "she boards again: back")


func test_ferry_progress_and_rims() -> void:
	assert_almost_eq(LavaRaft.step_progress(0.0, 1.0, 450.0, 1.0), LavaRaft.SPEED / 450.0, 0.0001, "speed:")
	assert_eq(LavaRaft.step_progress(0.99, 1.0, 450.0, 1.0), 1.0, "clamped at the bank")
	assert_almost_eq(LavaRaft.eased(0.0), 0.0, 0.0001, "home:")
	assert_almost_eq(LavaRaft.eased(1.0), 1.0, 0.0001, "far bank:")
	assert_true(LavaRaft.rims_up(0.5, 1.0), "rim up while moving")
	assert_false(LavaRaft.rims_up(1.0, 1.0), "rim down at a bank")
	assert_true(LavaRaft.stands_on(Vector2(55, 600), 28.0, Vector2(0, 600), 96.0), "on it, against the rim")
	assert_false(LavaRaft.stands_on(Vector2(-110, 600), 28.0, Vector2(0, 600), 96.0), "one foot still on the bank")
	assert_false(LavaRaft.stands_on(Vector2(140, 600), 28.0, Vector2(0, 600), 96.0), "on the bank beyond")
	assert_false(LavaRaft.stands_on(Vector2(0, 500), 28.0, Vector2(0, 600), 96.0), "jumping above")


# --- Geyser rhythm (pure) ---------------------------------------------------

func test_geyser_without_rhythm_is_always_active() -> void:
	for t in [0.0, 0.7, 5.3, 99.0]:
		assert_eq(Geyser.state_at(t, 0.0, 1.5, 1.0), Geyser.State.ACTIVE, "t=%s" % t)


func test_geyser_rhythm_active_rest_warning() -> void:
	# 3 s cycle: active 0-1.5, rest 1.5-2.0, warning 2.0-3.0.
	assert_eq(Geyser.state_at(0.0, 3.0, 1.5, 1.0), Geyser.State.ACTIVE, "start:")
	assert_eq(Geyser.state_at(1.49, 3.0, 1.5, 1.0), Geyser.State.ACTIVE, "end of eruption:")
	assert_eq(Geyser.state_at(1.6, 3.0, 1.5, 1.0), Geyser.State.REST, "rest:")
	assert_eq(Geyser.state_at(2.0, 3.0, 1.5, 1.0), Geyser.State.WARNING, "warning starts 1 s before:")
	assert_eq(Geyser.state_at(2.99, 3.0, 1.5, 1.0), Geyser.State.WARNING, "warning to the end:")
	assert_eq(Geyser.state_at(3.0, 3.0, 1.5, 1.0), Geyser.State.ACTIVE, "next cycle:")
	assert_eq(Geyser.state_at(7.4, 3.0, 1.5, 1.0), Geyser.State.ACTIVE, "cycles repeat:")


func test_geyser_phase_shifts_the_cycle() -> void:
	assert_eq(Geyser.state_at(0.0, 3.0, 1.5, 1.0, 0.5), Geyser.State.REST, "half a cycle later:")
	assert_eq(Geyser.state_at(0.0, 3.0, 1.5, 1.0, 0.75), Geyser.State.WARNING, "three quarters:")


func test_geyser_only_launches_while_active() -> void:
	assert_true(Geyser.launches_in(Geyser.State.ACTIVE), "active launches")
	assert_false(Geyser.launches_in(Geyser.State.REST), "rest does not")
	assert_false(Geyser.launches_in(Geyser.State.WARNING), "warning does not")


func test_geyser_warning_progress_goes_from_0_to_1() -> void:
	assert_almost_eq(Geyser.warning_progress(1.0, 3.0, 1.0), 0.0, 0.001, "not warning:")
	assert_almost_eq(Geyser.warning_progress(2.0, 3.0, 1.0), 0.0, 0.001, "start:")
	assert_almost_eq(Geyser.warning_progress(2.5, 3.0, 1.0), 0.5, 0.001, "middle:")
	assert_almost_eq(Geyser.warning_progress(2.0, 0.0, 1.0), 0.0, 0.001, "no rhythm:")


# --- Multi-frame ------------------------------------------------------------

func _body() -> CharacterBody2D:
	var body := preload("res://scenes/player/player.tscn").instantiate() as CharacterBody2D
	return body


func test_raft_carries_her_across_while_she_holds_right() -> void:
	Actions.register_actions()
	var raft := AnimatableBody2D.new()
	raft.set_script(LavaRaft)
	raft.travel = Vector2(384, 0)
	raft.position = Vector2(0, 600)
	_tree.root.add_child(raft)
	var player := _body()
	player.position = raft.position + Vector2(0, -70)
	_tree.root.add_child(player)
	for i in 20:
		await _tree.physics_frame
	assert_almost_eq(raft.position.x, 0.0, 2.0, "waits at home before she is on:")
	Input.action_press(Actions.MOVE_RIGHT)
	var lowest := 0.0
	for i in int(5.5 * Engine.physics_ticks_per_second):
		await _tree.physics_frame
		if raft.position.x >= 383.0:
			break # no bank in this test: stop before she walks off the far end
		lowest = maxf(lowest, player.global_position.y)
	Input.action_release(Actions.MOVE_RIGHT)
	assert_almost_eq(raft.position.x, 384.0, 1.0, "reached the far bank:")
	assert_true(lowest < raft.position.y, "she stayed on board, lowest y=%.0f" % lowest)
	player.queue_free()
	raft.queue_free()
	await _tree.process_frame


func test_resting_geyser_does_not_launch_and_active_one_does() -> void:
	Actions.register_actions()
	var geyser := Area2D.new()
	geyser.set_script(Geyser)
	geyser.rhythm_period = 3.0
	geyser.rhythm_phase = 0.5 # starts resting
	_tree.root.add_child(geyser)
	var player := _body()
	player.position = geyser.position + Vector2(0, -60)
	_tree.root.add_child(player)
	for i in 30:
		await _tree.physics_frame
	assert_eq(geyser.current_state(), Geyser.State.REST, "resting at the start:")
	assert_true(player.velocity.y > -500.0, "not launched while resting, vy=%.0f" % player.velocity.y)
	# Fast-forward to the eruption.
	geyser._time = 1.5 # phase 0.5: cycle position 0 = start of the eruption
	var launched := false
	for i in 120:
		player.global_position = geyser.global_position + Vector2(0, -20)
		player.velocity = Vector2.ZERO
		await _tree.physics_frame
		if player.velocity.y < -1000.0:
			launched = true
			break
	assert_true(launched, "launched once it erupts")
	player.queue_free()
	geyser.queue_free()
	await _tree.process_frame
