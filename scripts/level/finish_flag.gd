extends Area2D
## Finish flag. Origin on the ground at the foot of the flag. The first touch
## by the heroine throws a big confetti party and emits `reached`; the level
## decides what comes next (see level.gd). Never blocks movement.

signal reached(player: Node2D)

const CheckpointScript := preload("res://scripts/level/checkpoint.gd")
const TEX := preload("res://assets/sprites/tiles/jungle/decor/finish_flag.svg")

const TRIGGER_SIZE := Vector2(140, 260)
## Confetti party: bursts spread over a short time around the flag.
const PARTY_BURSTS := 6
const PARTY_INTERVAL := 0.25
const PARTY_AMOUNT := 120
const PARTY_SPREAD := Vector2(260, 120)

var done := false
## Locked (hidden, cannot be touched) until a boss is beaten: see
## boss_arena.gd, which calls `lock()` and later `unlock()`.
var locked := false
var _flag: Sprite2D


func _ready() -> void:
	monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = TRIGGER_SIZE
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -TRIGGER_SIZE.y / 2)
	add_child(collision)
	_flag = Sprite2D.new()
	_flag.name = "Flag"
	_flag.texture = TEX
	_flag.centered = false
	_flag.offset = Vector2(-TEX.get_width() / 2.0, -TEX.get_height())
	add_child(_flag)
	_flag.visible = not locked
	body_entered.connect(_on_body_entered)
	# Gentle sway so it catches the eye from afar.
	var sway := create_tween().set_loops()
	sway.tween_property(_flag, "skew", 0.06, 0.8).set_trans(Tween.TRANS_SINE)
	sway.tween_property(_flag, "skew", -0.06, 0.8).set_trans(Tween.TRANS_SINE)


## Pure: where burst `index` (0..PARTY_BURSTS-1) of the party goes, relative
## to the flag's foot. Alternates left/right and climbs a little.
static func burst_offset(index: int) -> Vector2:
	var side := -1.0 if index % 2 == 0 else 1.0
	var t := float(index) / maxf(1.0, PARTY_BURSTS - 1.0)
	return Vector2(side * PARTY_SPREAD.x * (0.4 + 0.6 * t), -150.0 - PARTY_SPREAD.y * t)


## Hides the flag until `unlock()`.
func lock() -> void:
	locked = true
	if _flag != null:
		_flag.visible = false


## The flag drops in from the sky with a bounce. If the heroine already
## stands on it, the party starts right away.
func unlock() -> void:
	if not locked:
		return
	locked = false
	_flag.visible = true
	_flag.position = Vector2(0, -500)
	var drop := create_tween()
	drop.tween_property(_flag, "position", Vector2.ZERO, 0.5) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Fx.sparkle(global_position + Vector2(0, -120))
	Fx.pop_text(global_position + Vector2(0, -320), "Le drapeau !", Color("#ffd93b"))
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node2D) -> void:
	if done or locked or not body.has_method(&"add_star"):
		return
	celebrate(body)


func celebrate(player: Node2D) -> void:
	if done:
		return
	done = true
	CheckpointScript.play_sfx(self, &"victory")
	Fx.shake(8.0, 0.4)
	Fx.pop_text(global_position + Vector2(0, -260), "BRAVO !", Color("#ff6fd8"))
	_flag.scale = Vector2(1.3, 0.8)
	var bounce := create_tween()
	bounce.tween_property(_flag, "scale", Vector2.ONE, 0.6) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var party := create_tween()
	for i in PARTY_BURSTS:
		party.tween_callback(func() -> void:
			Fx.confetti(global_position + burst_offset(i), PARTY_AMOUNT)
			Fx.sparkle(global_position + burst_offset(i) * 0.5))
		party.tween_interval(PARTY_INTERVAL)
	reached.emit(player)
