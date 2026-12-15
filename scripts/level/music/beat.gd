extends RefCounted
## Shared rules of the Music world (Pays de la Musique): the beat everything
## dances to, the notes keys and drums sing, and "did she just land on it?".
## Pure static functions, used by xylophone.gd, beat_platform.gd, drum.gd,
## music_prop.gd and the Maestro boss.

## Tempo of musique_loop (tools/music/synth.py).
const BPM := 108.0
const MUSIC := "musique_loop"
## Sound played for every note (a marimba C5), pitched by the game.
const NOTE_SOUND := "note"
## Major pentatonic (C D E G A), in semitones: any order sounds nice.
const PENTATONIC: Array[int] = [0, 2, 4, 7, 9]
## One colour per degree of the scale (a rainbow, repeated each octave).
const NOTE_COLORS: Array[Color] = [
	Color("#ff5b6e"), Color("#ffa13b"), Color("#ffd93b"), Color("#5fd36a"), Color("#4fb3ff"),
	Color("#9b7bff"), Color("#ff7ad9"),
]
const EDGE := Color("#2b1a3a")
## She stands on a surface when her feet are this close to it (px).
const FEET_TOLERANCE := 12.0
## The clock never drifts more than this from the music before it snaps (s).
const SNAP := 0.12


## Pure: length of one beat (s).
static func beat_length(bpm := BPM) -> float:
	return 60.0 / bpm


## Pure: where we are inside the current beat, 0 (on the beat) to 1.
static func phase(t: float, bpm := BPM) -> float:
	return fposmod(t, beat_length(bpm)) / beat_length(bpm)


## Pure: a quick "hop" on each beat: 1 right on the beat, back to 0 before the next.
static func pulse(t: float, bpm := BPM) -> float:
	var p := phase(t, bpm)
	return exp(-p * 6.0)


## Pure: pitch of degree `degree` of the pentatonic scale (0 = the C of the
## sample, 5 = one octave up, negative = lower).
static func pitch(degree: int) -> float:
	var octave := floori(float(degree) / PENTATONIC.size())
	var semis := PENTATONIC[posmod(degree, PENTATONIC.size())] + 12 * octave
	return pow(2.0, semis / 12.0)


static func note_color(degree: int) -> Color:
	return NOTE_COLORS[posmod(degree, NOTE_COLORS.size())]


## Pure: is someone whose feet are at `feet` standing on the top of a
## surface from `left` to `right` at height `top`?
static func stands_on(feet: Vector2, on_floor: bool, left: float, right: float, top: float) -> bool:
	return on_floor and feet.x >= left - 4.0 and feet.x <= right + 4.0 and absf(feet.y - top) <= FEET_TOLERANCE


## Pure: next value of a local clock that follows the music. `music_pos` < 0
## when the world's music is not playing (the clock just runs).
static func follow(clock: float, delta: float, music_pos: float) -> float:
	clock += delta
	if music_pos < 0.0:
		return clock
	var diff := music_pos - clock
	if absf(diff) > SNAP:
		return music_pos
	return clock + diff * 0.1


## Playback position of the world's music, or -1 if it is not playing.
static func music_position(tree: SceneTree) -> float:
	if tree == null:
		return -1.0
	var sfx := tree.root.get_node_or_null(^"Sfx")
	if sfx == null or sfx.get(&"_music_name") != MUSIC:
		return -1.0
	var player: AudioStreamPlayer = sfx.get(&"_music")
	if player == null or not player.playing:
		return -1.0
	return player.get_playback_position() + AudioServer.get_time_since_last_mix()


## Plays degree `degree` as a marimba note.
static func play_note(tree: SceneTree, degree: int) -> void:
	if tree == null:
		return
	var sfx := tree.root.get_node_or_null(^"Sfx")
	if sfx != null and sfx.has_method(&"play_pitched"):
		sfx.call(&"play_pitched", NOTE_SOUND, pitch(degree))


static func player_of(tree: SceneTree) -> CharacterBody2D:
	if tree == null:
		return null
	return tree.get_first_node_in_group(&"player") as CharacterBody2D


## Her feet (bottom centre of the body).
static func feet_of(player: CharacterBody2D) -> Vector2:
	var size: Variant = player.get(&"SIZE")
	var h: float = (size as Vector2).y if size is Vector2 else 120.0
	return player.global_position + Vector2(0, h / 2.0)


## Draws a quaver (eighth note) on `item`, head centre at `at`.
static func draw_quaver(item: CanvasItem, at: Vector2, size: float, color: Color, alpha := 1.0) -> void:
	var edge := Color(EDGE, alpha)
	var col := Color(color, alpha)
	var head := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		head.append(at + Vector2(cos(a) * size * 0.62, sin(a) * size * 0.45).rotated(-0.35))
	item.draw_colored_polygon(head, col)
	item.draw_polyline(head + PackedVector2Array([head[0]]), edge, 2.0)
	var top := at + Vector2(size * 0.55, -size * 1.9)
	item.draw_line(at + Vector2(size * 0.55, -size * 0.1), top, edge, maxf(2.0, size * 0.16))
	item.draw_line(top, top + Vector2(size * 0.6, size * 0.6), edge, maxf(2.0, size * 0.18))
