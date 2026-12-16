extends "res://tests/test_case.gd"
## The Pony sky life: objects wrap around the view and stay near it.

const SkyLife := preload("res://scripts/level/sky_life.gd")


func test_wrapped_x_stays_in_range() -> void:
	for t in [0.0, 13.0, 400.0]:
		for cam in [0.0, 5000.0, 15000.0]:
			var x: float = SkyLife.wrapped_x(0.4, cam, 0.2, 12.0, t, 200.0)
			assert_true(x >= -200.0 and x < 1920.0 + 200.0, "x=%s" % x)


func test_far_layers_move_less_than_near_ones() -> void:
	var far: float = absf(SkyLife.wrapped_x(0.5, 1000.0, 0.06, 0.0, 0.0, 200.0) - SkyLife.wrapped_x(0.5, 0.0, 0.06, 0.0, 0.0, 200.0))
	var near: float = absf(SkyLife.wrapped_x(0.5, 1000.0, 0.26, 0.0, 0.0, 200.0) - SkyLife.wrapped_x(0.5, 0.0, 0.26, 0.0, 0.0, 200.0))
	assert_true(far < near)
