extends "res://tests/test_case.gd"
## Pure fury meter logic (issue #10).

const Fury := preload("res://scripts/player/fury.gd")
const FuryGauge := preload("res://scripts/ui/fury_gauge.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Star := preload("res://scripts/pickups/star.gd")
const FuryAura := preload("res://scripts/fx/fury_aura.gd")


func test_starts_empty() -> void:
	var f := Fury.new()
	assert_eq(f.value, 0)
	assert_false(f.is_full())
	assert_false(f.is_super())


func test_gains_match_design() -> void:
	assert_eq(Fury.GAIN_BOLT, 20)
	assert_eq(Fury.GAIN_ENEMY_POPPED, 10)
	assert_eq(Fury.GAIN_HIT, 15)
	assert_eq(Fury.MAX, 100)
	assert_almost_eq(Fury.SUPER_TIME, 6.0)
	assert_almost_eq(Fury.SUPER_SPEED_MULTIPLIER, 1.3)


func test_add_clamps_to_max() -> void:
	var f := Fury.new()
	for i in 4:
		assert_eq(f.add(Fury.GAIN_BOLT), 20)
	assert_eq(f.value, 80)
	assert_false(f.is_full())
	assert_eq(f.add(Fury.GAIN_HIT), 15)
	assert_eq(f.add(Fury.GAIN_HIT), 5, "only up to the max:")
	assert_eq(f.value, 100)
	assert_true(f.is_full())
	assert_eq(Fury.filled(10, -50), 0, "never below 0:")


func test_cannot_activate_unless_full() -> void:
	var f := Fury.new()
	f.add(99)
	assert_false(f.activate())
	assert_false(f.is_super())


func test_super_fury_lasts_six_seconds() -> void:
	var f := Fury.new()
	f.add(100)
	assert_true(f.activate())
	assert_true(f.is_super())
	assert_eq(f.value, 0, "meter emptied:")
	assert_almost_eq(f.speed_multiplier(), 1.3)
	assert_almost_eq(f.display_ratio(), 1.0)
	assert_false(f.activate(), "no double activation")
	var ended := false
	for i in 59:
		ended = f.tick(0.1) or ended
	assert_false(ended, "still active after 5.9 s")
	assert_true(f.is_super())
	assert_almost_eq(f.display_ratio(), 0.1 / 6.0, 0.01)
	assert_true(f.tick(0.2), "ends at 6 s")
	assert_false(f.is_super())
	assert_almost_eq(f.speed_multiplier(), 1.0)
	assert_false(f.tick(0.1), "ended signal only once")


func test_no_gain_during_super_fury() -> void:
	var f := Fury.new()
	f.add(100)
	f.activate()
	assert_eq(f.add(Fury.GAIN_BOLT), 0)
	assert_eq(f.value, 0)


func test_gauge_ratio() -> void:
	assert_almost_eq(Fury.gauge_ratio(50, 0.0), 0.5)
	assert_almost_eq(Fury.gauge_ratio(0, 3.0), 0.5)
	assert_almost_eq(Fury.gauge_ratio(250, 0.0), 1.0)


func test_gauge_flashes_only_when_full() -> void:
	assert_false(FuryGauge.flash_on(false, 0.0))
	assert_true(FuryGauge.flash_on(true, 0.0))
	assert_false(FuryGauge.flash_on(true, FuryGauge.FLASH_PERIOD * 1.5))


func test_hud_hearts_filled() -> void:
	assert_true(Hud.heart_filled(0, 1))
	assert_false(Hud.heart_filled(1, 1))
	assert_false(Hud.heart_filled(0, 0))


func test_star_shape_has_ten_points() -> void:
	var pts := Star.star_points(10.0, 5.0)
	assert_eq(pts.size(), 10)
	assert_almost_eq(pts[0].length(), 10.0)
	assert_almost_eq(pts[1].length(), 5.0)


func test_aura_pulse_stays_close_to_one() -> void:
	for i in 20:
		var s := FuryAura.pulse(i * 0.13)
		assert_true(s >= 0.9 and s <= 1.1, "pulse %s" % s)


func test_gauge_wobble_is_small_and_settles() -> void:
	assert_eq(FuryGauge.wobble_offset(0.0), 0.0, "no wobble when idle:")
	for i in 10:
		var o := FuryGauge.wobble_offset(FuryGauge.WOBBLE_TIME * i / 10.0)
		assert_true(absf(o) <= FuryGauge.WOBBLE_AMPLITUDE, "wobble %s" % o)
