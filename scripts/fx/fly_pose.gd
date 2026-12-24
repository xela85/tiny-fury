extends RefCounted
## How she lies along her path in a hose or out of a cannon: head first (the
## pony: nose first), turning around the middle of her body, never spinning.
## The player's Visual node has its origin at her feet, so it is moved as well
## as turned: her middle stays exactly on the path.

## Her feet below her middle (the rest position of Visual).
const FEET := Vector2(0, 60)
const STAND_TIME := 0.2
const TWEEN := &"fly_pose_tween"


## Pure: the rotation of a body that goes along `dir`.
static func angle_for(dir: Vector2, riding: bool) -> float:
	if dir.is_zero_approx():
		return 0.0
	if not riding:
		return wrapf(dir.angle() + PI / 2.0, -PI, PI)
	return dir.angle() if dir.x >= 0.0 else wrapf(dir.angle() + PI, -PI, PI)


## Lies along `dir`; `upright` 0..1 = how much she is already back on her feet.
static func along(player: Node, dir: Vector2, upright := 0.0) -> void:
	var v := player.get_node_or_null(^"Visual") as Node2D
	if v == null:
		return
	_stop(v)
	if absf(dir.x) > 0.1:
		player.set(&"facing", int(signf(dir.x)))
	_turn(lerpf(angle_for(dir, player.get(&"pony") != null), 0.0, upright), v)


## Back on her feet: at once, or in one short smooth move.
static func stand(player: Node, smooth := false) -> void:
	var v := player.get_node_or_null(^"Visual") as Node2D
	if v == null:
		return
	_stop(v)
	if not smooth or is_zero_approx(v.rotation) or not v.is_inside_tree():
		_turn(0.0, v)
		return
	var tween := v.create_tween()
	tween.tween_method(_turn.bind(v), wrapf(v.rotation, -PI, PI), 0.0, STAND_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	v.set_meta(TWEEN, tween)


static func _turn(angle: float, v: Node2D) -> void:
	v.rotation = angle
	v.position = FEET.rotated(angle)


static func _stop(v: Node2D) -> void:
	if v.has_meta(TWEEN):
		var tween := v.get_meta(TWEEN) as Tween
		if tween != null:
			tween.kill()
		v.remove_meta(TWEEN)
