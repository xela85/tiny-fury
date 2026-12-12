extends "res://tests/test_case.gd"

const Player := preload("res://scripts/player/player.gd")


func test_accelerates_toward_run_speed() -> void:
	var vx := Player.step_horizontal(0.0, 1.0, 0.1)
	assert_true(vx > 0.0, "should move right")
	assert_true(vx <= Player.RUN_SPEED, "should not exceed run speed")


func test_reaches_run_speed_and_caps() -> void:
	var vx := 0.0
	for i in 100:
		vx = Player.step_horizontal(vx, 1.0, 1.0 / 60.0)
	assert_almost_eq(vx, Player.RUN_SPEED)


func test_friction_stops_player() -> void:
	var vx := Player.RUN_SPEED
	for i in 100:
		vx = Player.step_horizontal(vx, 0.0, 1.0 / 60.0)
	assert_almost_eq(vx, 0.0)


func test_gravity_is_capped() -> void:
	assert_almost_eq(Player.apply_gravity(Player.MAX_FALL_SPEED, 1.0), Player.MAX_FALL_SPEED)


func test_can_jump_from_floor_with_buffer() -> void:
	assert_true(Player.can_jump(true, 0.0, 0.1))


func test_coyote_time_allows_late_jump() -> void:
	assert_true(Player.can_jump(false, 0.05, 0.1))


func test_no_jump_in_mid_air() -> void:
	assert_false(Player.can_jump(false, 0.0, 0.1))


func test_no_jump_without_press() -> void:
	assert_false(Player.can_jump(true, 0.1, 0.0))


func test_jump_is_high_enough_for_platforms() -> void:
	# Peak height = v^2 / (2g). Must clear the 140px-high test platforms easily.
	var peak := Player.JUMP_VELOCITY * Player.JUMP_VELOCITY / (2.0 * Player.GRAVITY)
	assert_true(peak > 180.0, "jump peak %s too low" % peak)


func test_tiny_drops_are_not_landings() -> void:
	assert_false(Player.is_real_landing(0.0), "standing still is not a landing")
	assert_false(Player.is_real_landing(Player.LAND_MIN_SPEED), "tiny drop: no squash")
	assert_true(Player.is_real_landing(-Player.JUMP_VELOCITY), "normal jump lands")


func test_big_landing_only_after_big_fall() -> void:
	# A normal jump on flat ground lands at -JUMP_VELOCITY: no shake.
	assert_false(Player.is_big_landing(-Player.JUMP_VELOCITY), "flat jump should not shake")
	assert_true(Player.is_big_landing(Player.MAX_FALL_SPEED), "max-speed fall should shake")


func test_knockback_never_pushes_into_a_pit() -> void:
	var push := Player.knockback_velocity(Vector2(100, 0), Vector2(50, 0))
	assert_eq(Player.safe_knockback(push, true), push, "pushed away when there is ground:")
	var safe := Player.safe_knockback(push, false)
	assert_eq(safe.x, 0.0, "no sideways push over a pit:")
	assert_true(safe.y < 0.0, "still hops")
