extends "res://tests/test_case.gd"

const Crottin := preload("res://scripts/fx/crottin.gd")
const Pony := preload("res://scripts/player/pony.gd")


func test_falls_then_rests() -> void:
	assert_true(Crottin.height_at(0.0, 70.0) > 60.0)
	assert_true(Crottin.height_at(Crottin.FALL * 0.5, 70.0) < Crottin.height_at(0.0, 70.0))
	assert_eq(Crottin.height_at(Crottin.FALL + 0.1, 70.0), 0.0)


func test_squash_bounces_back() -> void:
	assert_eq(Crottin.squash_at(0.0), 1.0)
	assert_true(Crottin.squash_at(Crottin.FALL + 0.03) < 1.0)
	assert_eq(Crottin.squash_at(Crottin.FALL + 1.0), 1.0)


func test_poop_delay_range() -> void:
	assert_eq(Pony.next_poop_delay(0.0), 6.0)
	assert_eq(Pony.next_poop_delay(1.0), 12.0)
	assert_eq(Pony.next_poop_delay(5.0), 12.0)
