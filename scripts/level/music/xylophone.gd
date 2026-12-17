extends Node2D
## Singing xylophone (signature mechanic of the Music world, see
## docs/LEVEL_DESIGN.md): a row of big coloured keys she walks and jumps on.
## Each key sings its note when she lands on it (it dips, a note flies out),
## so a row is a scale: climbing a staircase of keys plays the scale going
## up, walking along a flat row is a glissando. Keys can float over a pit
## (they are solid from above only). When every key of a row has sung, the
## xylophone plays its little tune back and throws sparkles: a wordless
## "bravo". Origin: top-left corner of the first key. Drawn in code, in one
## canvas item.

const Beat := preload("res://scripts/level/music/beat.gd")
const Cull := preload("res://scripts/fx/cull.gd")

signal note_played(index: int, degree: int)
## Every key of the row has sung at least once.
signal completed

const KEY_SIZE := Vector2(104, 28)
const DIP := 10.0
const DIP_TIME := 0.25
const NOTE_LIFE := 1.2
const PEG := Color("#f4e3b5")

@export var count := 6
## Distance between the left edges of two keys (px).
@export var spacing := 112.0
## Each key is this much higher than the previous one (px, negative = lower).
@export var rise := 0.0
## Degree of the lowest key (see Beat.pitch).
@export var first_note := 0

var keys: Array[AnimatableBody2D] = []
var played: Array[bool] = []
var is_complete := false
var _dip: Array[float] = []
var _standing := -1
## Flying notes: [position, age, degree].
var _notes: Array[Array] = []
var _time := 0.0


func _ready() -> void:
	add_to_group(&"xylophones")
	for i in count:
		var key := AnimatableBody2D.new()
		key.name = "Key%d" % (i + 1)
		key.position = key_rest(i)
		var shape := RectangleShape2D.new()
		shape.size = KEY_SIZE
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = KEY_SIZE / 2.0
		collision.one_way_collision = true
		key.add_child(collision)
		add_child(key)
		keys.append(key)
		played.append(false)
		_dip.append(0.0)


## Pure-ish: top-left of key `i` at rest (local).
func key_rest(i: int) -> Vector2:
	return Vector2(i * spacing, -i * rise)


## Pure: degree sung by key `i` of `n`: the scale goes up with the keys
## (up a staircase, or left to right on a flat row).
static func degree_of(i: int, n: int, rise_px: float, first: int) -> int:
	return first + (n - 1 - i if rise_px < 0.0 else i)


func _physics_process(delta: float) -> void:
	_time += delta
	var player := Beat.player_of(get_tree())
	var now := -1
	if player != null:
		var feet := Beat.feet_of(player)
		for i in keys.size():
			var top_left := keys[i].global_position
			if Beat.stands_on(feet, player.is_on_floor(), top_left.x, top_left.x + KEY_SIZE.x, top_left.y):
				now = i
				break
	if now != -1 and now != _standing:
		play_key(now)
	_standing = now
	for i in keys.size():
		_dip[i] = maxf(0.0, _dip[i] - delta)
		var down := DIP * sin(PI * _dip[i] / DIP_TIME) if _dip[i] > 0.0 else 0.0
		var key_pos := key_rest(i) + Vector2(0, down + (3.0 if i == _standing else 0.0))
		# A static body is only moved when it really moves (a write every frame stirs the physics server).
		if not keys[i].position.is_equal_approx(key_pos):
			keys[i].position = key_pos
	for n in _notes:
		n[1] += delta
		n[0] += Vector2(sin(n[1] * 5.0) * 30.0, -90.0) * delta
	_notes = _notes.filter(func(n: Array) -> bool: return n[1] < NOTE_LIFE)
	if Cull.on_screen(self, KEY_SIZE.x * count + 320.0):
		queue_redraw()


## Key `i` sings (she landed on it, or a test asks).
func play_key(i: int) -> void:
	var degree := degree_of(i, count, rise, first_note)
	_dip[i] = DIP_TIME
	Beat.play_note(get_tree(), degree)
	_notes.append([key_rest(i) + Vector2(KEY_SIZE.x / 2.0, -20.0), 0.0, degree])
	note_played.emit(i, degree)
	if not played[i]:
		played[i] = true
		if not is_complete and not played.has(false):
			_complete()


func _complete() -> void:
	is_complete = true
	completed.emit()
	var tween := create_tween()
	for i in count:
		tween.tween_interval(0.12)
		tween.tween_callback(_bravo_key.bind(i))


func _bravo_key(i: int) -> void:
	var degree := degree_of(i, count, rise, first_note)
	_dip[i] = DIP_TIME
	Beat.play_note(get_tree(), degree + 5)
	Fx.sparkle(global_position + key_rest(i) + Vector2(KEY_SIZE.x / 2.0, -10.0), Beat.note_color(degree), 10)
	_notes.append([key_rest(i) + Vector2(KEY_SIZE.x / 2.0, -20.0), 0.0, degree])


func _draw() -> void:
	for i in keys.size():
		var degree := degree_of(i, count, rise, first_note)
		var col := Beat.note_color(degree)
		var r := Rect2(keys[i].position, KEY_SIZE)
		# Little shadow, then the bar with a lit top and its two pegs.
		draw_rect(Rect2(r.position + Vector2(4, 8), r.size), Color(0, 0, 0, 0.18))
		draw_rect(r.grow(3.0), Beat.EDGE)
		draw_rect(r, col)
		draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(r.size.x - 8, 7)), col.lightened(0.35))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 7), Vector2(r.size.x, 7)), col.darkened(0.2))
		for px in [16.0, r.size.x - 16.0]:
			draw_circle(r.position + Vector2(px, r.size.y / 2.0), 5.0, Beat.EDGE)
			draw_circle(r.position + Vector2(px, r.size.y / 2.0), 3.5, PEG)
		if played[i]:
			var glow := 0.25 + 0.15 * sin(_time * 4.0 + i)
			draw_rect(Rect2(r.position + Vector2(10, -6), Vector2(r.size.x - 20, 4)), Color(1, 1, 0.8, glow))
	for n in _notes:
		var a := 1.0 - float(n[1]) / NOTE_LIFE
		Beat.draw_quaver(self, n[0], 16.0, Beat.note_color(n[2]), a)
