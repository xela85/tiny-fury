extends Node2D
## Decor of the Music world that dances to the beat: loudspeakers that
## thump, metronomes that swing, a giant pipe organ (landmark), a gramophone
## and clouds of floating notes. Purely visual, no collision. Origin at the
## foot. Drawn in code.

const Beat := preload("res://scripts/level/music/beat.gd")
const Cull := preload("res://scripts/fx/cull.gd")

## "speaker", "metronome", "organ", "gramophone", "notes".
@export var kind := "speaker"
@export var size := 1.0

const WOOD := Color("#9a5a35")
const WOOD_DARK := Color("#6b3a22")
const GOLD := Color("#ffd23f")
const CONE := Color("#3a2a4a")
const PIPE := Color("#e9d8ff")

var _clock := 0.0


func _physics_process(delta: float) -> void:
	if not Cull.on_screen(self, 360.0 * size):
		return
	_clock = Beat.follow(_clock, delta, Beat.music_position(get_tree()))
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	match kind:
		"speaker":
			_speaker()
		"metronome":
			_metronome()
		"organ":
			_organ()
		"gramophone":
			_gramophone()
		_:
			_notes()


func _box(r: Rect2, col: Color, edge := 4.0) -> void:
	draw_rect(r.grow(edge), Beat.EDGE)
	draw_rect(r, col)


func _speaker() -> void:
	var p := Beat.pulse(_clock)
	var s := 1.0 + 0.06 * p
	_box(Rect2(-60, -190, 120, 190), WOOD)
	draw_rect(Rect2(-60, -190, 120, 10), WOOD.lightened(0.25))
	for c: Array in [[Vector2(0, -130), 38.0], [Vector2(0, -50), 26.0]]:
		draw_circle(c[0], (c[1] + 6.0) * s, Beat.EDGE)
		draw_circle(c[0], c[1] * s, CONE)
		draw_circle(c[0], c[1] * 0.45 * s, CONE.lightened(0.3))
		draw_circle(c[0] + Vector2(-6, -6), c[1] * 0.15, Color(1, 1, 1, 0.5))
	if p > 0.3:
		for k in 2:
			draw_arc(Vector2(0, -130), 60.0 + k * 22.0 + (1.0 - p) * 30.0, -0.6, 0.6, 8, Color(GOLD, p * 0.7), 4.0)
			draw_arc(Vector2(0, -130), 60.0 + k * 22.0 + (1.0 - p) * 30.0, PI - 0.6, PI + 0.6, 8, Color(GOLD, p * 0.7), 4.0)


func _metronome() -> void:
	var swing := sin(PI * fposmod(_clock, 2.0 * Beat.beat_length()) / Beat.beat_length()) * 0.45
	var body := PackedVector2Array([Vector2(-55, 0), Vector2(55, 0), Vector2(22, -210), Vector2(-22, -210)])
	draw_colored_polygon(body, Beat.EDGE)
	draw_colored_polygon(PackedVector2Array([Vector2(-48, -4), Vector2(48, -4), Vector2(18, -204), Vector2(-18, -204)]), WOOD)
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -30), Vector2(26, -30), Vector2(12, -170), Vector2(-12, -170)]), Color("#fff1d6"))
	var pivot := Vector2(0, -40)
	var tip := pivot + Vector2(0, -175).rotated(swing)
	draw_line(pivot, tip, Beat.EDGE, 8.0)
	draw_line(pivot, tip, GOLD, 4.0)
	var weight := pivot + Vector2(0, -110).rotated(swing)
	draw_rect(Rect2(weight - Vector2(13, 9), Vector2(26, 18)), Beat.EDGE)
	draw_rect(Rect2(weight - Vector2(10, 6), Vector2(20, 12)), GOLD)
	draw_circle(pivot, 8.0, Beat.EDGE)


func _organ() -> void:
	var p := Beat.pulse(_clock)
	_box(Rect2(-230, -150, 460, 150), WOOD_DARK, 5.0)
	draw_rect(Rect2(-230, -150, 460, 16), WOOD.lightened(0.2))
	# Pipes: tall in the middle, each one pulses in turn.
	for i in 11:
		var x := -200.0 + i * 40.0
		var h := 230.0 + 160.0 * (1.0 - absf(i - 5.0) / 5.0)
		var lit := p if (i + int(_clock / Beat.beat_length())) % 3 == 0 else 0.0
		_box(Rect2(x - 14, -150 - h, 28, h), PIPE.lerp(Color.WHITE, lit * 0.6), 3.0)
		draw_rect(Rect2(x - 14, -150 - h, 8, h), Color(1, 1, 1, 0.35))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 10, -175), Vector2(x + 10, -175), Vector2(x, -160)]), Beat.EDGE)
		if lit > 0.5:
			Beat.draw_quaver(self, Vector2(x + 6, -170 - h - 30.0 * (1.0 - lit)), 14.0, Beat.note_color(i), lit)
	# Keyboard.
	for k in 14:
		draw_rect(Rect2(-196 + k * 28, -110, 26, 50), Color("#fffaf0"))
	for k in [1, 2, 4, 5, 6, 8, 9, 11, 12]:
		draw_rect(Rect2(-196 + k * 28 - 8, -110, 16, 30), Beat.EDGE)


func _gramophone() -> void:
	var p := Beat.pulse(_clock)
	_box(Rect2(-70, -70, 140, 70), WOOD)
	draw_circle(Vector2(0, -80), 12.0, Beat.EDGE)
	draw_line(Vector2(0, -80), Vector2(30, -150), Beat.EDGE, 10.0)
	draw_line(Vector2(0, -80), Vector2(30, -150), GOLD.darkened(0.2), 6.0)
	var horn := PackedVector2Array([Vector2(24, -146), Vector2(36, -156), Vector2(150 + 8 * p, -280 - 8 * p), Vector2(60 - 8 * p, -300 - 10 * p)])
	draw_colored_polygon(horn, Beat.EDGE)
	draw_colored_polygon(PackedVector2Array([Vector2(28, -148), Vector2(34, -153), Vector2(142 + 8 * p, -280 - 8 * p), Vector2(66 - 8 * p, -294 - 10 * p)]), GOLD)
	Beat.draw_quaver(self, Vector2(120, -330 - 40.0 * Beat.phase(_clock)), 16.0, Beat.note_color(3), 1.0 - Beat.phase(_clock))


func _notes() -> void:
	for i in 5:
		var t := _clock * 0.8 + i * 1.3
		var at := Vector2(-90 + i * 45, -120 - 40.0 * sin(t) - (i % 2) * 50.0)
		Beat.draw_quaver(self, at, 18.0 + 4.0 * Beat.pulse(_clock + i * 0.1), Beat.note_color(i), 0.9)
