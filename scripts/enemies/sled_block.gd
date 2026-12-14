extends Node2D
## An ice block thrown by the Yéti in the sled race (banquise boss). It flies
## from the Yéti, far down the slope (small), towards her (growing), lands and
## slides at her. She breaks it with a scream (X) or by jumping on it: that
## brings the Yéti closer. Bumping into it only pushes her back a little (no
## heart lost). Missed blocks slide off the screen. Origin at its bottom.

signal broken

const SIZE := 84.0
const FLY_TIME := 0.9
const FLY_ARC := 220.0
const SLIDE_SPEED := 250.0
const FAR_SCALE := 0.45
const PUSH := Vector2(-380, -380)
const FILL := Color(0.75, 0.93, 1.0, 0.95)
const EDGE := Color("#3f7fae")
const SHINE := Color(1, 1, 1, 0.8)

var start := Vector2.ZERO
var land := Vector2.ZERO
## The block disappears past this x (px, global).
var gone_x := -INF
var flying := true
var is_broken := false
var _t := 0.0
var _player: CharacterBody2D


func _ready() -> void:
	add_to_group(&"enemies")
	_player = get_tree().get_first_node_in_group(&"player") as CharacterBody2D


## Pure: where the block is `t` s after the throw (arc), and its scale.
static func fly_pos(from: Vector2, to: Vector2, t: float) -> Vector2:
	var k := clampf(t / FLY_TIME, 0.0, 1.0)
	return from.lerp(to, k) + Vector2(0, -4.0 * FLY_ARC * k * (1.0 - k))


static func fly_scale(t: float) -> float:
	return lerpf(FAR_SCALE, 1.0, clampf(t / FLY_TIME, 0.0, 1.0))


## Pure: does her feet position mean she landed on top of it?
static func is_stomp(feet_y: float, vel_y: float, block_bottom_y: float) -> bool:
	return vel_y > 0.0 and feet_y <= block_bottom_y - SIZE * 0.5


func _physics_process(delta: float) -> void:
	if is_broken:
		return
	_t += delta
	if flying:
		global_position = fly_pos(start, land, _t)
		scale = Vector2.ONE * fly_scale(_t)
		rotation = _t * 6.0
		if _t >= FLY_TIME:
			flying = false
			rotation = 0.0
			scale = Vector2.ONE
			Fx.shake(3.0, 0.12)
			Fx.sparkle(global_position, Color("#e8f8ff"), 8)
		return
	global_position.x -= SLIDE_SPEED * delta
	if global_position.x < gone_x:
		_poof()
		return
	_check_player()
	queue_redraw()


func _check_player() -> void:
	if not is_instance_valid(_player):
		return
	if _player.has_method(&"is_respawning") and _player.call(&"is_respawning"):
		return
	var feet := _player.global_position + Vector2(0, 60)
	if absf(feet.x - global_position.x) > SIZE * 0.5 + 24.0:
		return
	if feet.y < global_position.y - SIZE - 6.0 or feet.y > global_position.y + 10.0:
		return
	if is_stomp(feet.y, _player.velocity.y, global_position.y):
		if _player.has_method(&"stomp_bounce"):
			_player.call(&"stomp_bounce", true)
		shatter()
	else:
		# A friendly bump: pushed back, no heart lost.
		_player.velocity = PUSH
		_sfx("land", 1.6)
		_poof()


# --- Enemy contract (sonic scream) -------------------------------------------
func is_alive() -> bool:
	return not is_broken and not flying


func push(_from: Vector2, _strength: float) -> void:
	pass


func pop(_from: Vector2 = Vector2.ZERO) -> void:
	shatter()


func shatter() -> void:
	if is_broken or flying:
		return
	is_broken = true
	remove_from_group(&"enemies")
	_burst(16)
	Fx.sparkle(global_position + Vector2(0, -SIZE / 2.0), Color("#bff4ff"), 14)
	Fx.shake(4.0, 0.1)
	_sfx("ice_break", 1.0)
	broken.emit()
	queue_free()


## Gone without counting (slid away or bumped into her).
func _poof() -> void:
	is_broken = true
	remove_from_group(&"enemies")
	_burst(6)
	queue_free()


func _burst(amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.8
	p.explosiveness = 0.95
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 480.0
	p.gravity = Vector2(0, 1400)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 13.0
	p.color = FILL
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(0, -SIZE / 2.0)
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)


func _draw() -> void:
	var r := Rect2(Vector2(-SIZE / 2.0, -SIZE), Vector2(SIZE, SIZE))
	draw_rect(r, FILL)
	draw_rect(r, EDGE, false, 5.0)
	# Cracks (it breaks easily!) and a shine.
	var c := r.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(-26, -20), c + Vector2(-4, -2), c + Vector2(-12, 18)]), EDGE, 3.0)
	draw_polyline(PackedVector2Array([c + Vector2(-4, -2), c + Vector2(22, 6)]), EDGE, 3.0)
	draw_line(r.position + Vector2(12, 14), r.position + Vector2(34, 10), SHINE, 5.0)
	# Snow puffs at the bottom while it slides.
	if not flying:
		var k := fmod(_t * 8.0, 1.0)
		draw_circle(Vector2(SIZE * 0.55 + 10.0 * k, -6), 9.0 * (1.0 - k), Color(1, 1, 1, 0.8))


func _sfx(sound: String, pitch: float) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null or not sfx.has_method(&"play"):
		return
	var p: AudioStreamPlayer = sfx.call(&"play", sound, 0.0)
	if p != null:
		p.pitch_scale = pitch
