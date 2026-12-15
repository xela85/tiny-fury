extends "res://tests/test_case.gd"
## The tide waits for the heroine near deep-water buoys (#89, quality round 3).

const Tide := preload("res://scripts/level/tide.gd")
const PER := 10.0
const PLAT := 3.0


func test_low_rest_is_skipped_near_deep_buoys() -> void:
	var t := Tide.time_toward_high(1.0, PER, PLAT)
	assert_true(is_equal_approx(t, PLAT), "the rise starts at once (t=%f)" % t)


func test_a_rise_or_high_rest_is_kept() -> void:
	assert_true(is_equal_approx(Tide.time_toward_high(4.0, PER, PLAT), 4.0), "rising")
	assert_true(is_equal_approx(Tide.time_toward_high(6.0, PER, PLAT), 6.0), "high rest")


func test_a_fall_turns_into_a_rise_at_the_same_level() -> void:
	for t in [8.2, 9.0, 9.9, 18.5]:
		var before := Tide.level_at(t, PER, PLAT)
		var turned := Tide.time_toward_high(t, PER, PLAT)
		var after := Tide.level_at(turned, PER, PLAT)
		assert_true(absf(before - after) < 0.01, "same water level at t=%f (%f vs %f)" % [t, before, after])
		assert_true(Tide.next_is_rise(turned, PER, PLAT) or fposmod(turned, PER) < PER / 2.0, "now rising at t=%f" % t)


func test_high_tide_holds_only_near_deep_buoys() -> void:
	assert_true(Tide.holds_high(1.0, true), "holds near buoys")
	assert_false(Tide.holds_high(1.0, false), "flows elsewhere")
	assert_false(Tide.holds_high(0.4, true), "still rising")
