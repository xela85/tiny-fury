extends "res://scripts/enemies/boss_base.gd"
## Flat world boss: the ASPIROSAURE, a robot-vacuum dino (flat white disc,
## laser turret, spinning side brush and mops) with a long hose for a neck. No stomp: she blocks his nose.
## SUCK: he inhales, the wind pulls everything (her too, slower than she runs)
## towards his nozzle, and a huge smelly SOCK drops on the floor. She pushes
## it (just by being behind it) or screams it into the nozzle.
## PLUGGED: he swells, turns purple, shakes... and SNEEZES: that is one hit.
## BLOW (after the first hit): he huffs balls of dust along the floor; jump
## over them or scream them away. Three socks and his bag bursts: he is calm.
## He is a friendly robot from the first second: always smiling, and he says
## "serre canne !" again and again (his own voice, tools/sfx/robot_voice.py).
## Kind rules: sucked in, she whirls through the hose and pops out behind her
## sock, never hurt; if she waits, the wind brings the sock by itself.

const FlyPose := preload("res://scripts/fx/fly_pose.gd")
const Cannon := preload("res://scripts/level/cirque/cannon.gd")
const DustBall := preload("res://scripts/enemies/aspiro/dust_ball.gd")
const Bubble := preload("res://scripts/level/menage/bubble.gd")
const PICTURES := {
	"idle": preload("res://assets/ai/menage/boss_idle.png"), "talk": preload("res://assets/ai/menage/boss_talk.png"),
	"plugged": preload("res://assets/ai/menage/boss_plugged.png"), "happy": preload("res://assets/ai/menage/boss_happy.png"),
}
const NOZZLE := preload("res://assets/ai/menage/boss_nozzle.png")
const BRUSH := preload("res://assets/ai/menage/boss_brush.png")
const MOP := preload("res://assets/ai/menage/boss_mop.png")
const SOCK := preload("res://assets/ai/menage/sock.png")

enum Phase { WAIT, INTRO, SUCK, PLUGGED, SNEEZE, BLOW, CALM }

const HITS := 3
## Size of one picture pixel; and of a pixel of the drawing (pictures are 3/4 of it).
const K := 0.9
const DRAWING := 0.675
## Relative to his feet: the ring where the hose starts, the nozzle on the
## floor, the top of the nozzle where the hose ends, the mouth that sucks.
const NECK := Vector2(-190, -188)
const NOZZLE_AT := Vector2(-420, 0)
const HOSE_END := Vector2(-376, -138)
const MOUTH_X := -515.0
## Pull of the wind on her (px/s): well under her run (420).
const PULL := 130.0
## The sock drops this far left of the mouth, round after round (px).
const SOCK_AT: Array[float] = [300.0, 470.0, 640.0]
const SOCK_FALL := 900.0
## The wind alone drags the sock: slowly at first, fast near the mouth.
const SOCK_DRIFT := 34.0
const SOCK_NEAR := 150.0
const SOCK_RUSH := 520.0
const SCREAM_PUSH := 620.0
const PUSH_GAP := 62.0
const INTRO_TIME := 1.6
## "Serre canne !": how long his mouth moves, and the silence before the next one.
const TALK_TIME := 0.85
const TALK_EVERY := 3.4
## He rolls back and forth (px, radians per second), leans a little as he
## goes and hops when he speaks. Only the drawing moves: the nozzle, the wind
## and the wall stay where they are, the fight is the same.
const ROLL := 58.0
const ROLL_PACE := 1.15
const LEAN := 0.035
const HOP := 20.0
const NOZZLE_SWEEP := 12.0
const PLUGGED_TIME := 1.8
const SNEEZE_TIME := 1.5
const BALL_EVERY := 1.5
const BALLS := 2
const RIDE_IN := 0.75
## What spins under him: [picture, place in the drawing (760 x 620), size, turns per second].
const SPINNERS: Array = [[MOP, Vector2(606, 556), 1.0, -0.6], [MOP, Vector2(478, 584), 1.0, 0.6], [BRUSH, Vector2(196, 566), 1.15, 0.9]]
## They lie flat on the floor, seen from a little above.
const FLAT := 0.34
const HOSE := Color("#8a7fa0")
const HOSE_RIB := Color("#5c5268")
const INK := Color("#2f2030")

signal sock_swallowed
signal sneezed(hits: int)

var phase := Phase.WAIT
## The sock's foot, in world space (INF = none).
var sock := Vector2.INF
var guest: CharacterBody2D = null

var _t := 0.0
var _sock_vx := 0.0
var _sock_spin := 0.0
var _balls_left := 0
var _guest_t := 0.0
var _guest_start := Vector2.ZERO
var _guest_arc := Vector3.ZERO
var _pic: Sprite2D
var _nozzle: Sprite2D
var _spinners: Array[Sprite2D] = []
var _hose: Line2D
var _hose_fill: Line2D
var _ribs: Node2D
var _front: Node2D
var _wind: CPUParticles2D
var _sock_node: Sprite2D
var _wall: StaticBody2D
var _bulge := -1.0
var _roar_t := 0.0
var _talk_t := 0.0 ## > 0 = he is speaking
var _quiet_t := 0.0
var _roll_t := 0.0
var _roll := 0.0 ## 0..1, how much he moves (still while his nose is blocked)
var said := 0 ## how many times he said it


func _ready() -> void:
	super()
	_sprite.visible = false
	_dust.visible = false
	# She is safe while she rides through him (Player.take_hit).
	add_to_group(&"cannons")
	_hose = _hose_line(56.0, INK)
	_hose_fill = _hose_line(42.0, HOSE)
	_ribs = Node2D.new()
	_ribs.draw.connect(_draw_ribs)
	_visual.add_child(_ribs)
	_pic = Sprite2D.new()
	_pic.texture = PICTURES["idle"]
	_pic.scale = Vector2(K, K)
	_pic.offset = Vector2(0, -_pic.texture.get_height() / 2.0)
	_pic.position = Vector2(0, 12)
	_visual.add_child(_pic)
	for sp: Array in SPINNERS:
		var flat := Node2D.new()
		flat.show_behind_parent = true
		flat.position = (sp[1] - Vector2(380, 620)) * DRAWING / K
		flat.scale = Vector2(sp[2], sp[2] * FLAT)
		var s := Sprite2D.new()
		s.texture = sp[0]
		flat.add_child(s)
		_pic.add_child(flat)
		_spinners.append(s)
	_nozzle = Sprite2D.new()
	_nozzle.texture = NOZZLE
	_nozzle.scale = Vector2(0.86, 0.86)
	_nozzle.offset = Vector2(0, -_nozzle.texture.get_height() / 2.0)
	_nozzle.position = NOZZLE_AT + Vector2(0, 14)
	_visual.add_child(_nozzle)
	_sock_node = Sprite2D.new()
	_sock_node.texture = SOCK
	_sock_node.scale = Vector2(0.56, 0.56)
	_sock_node.visible = false
	add_child(_sock_node)
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	_wind = CPUParticles2D.new()
	_wind.texture = Bubble.texture()
	_wind.amount = 40
	_wind.lifetime = 1.1
	_wind.emitting = false
	_wind.position = Vector2(MOUTH_X - 620.0, -90)
	_wind.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_wind.emission_rect_extents = Vector2(420, 90)
	_wind.direction = Vector2.RIGHT
	_wind.spread = 4.0
	_wind.gravity = Vector2.ZERO
	_wind.initial_velocity_min = 420.0
	_wind.initial_velocity_max = 620.0
	_wind.scale_amount_min = 0.12
	_wind.scale_amount_max = 0.34
	_wind.color = Color(1.0, 0.97, 0.88, 0.75)
	add_child(_wind)
	_update_look()


func _hose_line(width: float, color: Color) -> Line2D:
	var l := Line2D.new()
	l.width = width
	l.default_color = color
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	_visual.add_child(l)
	return l


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	# He is big: she stays in front of him until he is calm.
	_wall = StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60, 1400)
	var c := CollisionShape2D.new()
	c.shape = shape
	c.position = Vector2(NOZZLE_AT.x + 60.0, -700)
	_wall.add_child(c)
	add_child(_wall)
	_enter(Phase.INTRO)
	say()
	_squash(Vector2(1.08, 1.1))


func _enter(next: Phase) -> void:
	phase = next
	_t = 0.0
	match next:
		Phase.SUCK:
			sock = Vector2(global_position.x + MOUTH_X - SOCK_AT[mini(brain.hits, SOCK_AT.size() - 1)], global_position.y - 1000.0)
			_sock_vx = 0.0
			_roar_t = 0.0
		Phase.PLUGGED:
			_sfx("plugged", 1.0)
			Fx.shake(4.0, 0.3)
		Phase.BLOW:
			_balls_left = BALLS + (1 if brain.hits >= 2 else 0)
	_wind.emitting = next == Phase.SUCK


## "Serre canne !"
func say() -> void:
	said += 1
	_talk_t = TALK_TIME
	_quiet_t = TALK_EVERY
	_sfx("serre_canne", randf_range(0.96, 1.08))


## Says it again and again, except while the sock blocks his nose.
func _chat(delta: float) -> void:
	_talk_t = maxf(0.0, _talk_t - delta)
	_quiet_t -= delta
	if _quiet_t <= 0.0 and phase not in [Phase.WAIT, Phase.PLUGGED, Phase.SNEEZE]:
		say()


func mouth() -> Vector2:
	return global_position + Vector2(MOUTH_X, -50)


## Pure: speed of the sock dragged by the wind alone, `gap` px before the mouth.
static func drag_speed(gap: float) -> float:
	return SOCK_RUSH if gap < SOCK_NEAR else SOCK_DRIFT


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_t += delta
	brain.x = global_position.x
	if guest != null:
		_ride(delta)
	_chat(delta)
	match phase:
		Phase.INTRO:
			if _t >= INTRO_TIME:
				_enter(Phase.SUCK)
		Phase.SUCK:
			_suck(delta)
		Phase.PLUGGED:
			if fmod(_t, 0.3) < delta:
				Fx.shake(2.0 + 3.0 * _t, 0.2)
			if _t >= PLUGGED_TIME:
				_sneeze()
		Phase.SNEEZE:
			if _t >= SNEEZE_TIME:
				if brain.hits >= HITS:
					_calm()
				else:
					_enter(Phase.BLOW)
		Phase.BLOW:
			if _balls_left > 0 and _t >= 0.7:
				_t = 0.7 - BALL_EVERY
				_balls_left -= 1
				_blow_ball()
			elif _balls_left == 0 and _t >= 0.3:
				_enter(Phase.SUCK)
	if _bulge >= 0.0:
		_bulge += delta / 0.6
		if _bulge > 1.0:
			_bulge = -1.0
	_update_look()


# --- Sucking ------------------------------------------------------------------

func _suck(delta: float) -> void:
	_roar_t -= delta
	if _roar_t <= 0.0:
		_roar_t = 1.9
		_sfx("vacuum", 1.0)
	var p := _player
	var free: bool = is_instance_valid(p) and p.get(&"hanging_on") == null \
			and not (p.has_method(&"is_respawning") and p.call(&"is_respawning"))
	if free:
		p.move_and_collide(Vector2(PULL * delta, 0))
	_move_sock(delta, p if free else null)
	if phase != Phase.SUCK or not free:
		return
	var rel := p.global_position - mouth()
	if rel.x > -46.0 and rel.y > -120.0:
		_swallow_her(p)


func _move_sock(delta: float, p: CharacterBody2D) -> void:
	if not sock.is_finite():
		return
	var floor_y := global_position.y
	if sock.y < floor_y:
		sock.y = minf(floor_y, sock.y + SOCK_FALL * delta)
		if sock.y >= floor_y:
			_sfx("land", 0.8)
			Fx.sparkle(sock + Vector2(0, -30), Color("#b8d468"), 16)
		return
	var gap := mouth().x - sock.x
	_sock_vx = move_toward(_sock_vx, drag_speed(gap), 900.0 * delta)
	if p != null:
		var scream: Variant = p.get(&"scream")
		if scream != null and scream.is_active() and preload("res://scripts/player/scream.gd").in_wave(
				p.global_position, p.get(&"facing"), sock + Vector2(0, -60), scream.reach()) and p.global_position.x < sock.x:
			_sock_vx = SCREAM_PUSH
	var before := sock.x
	sock.x += _sock_vx * delta
	# Behind it, she pushes it along (the wind helps her), even without trying.
	if p != null and p.global_position.x < before + 10.0 and p.global_position.y > floor_y - 170.0:
		sock.x = maxf(sock.x, p.global_position.x + PUSH_GAP)
	_sock_spin += (sock.x - before) * 0.02
	if sock.x >= mouth().x - 6.0:
		sock = Vector2.INF
		_bulge = 0.0
		sock_swallowed.emit()
		_enter(Phase.PLUGGED)


# --- She rides through him: funny, never a punishment --------------------------

func _swallow_her(p: CharacterBody2D) -> void:
	guest = p
	_guest_t = 0.0
	p.set(&"hanging_on", self)
	p.velocity = Vector2.ZERO
	(p.get_node(^"Visual") as CanvasItem).visible = false
	_bulge = 0.0
	_sfx("suck", 1.0)
	_squash(Vector2(1.06, 0.96))


func _ride(delta: float) -> void:
	if not is_instance_valid(guest) or guest.get(&"hanging_on") != self:
		_release()
		return
	var before := _guest_t
	_guest_t += delta
	var v := guest.get_node(^"Visual") as Node2D
	if _guest_t < RIDE_IN:
		guest.global_position = mouth() + Vector2(0, -20)
		return
	if before < RIDE_IN:
		# Out through the exhaust on his back, in a big soft arc to the left.
		_guest_start = global_position + Vector2(-40, -330)
		var land := Vector2(global_position.x + MOUTH_X - 780.0, global_position.y - 62.0)
		_guest_arc = Cannon.flight(_guest_start, land, 120.0)
		v.visible = true
		_sfx("plop", 1.0)
		Fx.sparkle(_guest_start, Color("#d8cfe8"), 30)
		_squash(Vector2(0.92, 1.1))
	var t := minf(_guest_t - RIDE_IN, _guest_arc.z)
	guest.global_position = Cannon.arc_point(_guest_start, _guest_arc, t)
	var speed := Vector2(_guest_arc.x, _guest_arc.y + Cannon.FLIGHT_GRAVITY * t)
	FlyPose.along(guest, speed, smoothstep(0.7, 1.0, t / _guest_arc.z))
	if t >= _guest_arc.z:
		_release()


func _release() -> void:
	var p := guest
	guest = null
	if not is_instance_valid(p):
		return
	var v := p.get_node(^"Visual") as Node2D
	v.visible = true
	FlyPose.stand(p)
	if p.get(&"hanging_on") == self:
		p.set(&"hanging_on", null)
		p.velocity = Vector2.ZERO
		p.reset_physics_interpolation()


# --- Sneeze, dust, calm ---------------------------------------------------------

func _sneeze() -> void:
	brain.hits += 1
	_enter(Phase.SNEEZE)
	_sfx("sneeze", 1.0)
	_sfx("boss_hit", 1.0)
	Fx.shake(14.0, 0.5)
	Fx.hitstop(HIT_HITSTOP)
	for i in 4:
		Fx.sparkle(mouth() + Vector2(-60.0 * i, -20.0 - 30.0 * i), Color("#cfc4dc"), 22)
	Fx.confetti(global_position + Vector2(-100, -330), 50)
	_squash(Vector2(0.86, 1.16))
	_sock_flies()
	if is_instance_valid(_player):
		if _player.get(&"hanging_on") == null and _player.is_on_floor():
			_player.velocity = Vector2(-380, -420)
		if _player.has_method(&"on_enemy_popped"):
			_player.call(&"on_enemy_popped", global_position)
	hit_taken.emit(brain.hits)
	sneezed.emit(brain.hits)


## The sock shoots out and away over the screen.
func _sock_flies() -> void:
	var s := Sprite2D.new()
	s.texture = SOCK
	s.scale = _sock_node.scale
	get_parent().add_child(s)
	s.global_position = mouth()
	var tween := s.create_tween().set_parallel(true)
	tween.tween_property(s, "global_position", mouth() + Vector2(-1500, -900), 0.9)
	tween.tween_property(s, "rotation", -14.0, 0.9)
	tween.chain().tween_callback(s.queue_free)


func _blow_ball() -> void:
	var ball := DustBall.new()
	get_parent().add_child(ball)
	ball.global_position = mouth() + Vector2(-20, 50 - DustBall.RADIUS)
	ball.floor_y = global_position.y
	ball.end_x = global_position.x + MOUTH_X - 1150.0
	_sfx("sneeze", 1.5)
	_squash(Vector2(1.05, 0.95))


func _calm() -> void:
	_enter(Phase.CALM)
	brain.state = Brain.State.CALM
	if _wall != null:
		_wall.queue_free()
		_wall = null
	remove_from_group(GROUP)
	_sfx("balloon_pop", 0.7)
	_sfx("cheer", 1.0)
	Fx.sparkle(global_position + Vector2(60, -300), Color("#cfc4dc"), 60)
	Fx.confetti(global_position + Vector2(0, -320), 80)
	say()
	calmed.emit()


# --- Contact: he never hurts and is never hit directly ------------------------

func _check_player_contact() -> void:
	pass


func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	pass


func push(_from_position: Vector2, _strength: float) -> void:
	pass


func stun_now(_seconds := Brain.DIZZY_TIME) -> bool:
	return false


func take_hit() -> bool:
	return false


func hug() -> void:
	hugging = true
	_squash(Vector2(0.92, 1.1))
	Fx.sparkle(global_position + Vector2(0, -260), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


# --- Look -----------------------------------------------------------------------

## Where his body is drawn, from its resting place (x, y, lean).
func _body_move() -> Vector3:
	var hop := 0.0
	if _talk_t > 0.0:
		hop = HOP * absf(sin(PI * 2.0 * _talk_t / TALK_TIME))
	elif phase == Phase.CALM:
		hop = HOP * 0.7 * absf(sin(_roll_t * 4.0))
	return Vector3(ROLL * sin(_roll_t * ROLL_PACE), -hop, LEAN * cos(_roll_t * ROLL_PACE)) * _roll


func hose_points() -> PackedVector2Array:
	var move := _body_move()
	var neck := NECK.rotated(move.z) + Vector2(move.x, move.y)
	var sway := 14.0 * sin(_wobble_time * (16.0 if phase == Phase.SUCK else 2.5))
	var c := Curve2D.new()
	c.bake_interval = 16.0
	c.add_point(neck, Vector2.ZERO, Vector2(-110, -30 + sway))
	c.add_point(Vector2(-330 + move.x * 0.4, -300 + sway), Vector2(70, -26), Vector2(-90, 34))
	c.add_point(HOSE_END + Vector2(_sweep(), 0), Vector2(-26, -110), Vector2.ZERO)
	return c.get_baked_points()


func _sweep() -> float:
	return NOZZLE_SWEEP * _roll * sin(_roll_t * 2.6)


func _update_look() -> void:
	var delta := get_physics_process_delta_time()
	var still := phase in [Phase.WAIT, Phase.PLUGGED, Phase.SNEEZE]
	_roll = move_toward(_roll, 0.0 if still else 1.0, delta * 2.5)
	if not still:
		_roll_t += delta
	var move := _body_move()
	var pic := "idle"
	var swell := 1.0 + 0.012 * sin(_wobble_time * 3.0)
	var shake := Vector2.ZERO
	match phase:
		Phase.SUCK:
			shake = Vector2(sin(_wobble_time * 60.0), 0) * 1.6
		Phase.PLUGGED:
			pic = "plugged"
			var k := minf(_t / PLUGGED_TIME, 1.0)
			swell = 1.0 + 0.2 * k
			shake = Vector2(sin(_wobble_time * 75.0), sin(_wobble_time * 61.0)) * (2.0 + 6.0 * k)
		Phase.SNEEZE:
			pic = "plugged" if _t < 0.25 else "idle"
		Phase.CALM:
			pic = "happy"
	if _talk_t > 0.0 and pic != "plugged" and fmod(_talk_t, 0.4) > 0.16:
		pic = "talk"
	_pic.texture = PICTURES[pic]
	_pic.scale = Vector2(K, K) * swell
	_pic.position = Vector2(move.x, move.y + 12.0) + shake
	_pic.rotation = move.z
	_nozzle.position = NOZZLE_AT + Vector2(_sweep(), 14)
	_nozzle.scale = Vector2(0.86, 0.86) * (1.0 + (0.04 * sin(_wobble_time * 40.0) if phase == Phase.SUCK else 0.0))
	# Slow when calm, whirring while he sucks.
	var speed := TAU * (3.0 if phase == Phase.SUCK else 1.0) * delta
	for i in _spinners.size():
		_spinners[i].rotation += SPINNERS[i][3] * speed
	var pts := hose_points()
	_hose.points = pts
	_hose_fill.points = pts
	_ribs.queue_redraw()
	_front.queue_redraw()
	_sock_node.visible = sock.is_finite()
	if sock.is_finite():
		_sock_node.global_position = sock + Vector2(0, -80 + 4.0 * sin(_wobble_time * 9.0))
		_sock_node.rotation = 0.12 * sin(_sock_spin + _wobble_time * 4.0)


func _draw() -> void:
	pass


func _draw_ribs() -> void:
	var pts := _hose_fill.points
	for i in range(2, pts.size() - 1, 2):
		var side := (pts[i + 1] - pts[i - 1]).normalized().orthogonal() * 20.0
		_ribs.draw_line(pts[i] - side, pts[i] + side, HOSE_RIB, 6.0)
	if _bulge >= 0.0 and pts.size() > 2:
		var at := pts[clampi(int((1.0 - _bulge) * (pts.size() - 1)), 0, pts.size() - 1)]
		_ribs.draw_circle(at, 44.0, INK)
		_ribs.draw_circle(at, 38.0, HOSE)
		_ribs.draw_circle(at + Vector2(-10, -12), 10.0, Color(1, 1, 1, 0.35))


## Smell over the sock, and an arrow: "this way".
func _draw_front() -> void:
	if _talk_t > 0.0:
		# His voice: three waves that leave his turret.
		for i in 3:
			var k := fmod(1.0 - _talk_t / TALK_TIME + i / 3.0, 1.0)
			_front.draw_arc(Vector2(64 + _pic.position.x, -290), 50.0 + 90.0 * k, -2.5, -0.64, 18, Color(1.0, 0.94, 0.63, 1.0 - k), 8.0, true)
	if not sock.is_finite() or sock.y < global_position.y:
		return
	var at := sock - global_position
	for i in 3:
		var x := at.x - 34.0 + i * 34.0
		var line := PackedVector2Array()
		for j in 7:
			line.append(Vector2(x + 7.0 * sin(j * 1.2 + _wobble_time * 6.0 + i), at.y - 168.0 - j * 9.0))
		_front.draw_polyline(line, Color("#8fb23a", 0.9), 6.0, true)
	var bob := 12.0 * sin(_wobble_time * 7.0)
	var a := at + Vector2(bob, -290.0)
	var arrow := PackedVector2Array([a + Vector2(-50, -16), a + Vector2(4, -16), a + Vector2(4, -38), a + Vector2(48, 0),
			a + Vector2(4, 38), a + Vector2(4, 16), a + Vector2(-50, 16)])
	_front.draw_colored_polygon(arrow, Color("#ffd93b"))
	arrow.append(arrow[0])
	_front.draw_polyline(arrow, Color("#5a2a14"), 5.0, true)
