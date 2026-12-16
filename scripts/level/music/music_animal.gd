extends Node2D
## Little animals of the Music world, dancing and playing to the beat:
## hamsters that dance (hop, wiggle, spin), a frog on a drum, a bird that
## sings, a bunny with a trumpet. When the heroine comes close they get
## excited (bigger hops, sparkles, a note). Purely visual, no collision,
## never an enemy. Origin at the feet. Drawn in code, one canvas item each.

const Beat := preload("res://scripts/level/music/beat.gd")
const Cull := preload("res://scripts/fx/cull.gd")

## "hamster", "frog", "bird", "bunny".
@export var kind := "hamster"
@export var size := 1.0
## Faces left instead of right.
@export var flip := false
## Starts this many beats later than its neighbours (a troupe does a wave).
@export var delay := 0.0

## She comes this close (px): they cheer.
const NEAR := 260.0
const FUR := Color("#f2b36b")
const FUR_LIGHT := Color("#fff1d6")
const PINK := Color("#ff9db5")
const FROG := Color("#6fd36a")
const BIRD := Color("#4fb3ff")
const BUNNY := Color("#f4f0ff")
const BRASS := Color("#ffd23f")

var _clock := 0.0
var _excited := 0.0
var _was_near := false
## Notes flying out: [position, age, degree].
var _notes: Array[Array] = []
var _last_beat := -1


## Pure: hop height (px) of a dancer `t` s into the music (`excited` 0..1).
static func hop(t: float, excited: float) -> float:
	return (10.0 + 22.0 * excited) * Beat.pulse(t)


func _physics_process(delta: float) -> void:
	# Purely visual: nothing to do (or draw) while off screen.
	if not Cull.on_screen(self, 320.0 * size):
		_notes.clear()
		_was_near = false
		return
	_clock = Beat.follow(_clock, delta, Beat.music_position(get_tree()))
	_excited = maxf(0.0, _excited - delta * 0.5)
	var player := Beat.player_of(get_tree())
	var near := player != null and player.global_position.distance_to(global_position) < NEAR
	if near:
		_excited = 1.0
		if not _was_near:
			Fx.sparkle(global_position + Vector2(0, -60 * size), Color("#fff27a"), 10)
	_was_near = near
	var t := _t()
	var beat := int(floor(t / Beat.beat_length()))
	if beat != _last_beat:
		_last_beat = beat
		if kind != "hamster" and (beat % 2 == 0 or _excited > 0.0):
			_notes.append([_mouth(), 0.0, beat % 7])
	for n in _notes:
		n[1] += delta
		n[0] += Vector2(sin(n[1] * 6.0) * 20.0, -70.0) * delta
	_notes = _notes.filter(func(n: Array) -> bool: return n[1] < 1.1)
	queue_redraw()


func _t() -> float:
	return _clock - delay * Beat.beat_length()


func _mouth() -> Vector2:
	match kind:
		"bird":
			return Vector2(24, -70)
		"bunny":
			return Vector2(60, -60)
		_:
			return Vector2(0, -90)


func _draw() -> void:
	var t := _t()
	var p := Beat.pulse(t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-size if flip else size, size))
	match kind:
		"hamster":
			_hamster(t, p)
		"frog":
			_frog(t, p)
		"bird":
			_bird(t, p)
		_:
			_bunny(t, p)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-size if flip else size, size))
	for n in _notes:
		Beat.draw_quaver(self, n[0], 11.0, Beat.note_color(n[2]), 1.0 - float(n[1]) / 1.1)


func _oval(c: Vector2, r: Vector2, col: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
	draw_colored_polygon(pts, col)


func _outlined(c: Vector2, r: Vector2, col: Color, rot := 0.0) -> void:
	_oval(c, r + Vector2(3, 3), Beat.EDGE, rot)
	_oval(c, r, col, rot)


func _eyes(c: Vector2, gap: float, r: float, happy: bool) -> void:
	for s in [-1.0, 1.0]:
		var e := c + Vector2(s * gap, 0)
		if happy:
			draw_arc(e + Vector2(0, 2), r, PI + 0.4, TAU - 0.4, 6, Beat.EDGE, 3.0)
		else:
			draw_circle(e, r, Beat.EDGE)
			draw_circle(e + Vector2(-r * 0.3, -r * 0.3), r * 0.35, Color.WHITE)


func _hamster(t: float, p: float) -> void:
	var y := -hop(t, _excited)
	var wiggle := sin(t * TAU / Beat.beat_length() / 2.0) * 0.25
	# A full spin (a squash on x) every 4 beats when excited.
	var spin := 1.0
	if _excited > 0.3:
		var bar := fposmod(t, 4.0 * Beat.beat_length())
		if bar < Beat.beat_length():
			spin = cos(bar / Beat.beat_length() * TAU)
	draw_set_transform(Vector2(0, y) * size, wiggle, Vector2((-size if flip else size) * spin, size * (1.0 - 0.12 * p)))
	# Feet, body, belly.
	_outlined(Vector2(-14, -4), Vector2(10, 6), PINK)
	_outlined(Vector2(14, -4), Vector2(10, 6), PINK)
	_outlined(Vector2(0, -36), Vector2(34, 32), FUR)
	_oval(Vector2(0, -30), Vector2(22, 22), FUR_LIGHT)
	# Arms waving up on the beat.
	for s in [-1.0, 1.0]:
		var arm := Vector2(s * 30, -44) + Vector2(s * 14, -18 * p - 4)
		draw_line(Vector2(s * 24, -40), arm, Beat.EDGE, 9.0)
		draw_line(Vector2(s * 24, -40), arm, PINK, 5.0)
	# Head with round ears and puffy cheeks.
	for s in [-1.0, 1.0]:
		_outlined(Vector2(s * 18, -88), Vector2(9, 9), FUR)
		_oval(Vector2(s * 18, -88), Vector2(5, 5), PINK)
	_outlined(Vector2(0, -70), Vector2(28, 22), FUR)
	_oval(Vector2(-14, -64), Vector2(9, 7), FUR_LIGHT)
	_oval(Vector2(14, -64), Vector2(9, 7), FUR_LIGHT)
	_eyes(Vector2(0, -74), 10.0, 4.0, _excited > 0.3)
	draw_circle(Vector2(0, -66), 3.5, PINK.darkened(0.3))
	draw_arc(Vector2(0, -61), 5.0, 0.3, PI - 0.3, 6, Beat.EDGE, 2.0)


func _frog(t: float, p: float) -> void:
	# A little drum, the frog behind it hitting it with two sticks.
	_outlined(Vector2(0, -50), Vector2(26, 34), FROG)
	_oval(Vector2(0, -44), Vector2(16, 22), Color("#d8f5c8"))
	for s in [-1.0, 1.0]:
		_outlined(Vector2(s * 14, -86), Vector2(11, 11), FROG)
		_oval(Vector2(s * 14, -87), Vector2(7, 7), Color.WHITE)
		draw_circle(Vector2(s * 14, -86), 3.5, Beat.EDGE)
	draw_arc(Vector2(0, -68), 12.0, 0.3, PI - 0.3, 8, Beat.EDGE, 3.0)
	var drum := Rect2(-34, -36, 68, 36)
	draw_rect(drum.grow(3.0), Beat.EDGE)
	draw_rect(drum, Color("#e8484f"))
	draw_rect(Rect2(-34, -36, 68, 7), BRASS)
	_oval(Vector2(0, -38), Vector2(34, 7), Color("#fff6e0"))
	for s in [-1.0, 1.0]:
		var up := (1.0 - p) if s < 0.0 else Beat.pulse(t + Beat.beat_length() / 2.0)
		var hand := Vector2(s * 26, -56 + 8.0 * (1.0 - up))
		var tip := hand + Vector2(-s * 18, 10.0 + 14.0 * (1.0 - up))
		draw_line(hand, tip, Beat.EDGE, 4.0)
		draw_circle(tip, 4.0, BRASS)
		_outlined(hand, Vector2(6, 6), FROG)


func _bird(t: float, p: float) -> void:
	# A perch, the bird bobbing and singing, beak opening on the beat.
	draw_line(Vector2(0, 0), Vector2(0, -34), Beat.EDGE, 8.0)
	draw_line(Vector2(-22, -34), Vector2(26, -34), Beat.EDGE, 7.0)
	var y := -4.0 * p
	_outlined(Vector2(-14, -56 + y), Vector2(14, 7), BIRD.darkened(0.2), 0.5)
	_outlined(Vector2(0, -54 + y), Vector2(20, 18), BIRD)
	_oval(Vector2(4, -50 + y), Vector2(11, 11), Color("#fff1c9"))
	_outlined(Vector2(10, -78 + y), Vector2(14, 13), BIRD)
	var open := 4.0 + 7.0 * p
	draw_colored_polygon(PackedVector2Array([Vector2(20, -80 + y), Vector2(36, -78 + y - open * 0.3), Vector2(22, -76 + y)]), BRASS)
	draw_colored_polygon(PackedVector2Array([Vector2(20, -76 + y), Vector2(34, -74 + y + open * 0.5), Vector2(22, -73 + y)]), BRASS.darkened(0.2))
	draw_circle(Vector2(12, -82 + y), 3.0, Beat.EDGE)
	draw_line(Vector2(6, -90 + y), Vector2(2, -100 + y + 4.0 * p), Beat.EDGE, 3.0)


func _bunny(t: float, p: float) -> void:
	var y := -6.0 * p
	for s in [-1.0, 1.0]:
		_outlined(Vector2(s * 12, -4), Vector2(12, 6), BUNNY)
	_outlined(Vector2(0, -38 + y), Vector2(24, 30), BUNNY)
	_oval(Vector2(0, -34 + y), Vector2(14, 18), Color("#ffe3ec"))
	var tilt := sin(t * TAU / Beat.beat_length() / 2.0) * 0.12
	for s in [-1.0, 1.0]:
		_outlined(Vector2(s * 10, -108 + y), Vector2(7, 22), BUNNY, s * 0.2 + tilt)
		_oval(Vector2(s * 10, -108 + y), Vector2(3, 15), PINK, s * 0.2 + tilt)
	_outlined(Vector2(0, -76 + y), Vector2(22, 19), BUNNY)
	_eyes(Vector2(-2, -80 + y), 9.0, 3.5, _excited > 0.3)
	draw_circle(Vector2(6, -70 + y), 3.0, PINK.darkened(0.2))
	# Trumpet, its bell swelling on the beat.
	var mouth := Vector2(16, -66 + y)
	draw_line(mouth, mouth + Vector2(30, 4), Beat.EDGE, 8.0)
	draw_line(mouth, mouth + Vector2(30, 4), BRASS, 4.0)
	var bell := mouth + Vector2(30, 4)
	var r := 9.0 + 5.0 * p
	draw_colored_polygon(PackedVector2Array([bell + Vector2(0, -3), bell + Vector2(16, -r), bell + Vector2(16, r), bell + Vector2(0, 3)]), Beat.EDGE)
	draw_colored_polygon(PackedVector2Array([bell + Vector2(1, -2), bell + Vector2(14, -r + 2), bell + Vector2(14, r - 2), bell + Vector2(1, 2)]), BRASS)
	for s in [-1.0, 1.0]:
		_outlined(mouth + Vector2(8 + s * 4, 10), Vector2(5, 5), BUNNY)
