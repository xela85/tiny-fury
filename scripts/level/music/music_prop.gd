extends Node2D
## Decor of the Music world that dances to the beat: loudspeakers that
## thump, metronomes that swing, a giant pipe organ (landmark), a gramophone
## and clouds of floating notes. Purely visual, no collision. Origin at the
## foot. Drawn in code.

const Art := preload("res://scripts/fx/prop_art.gd")
const Beat := preload("res://scripts/level/music/beat.gd")
const Cull := preload("res://scripts/fx/cull.gd")

## "speaker", "metronome", "organ", "gramophone", "notes".
@export var kind := "speaker"
@export var size := 1.0

const GOLD := Color("#ffd23f")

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


func _speaker() -> void:
	var p := Beat.pulse(_clock)
	Art.stand(self, "speaker", 195.0, size, Vector2.ZERO, Vector2(0.5, 1.0), 0.0, Vector2.ONE * (1.0 + 0.04 * p))
	if p > 0.3:
		for k in 2:
			draw_arc(Vector2(0, -130), 70.0 + k * 22.0 + (1.0 - p) * 30.0, -0.6, 0.6, 8, Color(GOLD, p * 0.7), 4.0)
			draw_arc(Vector2(0, -130), 70.0 + k * 22.0 + (1.0 - p) * 30.0, PI - 0.6, PI + 0.6, 8, Color(GOLD, p * 0.7), 4.0)


func _metronome() -> void:
	var swing := sin(PI * fposmod(_clock, 2.0 * Beat.beat_length()) / Beat.beat_length()) * 0.45
	Art.stand(self, "metronome", 215.0, size)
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
	Art.fit(self, "organ", Rect2(-210, -540, 420, 540))
	# Notes pop out of the pipes in turn.
	for i in 11:
		var h := 230.0 + 160.0 * (1.0 - absf(i - 5.0) / 5.0)
		if (i + int(_clock / Beat.beat_length())) % 3 == 0 and p > 0.5:
			Beat.draw_quaver(self, Vector2(-150 + i * 30, -170 - h - 30.0 * (1.0 - p)), 14.0, Beat.note_color(i), p)


func _gramophone() -> void:
	Art.stand(self, "gramophone", 320.0, size, Vector2.ZERO, Vector2(0.38, 1.0), 0.0,
			Vector2.ONE * (1.0 + 0.02 * Beat.pulse(_clock)))
	Beat.draw_quaver(self, Vector2(120, -330 - 40.0 * Beat.phase(_clock)), 16.0, Beat.note_color(3), 1.0 - Beat.phase(_clock))


func _notes() -> void:
	for i in 5:
		var t := _clock * 0.8 + i * 1.3
		var at := Vector2(-90 + i * 45, -120 - 40.0 * sin(t) - (i % 2) * 50.0)
		Beat.draw_quaver(self, at, 18.0 + 4.0 * Beat.pulse(_clock + i * 0.1), Beat.note_color(i), 0.9)
