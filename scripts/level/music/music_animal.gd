extends Node2D
## Little animals of the Music world, dancing and playing to the beat:
## hamsters that dance (hop, wiggle, spin), a frog on a drum, a bird that
## sings, a bunny with a trumpet. When the heroine comes close they get
## excited (bigger hops, sparkles, a note). Purely visual, no collision,
## never an enemy. Origin at the feet. Painted (assets/ai/musique/), moved in
## code, one canvas item each.

const Beat := preload("res://scripts/level/music/beat.gd")
const Painted := preload("res://scripts/fx/painted.gd")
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
const FROG := Color("#8ccf5a")
const FROG_PICTURE := preload("res://assets/ai/musique/frog.png")
const DRUM := preload("res://assets/ai/musique/drum.png")
const STICK := preload("res://assets/ai/musique/stick.png")
const BIRD := preload("res://assets/ai/musique/bird.png")
const BIRD_OPEN := preload("res://assets/ai/musique/bird_open.png")
const BUNNY := preload("res://assets/ai/musique/bunny.png")
const TRUMPET := preload("res://assets/ai/musique/trumpet.png")
## Row of the bird picture just under its perch: above bobs, below stays.
const PERCH_ROW := 101.0
var _clock := 0.0
var _excited := 0.0
var _was_near := false
## Notes flying out: [position, age, degree].
var _notes: Array[Array] = []
var _last_beat := -1


## Pure: hop height (px) of a dancer `t` s into the music (`excited` 0..1).
static func hop(t: float, excited: float) -> float:
	return (10.0 + 22.0 * excited) * Beat.pulse(t)


## The painted hamster that dances instead of a drawing (made on first use:
## the hamster enemy sets `kind` after this node is ready).
var _painted: Node2D


func _dance_painted() -> void:
	if _painted == null:
		_painted = Painted.make("hamster", 0.4)
		add_child(_painted)
		_painted.call(&"show_anim", &"walk")
	var t := _t()
	var p := Beat.pulse(t)
	# A full spin (a squash on x) every 4 beats when excited.
	var spin := 1.0
	if _excited > 0.3:
		var bar := fposmod(t, 4.0 * Beat.beat_length())
		if bar < Beat.beat_length():
			spin = cos(bar / Beat.beat_length() * TAU)
	_painted.position = Vector2(0, -hop(t, _excited)) * size
	_painted.rotation = sin(t * TAU / Beat.beat_length() / 2.0) * 0.12
	_painted.scale = Vector2((-size if flip else size) * spin, size * (1.0 - 0.1 * p))


func _physics_process(delta: float) -> void:
	# Purely visual: nothing to do (or draw) while off screen.
	var seen := Cull.on_screen(self, 320.0 * size)
	if _painted != null:
		# Freezes its animation and skeleton too.
		_painted.visible = seen
		_painted.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	if not seen:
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
	if kind == "hamster":
		_dance_painted()
	queue_redraw()


func _t() -> float:
	return _clock - delay * Beat.beat_length()


func _mouth() -> Vector2:
	match kind:
		"bird":
			return Vector2(24, -70)
		"bunny":
			return Vector2(70, -80)
		_:
			return Vector2(0, -90)


func _draw() -> void:
	var t := _t()
	var p := Beat.pulse(t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-size if flip else size, size))
	match kind:
		"hamster":
			pass # painted (_dance_painted)
		"frog":
			_frog(t, p)
		"bird":
			_bird(t, p)
		_:
			_bunny(t, p)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-size if flip else size, size))
	for n in _notes:
		Beat.draw_quaver(self, n[0], 11.0, Beat.note_color(n[2]), 1.0 - float(n[1]) / 1.1)


func _frog(t: float, p: float) -> void:
	# The frog behind its little drum, hitting it with two sticks.
	draw_texture_rect(FROG_PICTURE, Rect2(-39, -102 + 3.0 * p, 78, 89 - 3.0 * p), false)
	draw_texture_rect(DRUM, Rect2(-36, -44, 72, 44), false)
	var base := Transform2D(0.0, Vector2(-size if flip else size, size), 0.0, Vector2.ZERO)
	for s in [-1.0, 1.0]:
		var up := (1.0 - p) if s < 0.0 else Beat.pulse(t + Beat.beat_length() / 2.0)
		var hand := Vector2(s * 30, -56 + 8.0 * (1.0 - up))
		var tip := hand + Vector2(-s * 18, 10.0 + 14.0 * (1.0 - up))
		draw_set_transform_matrix(base * Transform2D((tip - hand).angle(), hand))
		draw_texture_rect(STICK, Rect2(-6, -4, hand.distance_to(tip) + 11.0, 8), false)
		draw_set_transform_matrix(base)
		draw_circle(hand, 7.5, Beat.EDGE)
		draw_circle(hand, 5.5, FROG)


func _bird(_t_now: float, p: float) -> void:
	# A perch, the bird bobbing and singing, beak open on the beat.
	var picture := BIRD_OPEN if p > 0.5 else BIRD
	var full := Vector2(picture.get_size())
	var k := 104.0 / full.y
	var x := -full.x * k / 2.0
	var perch := -104.0 + PERCH_ROW * k
	draw_texture_rect_region(picture, Rect2(x, perch - 1.0, full.x * k, -perch + 1.0),
			Rect2(0, PERCH_ROW, full.x, full.y - PERCH_ROW))
	var lift := 4.0 * p
	draw_texture_rect_region(picture, Rect2(x, -104.0 - lift, full.x * k, PERCH_ROW * k + lift),
			Rect2(0, 0, full.x, PERCH_ROW))


func _bunny(t: float, p: float) -> void:
	# Bobbing on the beat and swaying, the trumpet's bell swelling.
	var y := 6.0 * p
	var tilt := sin(t * TAU / Beat.beat_length() / 2.0) * 0.08
	var base := Transform2D(0.0, Vector2(-size if flip else size, size), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(base * Transform2D(tilt, Vector2.ZERO))
	draw_texture_rect(BUNNY, Rect2(-36, -130 - y, 72, 130 + y), false)
	var s := 1.0 + 0.18 * p
	draw_texture_rect(TRUMPET, Rect2(20, -73 - y - 13.0 * s, 56 * s, 25 * s), false)
	draw_set_transform_matrix(base)