extends "res://scripts/enemies/trex_boss.gd"
## Pony world boss: Diplo, a sporty long-necked dino (red sweatband) who
## loves skipping rope. One end of a long rope is tied to a post on the
## left of the arena, he holds the other end in his mouth and turns it with
## his head: the rope sweeps over the sky, then along the grass under the
## pony. She jumps over it! Each jump over the rope fills a golden horseshoe
## above the arena (six of them). Caught by the rope: it tangles round the
## pony's legs, Diplo laughs, untangles it and starts again; the horseshoes
## already won stay won (never a punishment, never a heart lost).
## Six jumps and the spinning makes HIM dizzy: he sits down, stars turn
## round his head, and the doudou falls. The rope turns a little faster
## after the 2nd and the 4th jump. A shadow on the grass and a "fwoo" warn
## her each time it comes down. No contact damage, no stomp. Drawn in code.

enum Phase { WAIT, SWING, TRIP, CALM }

## Jumps to win (horseshoes).
const JUMPS := 6
## Seconds per turn of the rope, by pair of jumps won.
const PERIODS: Array[float] = [3.0, 2.6, 2.25]
## The rope rises from the grass to the top before the first turn.
const LEAD_IN := 1.6
## Caught: the rope lies tangled this long, then goes up again.
const TRIP_TIME := 1.8
## Rope ends: the post (arena px from the left edge) and his mouth.
const POST_X := 70.0
const POST_TOP := 210.0
const ROPE_HAND := Vector2(-212, -326)
## The rope's highest point above the line between its ends (px).
const TOP_SAG := 300.0
## Where the rope is lower than this above the grass at her place, she must
## jump it; higher (near its ends), it goes over her.
const LOW_ROPE := 60.0
## Hooves this high above the grass when it passes under: she jumped it.
const CLEAR_HEIGHT := 24.0
const BODY := Color("#8fb8ff")
const BODY_DARK := Color("#5f86d6")
const BELLY := Color("#fff3d6")
const SPOTS := Color("#ffd24a")
const BAND := Color("#e8304a")
const ROPE := Color("#ff7ab8")
const ROPE_DARK := Color("#c2448a")
const HANDLE := Color("#ffd24a")
const INK := Color("#3a2638")
const SHOE := Color("#ffd24a")
const SHOE_EMPTY := Color(1, 1, 1, 0.35)

signal jumped_over(count: int)
signal tripped

var phase := Phase.WAIT
## Angle of the rope: 0 = on the grass (under her), PI = up in the sky.
var theta := 0.0
var jumps := 0
var _phase_time := 0.0
var _whooshed := false
var _laugh := 0.0
var _shoe_pop: Array[float] = []
var _left := 0.0 ## arena left edge (global x)
var _wall: StaticBody2D


func _ready() -> void:
	super()
	_sprite.visible = false
	_dust.visible = false
	for i in JUMPS:
		_shoe_pop.append(0.0)
	# A wall at his chest: she stays in front of him, on the rope's side.
	_wall = StaticBody2D.new()
	_wall.name = "ChestWall"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(40, 1400)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(-60, -700)
	_wall.add_child(col)
	add_child(_wall)
	_find_left.call_deferred()


func _find_left() -> void:
	var arena := get_parent() as Node2D
	_left = arena.global_position.x if arena != null else global_position.x - 1650.0


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	phase = Phase.SWING
	theta = -LEAD_IN / PERIODS[0] * TAU # comes up from the grass, round once
	_phase_time = 0.0
	_sfx("honk", 0.7)


## Pure: seconds per turn after `won` jumps.
static func period_for(won: int) -> float:
	return PERIODS[clampi(won / 2, 0, PERIODS.size() - 1)]


## Pure: height of the rope's ends line at `u` (0 = post, 1 = mouth).
## Shape of the rope at angle `t`: on the grass at 0 (flat, except near its
## ends), arched high at PI. Returns y relative to the grass (negative = up).
static func rope_y(u: float, t: float, a_y: float, b_y: float) -> float:
	var base := lerpf(a_y, b_y, u)
	var low := minf(0.0, base + 1000.0 * sin(PI * u))
	var high := base - TOP_SAG * sin(PI * u)
	return lerpf(high, low, (1.0 + cos(t)) / 2.0)


## Pure: the rope passes under her between angles `prev` and `now`.
static func passes_under(prev: float, now: float) -> bool:
	return floorf(prev / TAU) != floorf(now / TAU)


## Pure: what happens when the rope passes at her place: "jump" (over it),
## "trip" (caught) or "" (it went over her, near its ends).
static func judge(rope_height_here: float, feet_height: float) -> String:
	if -rope_height_here > LOW_ROPE:
		return ""
	return "jump" if feet_height >= CLEAR_HEIGHT else "trip"


func post_top() -> Vector2:
	return Vector2(_left + POST_X, global_position.y - POST_TOP)


func mouth() -> Vector2:
	var circle := Vector2(cos(theta), sin(theta)) * 14.0 if phase == Phase.SWING else Vector2.ZERO
	return global_position + ROPE_HAND + circle


## Rope height (px above the grass, negative up) at global x `x`.
func rope_at(x: float) -> float:
	var a := post_top()
	var b := mouth()
	var u := clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)
	var ground := global_position.y
	return rope_y(u, theta, a.y - ground, b.y - ground)


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_phase_time += delta
	_laugh = maxf(0.0, _laugh - delta)
	for i in _shoe_pop.size():
		_shoe_pop[i] = maxf(0.0, _shoe_pop[i] - delta * 2.0)
	match phase:
		Phase.SWING:
			var prev := theta
			theta += delta * TAU / period_for(jumps)
			# "Fwoo": a warning a moment before it reaches the grass.
			var to_ground := TAU - fposmod(theta, TAU)
			if to_ground < 0.9 and not _whooshed:
				_whooshed = true
				_sfx("whoosh", 1.0)
			if passes_under(prev, theta):
				_whooshed = false
				_rope_passes()
		Phase.TRIP:
			if _phase_time >= TRIP_TIME:
				phase = Phase.SWING
				theta = -PI * 0.25
				_phase_time = 0.0
	brain.x = global_position.x
	z_index = 1 if sin(theta) < 0.0 and phase == Phase.SWING else 0
	queue_redraw()


func _rope_passes() -> void:
	if not is_instance_valid(_player):
		return
	var feet := _player.global_position + Vector2(0, 60)
	var here := rope_at(feet.x)
	var verdict := judge(here, global_position.y - feet.y)
	if verdict == "jump":
		_jumped()
	elif verdict == "trip":
		_trip()


func _jumped() -> void:
	jumps += 1
	brain.hits = jumps
	_shoe_pop[jumps - 1] = 1.0
	var at := _player.global_position
	Fx.sparkle(at, Color("#fff27a"), 24)
	Fx.sparkle(shoe_position(jumps - 1), SHOE, 30)
	_sfx("bar_clear", 1.0)
	_squash(Vector2(0.95, 1.06))
	if _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", global_position)
	hit_taken.emit(jumps)
	jumped_over.emit(jumps)
	if jumps >= JUMPS:
		_calm()


func _trip() -> void:
	phase = Phase.TRIP
	_phase_time = 0.0
	theta = 0.0
	_laugh = TRIP_TIME
	_sfx("boing", 0.9)
	_sfx("honk", 1.35)
	if _player is CharacterBody2D:
		# A gentle stumble back, never a hurt.
		(_player as CharacterBody2D).velocity = Vector2(-220.0, -260.0)
	Fx.sparkle(_player.global_position + Vector2(0, 50), ROPE, 16)
	tripped.emit()


func _calm() -> void:
	phase = Phase.CALM
	_phase_time = 0.0
	theta = 0.0
	brain.state = Brain.State.CALM
	_sfx("honk", 0.6)
	Fx.confetti(global_position + Vector2(-200, -400), 60)
	Fx.shake(5.0, 0.3)
	remove_from_group(GROUP)
	_wall.queue_free()
	calmed.emit()


func is_swinging() -> bool:
	return phase == Phase.SWING


func is_tripped() -> bool:
	return phase == Phase.TRIP


func shoe_position(i: int) -> Vector2:
	var centre := _left + 960.0
	return Vector2(centre + (i - (JUMPS - 1) / 2.0) * 84.0, global_position.y - 640.0)


# --- Contact: he never hurts and is never hit directly ---------------------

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
	Fx.sparkle(global_position + Vector2(-160, -360), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


# --- Drawing (local space; he faces left) -----------------------------------

func _draw() -> void:
	var sit := 0.0
	if phase == Phase.CALM and not hugging:
		sit = minf(1.0, _phase_time * 3.0) * 40.0
	var bob := 4.0 * sin(_wobble_time * 2.0)
	if _laugh > 0.0:
		bob += 6.0 * absf(sin(_wobble_time * 18.0))
	_draw_post()
	_draw_rope_shadow()
	_draw_tail(sit)
	_draw_legs(sit)
	_oval(Vector2(90, -150 + sit), Vector2(155, 88), BODY)
	_oval(Vector2(70, -110 + sit), Vector2(110, 40), BELLY, false)
	for s: Vector2 in [Vector2(60, -200), Vector2(120, -215), Vector2(180, -185), Vector2(100, -170)]:
		draw_circle(s + Vector2(0, sit), 12.0, SPOTS)
	var head := _draw_neck(sit, bob)
	_draw_head(head)
	_draw_rope()
	_draw_shoes()


func _oval(c: Vector2, r: Vector2, col: Color, outline := true, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
	draw_colored_polygon(pts, col)
	if outline:
		pts.append(pts[0])
		draw_polyline(pts, INK, 3.0, true)


func _draw_post() -> void:
	var top := to_local(post_top())
	var foot := Vector2(top.x, 0)
	draw_rect(Rect2(foot.x - 14, top.y - 10, 28, foot.y - top.y + 10), Color("#a0603a"))
	draw_rect(Rect2(foot.x - 14, top.y - 10, 28, foot.y - top.y + 10), INK, false, 2.5)
	draw_circle(top, 12.0, HANDLE)
	draw_circle(top, 12.0, INK, false, 2.0)


func _rope_points() -> PackedVector2Array:
	var a := to_local(post_top())
	var b := to_local(mouth())
	var pts := PackedVector2Array()
	var n := 40
	for i in n + 1:
		var u := float(i) / n
		var x := lerpf(a.x, b.x, u)
		var y: float
		if phase == Phase.TRIP or phase == Phase.CALM:
			# Lying on the grass, a loop round the pony when caught.
			y = minf(0.0, lerpf(a.y, b.y, u) + 1000.0 * sin(PI * u)) - 4.0
		else:
			y = rope_y(u, theta, a.y, b.y)
		pts.append(Vector2(x, minf(y, -4.0)))
	return pts


func _draw_rope() -> void:
	var pts := _rope_points()
	draw_polyline(pts, ROPE_DARK, 9.0, true)
	draw_polyline(pts, ROPE, 5.0, true)
	if phase == Phase.TRIP and is_instance_valid(_player):
		var at := to_local(_player.global_position + Vector2(0, 30))
		draw_arc(at, 34.0, 0.0, TAU, 24, ROPE_DARK, 7.0, true)
		draw_arc(at, 34.0, 0.0, TAU, 24, ROPE, 4.0, true)


## A shadow on the grass that darkens as the rope comes down.
func _draw_rope_shadow() -> void:
	if phase != Phase.SWING:
		return
	var a := to_local(post_top())
	var b := to_local(mouth())
	var near := clampf((cos(theta) + 0.2) / 1.2, 0.0, 1.0)
	var col := Color(0.15, 0.1, 0.3, 0.3 * near)
	var x0 := lerpf(a.x, b.x, 0.08)
	var x1 := lerpf(a.x, b.x, 0.92)
	draw_rect(Rect2(x0, -6.0, x1 - x0, 10.0), col)


func _draw_legs(sit: float) -> void:
	for x: float in [0.0, 60.0, 150.0, 205.0]:
		var back := x == 60.0 or x == 205.0
		var c := BODY_DARK if back else BODY
		var r := Rect2(x - 22.0, -110.0 + sit, 44.0, 110.0 - sit)
		draw_rect(r, c)
		draw_rect(r, INK, false, 3.0)
		for k in 3:
			draw_circle(Vector2(x - 12.0 + 12.0 * k, -4.0), 5.0, BELLY)
		# Sporty wristbands.
		draw_rect(Rect2(x - 22.0, -40.0 + sit * 0.3, 44.0, 12.0), BAND)


func _draw_tail(sit: float) -> void:
	var swish := 0.15 * sin(_wobble_time * 2.5)
	var pts := PackedVector2Array()
	var top := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var p := Vector2(220.0 + 190.0 * t, -170.0 + sit + 130.0 * t * t - 40.0 * sin(t * PI)).rotated(swish * t)
		var w := lerpf(34.0, 4.0, t)
		pts.append(p + Vector2(0, w))
		top.append(p - Vector2(0, w))
	top.reverse()
	pts.append_array(top)
	draw_colored_polygon(pts, BODY)
	pts.append(pts[0])
	draw_polyline(pts, INK, 3.0, true)


## The long neck, from the shoulders up to the head. Returns the head centre.
func _draw_neck(sit: float, bob: float) -> Vector2:
	var turn := Vector2(cos(theta), sin(theta)) * 14.0 if phase == Phase.SWING else Vector2.ZERO
	var start := Vector2(0, -190 + sit)
	var head := Vector2(-170, -340 + sit + bob) + turn
	var ctrl := Vector2(-40, -330 + sit)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		var p := start.lerp(ctrl, t).lerp(ctrl.lerp(head, t), t)
		var d := (ctrl.lerp(head, t) - start.lerp(ctrl, t)).normalized()
		var n := Vector2(-d.y, d.x) * lerpf(44.0, 24.0, t)
		left.append(p + n)
		right.append(p - n)
	right.reverse()
	left.append_array(right)
	draw_colored_polygon(left, BODY)
	left.append(left[0])
	draw_polyline(left, INK, 3.0, true)
	return head


func _draw_head(c: Vector2) -> void:
	_oval(c, Vector2(52, 34), BODY, true, 0.12)
	# Sweatband.
	var band := PackedVector2Array([c + Vector2(-22, -30), c + Vector2(8, -34), c + Vector2(10, -20), c + Vector2(-20, -16)])
	draw_colored_polygon(band, BAND)
	draw_colored_polygon(PackedVector2Array([c + Vector2(10, -30), c + Vector2(34, -36), c + Vector2(30, -22)]), BAND)
	draw_circle(c + Vector2(-34, 8), 5.0, Color("#ff9cc4"))
	if phase == Phase.CALM and not hugging:
		# Dizzy: spiral eyes and stars turning round his head.
		for e in [Vector2(-14, -8), Vector2(6, -10)]:
			draw_arc(c + e, 8.0, 0.0, TAU * 1.5 + _wobble_time * 6.0, 16, INK, 2.5, true)
		for i in 4:
			var a := _wobble_time * 3.0 + TAU * i / 4.0
			_star(c + Vector2(cos(a) * 70.0, -46.0 + sin(a) * 18.0), 10.0)
	else:
		draw_circle(c + Vector2(-14, -8), 9.0, Color.WHITE)
		draw_circle(c + Vector2(-16, -8), 5.0, INK)
		draw_circle(c + Vector2(-14, -10), 1.8, Color.WHITE)
	# Smile (open and laughing when she is caught), the rope's wooden handle.
	var m := c + Vector2(-42, 14)
	if _laugh > 0.0 or hugging:
		_oval(m + Vector2(8, 2), Vector2(14, 9), Color("#7a2a4a"))
	else:
		draw_arc(m + Vector2(10, -6), 14.0, PI * 0.15, PI * 0.85, 12, INK, 3.0, true)
	var hand := to_local(mouth())
	draw_rect(Rect2(hand - Vector2(6, 16), Vector2(12, 26)), HANDLE)
	draw_rect(Rect2(hand - Vector2(6, 16), Vector2(12, 26)), INK, false, 2.0)


func _draw_shoes() -> void:
	for i in JUMPS:
		var p := to_local(shoe_position(i))
		var won := i < jumps
		var s := 1.0 + 0.6 * _shoe_pop[i]
		var col := SHOE if won else SHOE_EMPTY
		draw_arc(p, 22.0 * s, -PI / 2.0 + 0.7, -PI / 2.0 + TAU - 0.7, 20, INK if won else Color(1, 1, 1, 0.2), 15.0 * s, true)
		draw_arc(p, 22.0 * s, -PI / 2.0 + 0.7, -PI / 2.0 + TAU - 0.7, 20, col, 10.0 * s, true)
		if won:
			for k in 4:
				var a := -PI / 2.0 + 1.2 + k * (TAU - 2.4) / 3.0
				draw_circle(p + Vector2.from_angle(a) * 22.0 * s, 2.2 * s, INK)


func _star(at: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, Color("#fff27a"))
