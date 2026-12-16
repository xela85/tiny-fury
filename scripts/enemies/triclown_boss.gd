extends "res://scripts/enemies/trex_boss.gd"
## Circus world boss: Triclown, a triceratops tightrope walker whose frill is
## a clown's ruff (red nose, tiny hat, striped parasol). He strolls along a
## high wire across the big top, showing off, and never comes down. Three
## confetti cannons stand on the ring floor: she jumps into one (on her pony)
## and fires (A) when he walks above it. Bonk from below: "pouet!", he
## wobbles and spins round the wire hanging by his tail, then climbs back,
## a little faster. Three bonks and he falls into the safety net, bounces,
## sits there dizzy: the doudou falls. He never hurts her, nothing is thrown;
## a missed shot just falls back into the ring. Drawn in code.

enum Phase { WAIT, WALK, TEETER, WOBBLE, FALL, CALM }

const HITS := 3
## His feet on the wire, above the ring floor (px).
const WIRE_Y := -600.0
## Centre of his body above his feet: where a cannon shot must reach.
const BODY_UP := -80.0
## A shot this close (px, her centre to his body) bonks him: generous.
const HIT_RADIUS := 190.0
## Walking speed along the wire, by hits taken.
const SPEEDS: Array[float] = [150.0, 200.0, 250.0]
## He stays this far inside the wire's ends (px from the arena edges).
const WALK_MARGIN := 300.0
## Wire posts (px from the arena's left edge).
const POST_LEFT := 90.0
const POST_RIGHT := 1830.0
const WOBBLE_TIME := 1.8
## Now and then he stops to show off (teeters on one foot).
const TEETER_EVERY := 3.2
const TEETER_TIME := 0.9
const FALL_TIME := 0.9

const BODY := Color("#ff9a4a")
const BODY_DARK := Color("#d9692a")
const BELLY := Color("#ffe3b8")
const RUFF: Array[Color] = [Color("#ff6f91"), Color("#ffd24a"), Color("#6fd0ff"), Color("#9be06a")]
const NOSE := Color("#ff2d3d")
const HORN := Color("#fff3d6")
const HAT := Color("#7a4fd6")
const INK := Color("#3a2638")
const WIRE := Color("#4a3a52")
const POST := Color("#e8394a")
const NET := Color(1, 1, 1, 0.55)

signal bonked(count: int)

var phase := Phase.WAIT
var bonks := 0
## Walking direction along the wire (+1 = right).
var dir := 1
## His feet's height above the ring floor (WIRE_Y on the wire, 0 in the net).
var feet_y := WIRE_Y
var _phase_time := 0.0
var _teeter_clock := 0.0
var _walk := 0.0
var _spin := 0.0
var _left := 0.0 ## arena left edge (global x)


func _ready() -> void:
	super()
	_sprite.visible = false
	_dust.visible = false
	_find_left.call_deferred()


func _find_left() -> void:
	var arena := get_parent() as Node2D
	_left = arena.global_position.x if arena != null else global_position.x - 960.0


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	phase = Phase.WALK
	_phase_time = 0.0
	dir = -1
	_sfx("honk", 1.0)
	_sfx("cheer", 1.0)


## Pure: walking speed after `hits` bonks.
static func speed_for(hits: int) -> float:
	return SPEEDS[clampi(hits, 0, SPEEDS.size() - 1)]


## Pure: does a shot at `shot` (her centre) bonk a body centred at `body`?
static func bonks_at(shot: Vector2, body: Vector2) -> bool:
	return shot.distance_to(body) <= HIT_RADIUS


## His body centre (global).
func body_centre() -> Vector2:
	return global_position + Vector2(0, feet_y + BODY_UP)


## Horizontal speed now (px/s): what a child watches to time her shot.
func velocity_x() -> float:
	return speed_for(bonks) * dir if phase == Phase.WALK else 0.0


func is_walking() -> bool:
	return phase == Phase.WALK or phase == Phase.TEETER


func is_dizzy() -> bool:
	return phase == Phase.CALM or phase == Phase.FALL


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_phase_time += delta
	match phase:
		Phase.WALK:
			_walk += delta * speed_for(bonks) / 40.0
			position.x += speed_for(bonks) * dir * delta
			var lo := _left + WALK_MARGIN
			var hi := _left + 1920.0 - WALK_MARGIN
			if global_position.x <= lo and dir < 0 or global_position.x >= hi and dir > 0:
				dir = -dir
			_teeter_clock += delta
			if _teeter_clock >= TEETER_EVERY:
				_teeter_clock = 0.0
				phase = Phase.TEETER
				_phase_time = 0.0
		Phase.TEETER:
			if _phase_time >= TEETER_TIME:
				phase = Phase.WALK
				_phase_time = 0.0
		Phase.WOBBLE:
			_spin = minf(1.0, _phase_time / 0.35) * PI if _phase_time < WOBBLE_TIME - 0.5 \
					else PI * maxf(0.0, (WOBBLE_TIME - _phase_time) / 0.5)
			if _phase_time >= WOBBLE_TIME:
				_spin = 0.0
				phase = Phase.WALK
				_phase_time = 0.0
		Phase.FALL:
			var u := minf(1.0, _phase_time / FALL_TIME)
			# Down into the net, a bounce, and he sits there.
			feet_y = lerpf(WIRE_Y, 0.0, u * u) - 90.0 * sin(PI * clampf((u - 0.75) / 0.25, 0.0, 1.0))
			_spin = u * TAU
			if u >= 1.0:
				feet_y = 0.0
				_spin = 0.0
				_calm()
	if is_walking():
		_check_shot()
	brain.x = global_position.x
	queue_redraw()


func _check_shot() -> void:
	if not is_instance_valid(_player):
		return
	var cannon: Node = _player.get(&"hanging_on")
	if cannon == null or not cannon.has_method(&"is_carrying") or not cannon.get(&"flying"):
		return
	if bonks_at(_player.global_position, body_centre()):
		_bonk()


func _bonk() -> void:
	bonks += 1
	brain.hits = bonks
	_sfx("honk", 1.0 + 0.15 * bonks)
	_sfx("boss_hit", 1.1)
	Fx.confetti(body_centre(), 50)
	Fx.sparkle(body_centre(), Color("#fff27a"), 30)
	Fx.shake(6.0, 0.2)
	Fx.hitstop(0.06)
	if _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", body_centre())
	hit_taken.emit(bonks)
	bonked.emit(bonks)
	_phase_time = 0.0
	if bonks >= HITS:
		phase = Phase.FALL
		_sfx("whoosh", 0.8)
	else:
		phase = Phase.WOBBLE


func _calm() -> void:
	phase = Phase.CALM
	_phase_time = 0.0
	brain.state = Brain.State.CALM
	_sfx("boing", 0.8)
	_sfx("cheer", 1.0)
	Fx.confetti(global_position + Vector2(0, -160), 70)
	Fx.shake(5.0, 0.3)
	remove_from_group(GROUP)
	calmed.emit()


# --- Contact: he never hurts and is never stomped --------------------------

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
	_squash(Vector2(0.9, 1.1))
	Fx.sparkle(global_position + Vector2(0, -160), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


# --- Drawing (local space) ---------------------------------------------------

func _draw() -> void:
	_draw_rig()
	var sway := 0.0
	if phase == Phase.TEETER:
		sway = 0.22 * sin(_phase_time * 9.0)
	elif phase == Phase.WALK:
		sway = 0.05 * sin(_walk * 1.3)
	var bob := 0.0 if phase != Phase.WALK else 4.0 * absf(sin(_walk * 2.0))
	var sit := phase == Phase.CALM
	# He turns round the wire: the drawing rotates about his feet.
	draw_set_transform(Vector2(0, feet_y - bob), sway + _spin, Vector2(float(dir), 1.0))
	_draw_body(sit)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if sit:
		for i in DIZZY_STARS:
			var a := _wobble_time * 3.0 + i * TAU / DIZZY_STARS
			_draw_star(Vector2(60.0 * dir, -200) + Vector2(cos(a) * 60.0, sin(a) * 18.0), 12.0)
	_draw_bonks()


func _draw_rig() -> void:
	var l := _left - global_position.x
	var a := Vector2(l + POST_LEFT, WIRE_Y)
	var b := Vector2(l + POST_RIGHT, WIRE_Y)
	for p: Vector2 in [a, b]:
		draw_rect(Rect2(p.x - 12, p.y - 30, 24, -p.y + 30), POST)
		for k in 6:
			draw_line(Vector2(p.x - 12, p.y + k * 100), Vector2(p.x + 12, p.y + k * 100 + 40), Color("#ffd24a"), 6.0)
		draw_circle(Vector2(p.x, p.y - 36), 16.0, Color("#ffd24a"))
	# The wire sags a little under his feet.
	var pts := PackedVector2Array()
	for i in 41:
		var x := lerpf(a.x, b.x, i / 40.0)
		var sag := 0.0
		if phase != Phase.FALL and phase != Phase.CALM:
			sag = 18.0 * exp(-pow(x / 220.0, 2.0))
		pts.append(Vector2(x, WIRE_Y + sag))
	draw_polyline(pts, WIRE, 5.0, true)
	# The safety net over the ring floor.
	var net_y := -70.0
	var n0 := l + POST_LEFT + 60.0
	var n1 := l + POST_RIGHT - 60.0
	draw_line(Vector2(n0, net_y), Vector2(n1, net_y), NET, 4.0, true)
	var x := n0
	while x < n1:
		draw_line(Vector2(x, net_y), Vector2(x + 30, net_y + 30), NET, 2.0, true)
		draw_line(Vector2(x + 30, net_y), Vector2(x, net_y + 30), NET, 2.0, true)
		x += 30.0
	draw_line(Vector2(n0, net_y + 30), Vector2(n1, net_y + 30), NET, 3.0, true)


func _oval(c: Vector2, r: Vector2, col: Color, outline := true) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var t := i * TAU / 28.0
		pts.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
	draw_colored_polygon(pts, col)
	if outline:
		pts.append(pts[0])
		draw_polyline(pts, INK, 4.0, true)


func _draw_body(sit: bool) -> void:
	var step := sin(_walk * 2.0) if phase == Phase.WALK else 0.0
	# Tail, curling up behind.
	var tail := PackedVector2Array([Vector2(-80, -70), Vector2(-150, -60 - 20 * step), Vector2(-175, -100), Vector2(-150, -88), Vector2(-80, -100)])
	draw_colored_polygon(tail, BODY_DARK)
	# Legs (on the wire, or sitting in the net).
	for i in 4:
		var lx: float = [-50.0, -20.0, 30.0, 60.0][i]
		var lift := 0.0 if sit else (10.0 * step * (1 if i % 2 == 0 else -1))
		var foot := Vector2(lx + (20.0 if sit else 0.0), (-10.0 if sit else 0.0) - maxf(0.0, lift))
		draw_line(Vector2(lx, -55), foot, BODY_DARK if i < 2 else BODY, 22.0, true)
		draw_circle(foot, 12.0, BELLY)
	_oval(Vector2(0, -85), Vector2(92, 58), BODY)
	_oval(Vector2(10, -62), Vector2(62, 22), BELLY, false)
	for s: Vector2 in [Vector2(-40, -110), Vector2(0, -125), Vector2(40, -112)]:
		draw_circle(s, 10.0, BODY_DARK)
	# The parasol, held in a little front hand.
	if not sit:
		draw_line(Vector2(70, -90), Vector2(40, -250), INK, 4.0, true)
		var canopy := PackedVector2Array()
		for i in 13:
			var t := PI + i * PI / 12.0
			canopy.append(Vector2(40, -250) + Vector2(cos(t) * 80.0, sin(t) * 46.0))
		for i in 12:
			draw_colored_polygon(PackedVector2Array([Vector2(40, -250), canopy[i], canopy[i + 1]]), RUFF[i % 2])
		draw_polyline(canopy, INK, 3.0, true)
	# Frill = a clown's ruff: coloured scallops round the head.
	var head := Vector2(105, -120)
	for i in 9:
		var t := -PI * 0.95 + i * PI * 1.1 / 8.0
		draw_circle(head + Vector2(-30, -10) + Vector2(cos(t), sin(t)) * 62.0, 26.0, RUFF[i % RUFF.size()])
	_oval(head + Vector2(-30, -10), Vector2(58, 58), Color("#fff3d6"), false)
	# Head, horns, red nose, eye, smile.
	_oval(head, Vector2(54, 42), BODY)
	draw_colored_polygon(PackedVector2Array([head + Vector2(-10, -36), head + Vector2(12, -96), head + Vector2(10, -34)]), HORN)
	draw_colored_polygon(PackedVector2Array([head + Vector2(10, -38), head + Vector2(36, -90), head + Vector2(26, -32)]), HORN)
	draw_circle(head + Vector2(56, -4), 16.0, NOSE)
	draw_circle(head + Vector2(51, -9), 5.0, Color(1, 1, 1, 0.6))
	var eye := head + Vector2(14, -14)
	if sit:
		draw_arc(eye, 9.0, 0.0, TAU * 0.8, 10, INK, 3.0, true)
	else:
		draw_circle(eye, 11.0, Color.WHITE)
		draw_circle(eye + Vector2(3, 1), 6.0, INK)
	draw_arc(head + Vector2(22, 10), 20.0, 0.3, PI - 0.6, 10, INK, 4.0, true)
	# Tiny top hat with a star.
	var hat := head + Vector2(-34, -66)
	draw_rect(Rect2(hat + Vector2(-30, 0), Vector2(60, 10)), HAT)
	draw_rect(Rect2(hat + Vector2(-20, -40), Vector2(40, 42)), HAT)
	_draw_star(hat + Vector2(0, -20), 9.0)


func _draw_bonks() -> void:
	# Three red noses above the ring: one lights up per bonk.
	var centre := _left - global_position.x + 960.0
	for i in HITS:
		var c := Vector2(centre + (i - 1) * 80.0, -820.0)
		draw_circle(c, 26.0, NOSE if i < bonks else Color(1, 1, 1, 0.3))
		draw_arc(c, 26.0, 0.0, TAU, 20, INK, 3.0, true)
