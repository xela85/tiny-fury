extends "res://tests/test_case.gd"
## Pure heart logic (scripts/player/health.gd) and knockback rule.

const Health := preload("res://scripts/player/health.gd")
const Player := preload("res://scripts/player/player.gd")


func test_starts_with_three_full_hearts() -> void:
	var h := Health.new()
	assert_eq(h.current, 3)
	assert_eq(h.max_hearts, 3)
	assert_false(h.is_dead())
	assert_false(h.is_invincible())


func test_hit_removes_one_heart_and_grants_invincibility() -> void:
	var h := Health.new()
	assert_true(h.hit(), "first hit should land")
	assert_eq(h.current, 2)
	assert_true(h.is_invincible())
	assert_almost_eq(h.invincible_left, Health.INVINCIBILITY_TIME)


func test_hits_ignored_while_invincible() -> void:
	var h := Health.new()
	h.hit()
	h.tick(1.0)
	assert_false(h.hit(), "still invincible after 1 s")
	assert_eq(h.current, 2)
	h.tick(0.6)
	assert_false(h.is_invincible(), "invincibility lasts 1.5 s")
	assert_true(h.hit(), "hit lands after invincibility")
	assert_eq(h.current, 1)


func test_three_hits_kill_and_never_below_zero() -> void:
	var h := Health.new()
	for i in 3:
		h.hit()
		h.tick(Health.INVINCIBILITY_TIME)
	assert_true(h.is_dead())
	assert_eq(h.current, 0)
	assert_false(h.hit(), "no hit once at 0 hearts")
	assert_eq(Health.damaged(1, 5), 0)
	assert_eq(Health.damaged(3, -2), 3, "negative damage heals nothing")


func test_refill_restores_full_hearts() -> void:
	var h := Health.new()
	h.hit(3)
	assert_true(h.is_dead())
	h.refill(0.5)
	assert_eq(h.current, 3)
	assert_almost_eq(h.invincible_left, 0.5)


func test_blink_toggles_only_while_invincible() -> void:
	assert_true(Health.blink_visible(0.0))
	var seen_hidden := false
	var seen_visible := false
	for i in 20:
		var v := Health.blink_visible(0.05 + i * 0.07)
		seen_hidden = seen_hidden or not v
		seen_visible = seen_visible or v
	assert_true(seen_hidden and seen_visible, "should blink")


func test_knockback_pushes_away_from_source() -> void:
	var right := Player.knockback_velocity(Vector2(0, 0), Vector2(50, 0))
	assert_almost_eq(right.x, Player.KNOCKBACK_SPEED)
	assert_true(right.y < 0.0, "small hop up")
	var left := Player.knockback_velocity(Vector2(100, 0), Vector2(50, 0))
	assert_almost_eq(left.x, -Player.KNOCKBACK_SPEED)
	assert_almost_eq(Player.KNOCKBACK_SPEED, 300.0)
