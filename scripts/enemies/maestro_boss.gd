extends "res://scripts/enemies/boss_base.gd"
## Music world boss: the Maestro, a crested dino who sings through the long
## tube on his head and conducts with a baton. A musical battle, like
## "Simon": four big drums stand on his stage, each with its colour, shape
## and note. He plays a series of THREE notes on them (each drum lights up,
## hops and sings, its shape pops in his bubble), then it is her turn: she
## repeats the series by landing on the drums. Right: a dot fills in his
## bubble for each note; three right and he is amazed (a "hit"). Wrong: a
## soft "bloop", he tilts his head kindly and plays the same series again.
## If she waits, he plays it again too. Never a punishment, as many tries
## as she wants. Three series repeated and he bows, the doudou falls.
## No contact damage, no stomp. Drawn in code.

const Pad := preload("res://scripts/enemies/maestro/music_pad.gd")
const Beat := preload("res://scripts/level/music/beat.gd")
const Painted := preload("res://scripts/fx/painted.gd")
const PaintedBar := preload("res://scripts/fx/painted_bar.gd")
const PODIUM := preload("res://assets/ai/musique/podium.png")
## Painted conductor: size of one picture pixel.
const K := 0.8

enum Phase { WAIT, SHOW, LISTEN, CHEER, OOPS, CALM }

const HITS := 3
## Notes in each series (asked for: three).
const SERIES := 3
## The drums, px from the left edge of the arena.
const PAD_X: Array[float] = [420.0, 760.0, 1100.0, 1440.0]
const LEAD_IN := 1.0
const NOTE_TIME := 0.85
## After his last note, before her turn.
const HAND_OVER := 0.5
## She does nothing for this long: he plays the series again.
const IDLE_REPLAY := 7.0
const CHEER_TIME := 2.2
const OOPS_TIME := 1.4
const BODY := Color("#4fc3a1")
const BODY_DARK := Color("#2f8f78")
const BELLY := Color("#d8f5c8")
const CREST := Color("#ff9d3b")
const TIE := Color("#e8304a")
const BUBBLE := Color("#fffaf0")

signal series_done(hits: int)

var phase := Phase.WAIT
var pads: Array[Pad] = []
## The series he plays now (drum indexes) and how many she got right.
var series: Array[int] = []
var got := 0
var rng := RandomNumberGenerator.new()
var _phase_time := 0.0
var _shown := 0
var _idle := 0.0
var _crest_color := CREST
var _crest_glow := 0.0
var _baton := 0.0
## Quavers flying out of his crest: [position, age, colour].
var _notes: Array[Array] = []
var _look: Node2D
var _front: Node2D


func _ready() -> void:
	super()
	_sprite.visible = false
	_dust.visible = false
	_look = Painted.make("maestro", K)
	_visual.add_child(_look)
	# His bubble and quavers go in front of him.
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	rng.seed = 1909
	# The drums stand on the stage from the start (she sees them walking in).
	_place_pads.call_deferred()


func _place_pads() -> void:
	var arena := get_parent() as Node2D
	if pads.is_empty() and arena != null:
		_make_pads(arena.global_position.x)


## Pure: the series of round `round_index` (0, 1, 2...). The first one goes
## left to right (easy), the others are random, never the same drum twice
## in a row.
static func make_series(round_index: int, length: int, random: RandomNumberGenerator, pad_count := 4) -> Array[int]:
	var out: Array[int] = []
	if round_index == 0:
		for i in length:
			out.append(i % pad_count)
		return out
	var last := -1
	for i in length:
		var pick := random.randi_range(0, pad_count - 2)
		if last != -1 and pick >= last:
			pick += 1
		out.append(pick)
		last = pick
	return out


## Pure: is drum `pad` the right next note? (`got` already right before it).
static func is_right(the_series: Array[int], got_so_far: int, pad: int) -> bool:
	return got_so_far < the_series.size() and the_series[got_so_far] == pad


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	if pads.is_empty():
		_make_pads(min_x - 120.0)


## The four drums, `left` = x of the left edge of the arena.
func _make_pads(left: float) -> void:
	var floor_y := global_position.y
	for i in PAD_X.size():
		var pad := Pad.new()
		pad.name = "MusicPad%d" % (i + 1)
		pad.index = i
		get_parent().add_child(pad)
		pad.global_position = Vector2(left + PAD_X[i], floor_y)
		pad.pressed.connect(_on_pad_pressed)
		pads.append(pad)


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	_sfx("honk", 1.0)
	_new_series()


func _new_series() -> void:
	series = make_series(brain.hits, SERIES, rng, pads.size() if not pads.is_empty() else 4)
	_show()


## He plays the series (again).
func _show() -> void:
	phase = Phase.SHOW
	_phase_time = -LEAD_IN
	_shown = 0
	got = 0
	_set_awake(false)


func _set_awake(on: bool) -> void:
	for pad in pads:
		pad.awake = on


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_phase_time += delta
	_crest_glow = maxf(0.0, _crest_glow - delta * 1.5)
	_baton = maxf(0.0, _baton - delta * 3.0)
	match phase:
		Phase.SHOW:
			if _shown < series.size() and _phase_time >= _shown * NOTE_TIME:
				_play_note(series[_shown])
				_shown += 1
			elif _shown >= series.size() and _phase_time >= (series.size() - 1) * NOTE_TIME + HAND_OVER:
				_listen()
		Phase.LISTEN:
			_idle += delta
			if _idle >= IDLE_REPLAY:
				_show()
		Phase.CHEER:
			if _phase_time >= CHEER_TIME:
				if brain.hits >= HITS:
					_calm()
				else:
					_new_series()
		Phase.OOPS:
			if _phase_time >= OOPS_TIME:
				_show()
	for n in _notes:
		n[1] += delta
		n[0] += Vector2(-40.0 + sin(n[1] * 6.0) * 30.0, -110.0) * delta
	_notes = _notes.filter(func(n: Array) -> bool: return n[1] < 1.4)
	brain.x = global_position.x
	queue_redraw()


func _play_note(i: int) -> void:
	if i < pads.size():
		pads[i].ring()
	_crest_color = Pad.COLORS[i % Pad.COLORS.size()]
	_crest_glow = 1.0
	_baton = 1.0
	_notes.append([crest_tip(), 0.0, _crest_color])


func _listen() -> void:
	phase = Phase.LISTEN
	_phase_time = 0.0
	_idle = 0.0
	got = 0
	_set_awake(true)


func _on_pad_pressed(i: int) -> void:
	if phase != Phase.LISTEN:
		return
	_idle = 0.0
	if is_right(series, got, i):
		got += 1
		_crest_color = Pad.COLORS[i % Pad.COLORS.size()]
		_crest_glow = 0.6
		if got >= series.size():
			_well_done()
	else:
		_oops()


func _well_done() -> void:
	brain.hits += 1
	phase = Phase.CHEER
	_phase_time = 0.0
	_set_awake(false)
	var head := global_position + Vector2(0, -330)
	Fx.sparkle(head, Color("#fff27a"), 40)
	Fx.confetti(head, 50)
	Fx.shake(5.0, 0.25)
	_sfx("cheer", 1.0)
	_squash(Vector2(0.85, 1.2))
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", global_position)
	hit_taken.emit(brain.hits)
	series_done.emit(brain.hits)


func _oops() -> void:
	phase = Phase.OOPS
	_phase_time = 0.0
	got = 0
	_set_awake(false)
	_sfx("not_ready", 0.8)
	_squash(Vector2(1.08, 0.94))


func _calm() -> void:
	phase = Phase.CALM
	_phase_time = 0.0
	brain.state = Brain.State.CALM
	_set_awake(true)
	_sfx("honk", 1.25)
	for i in pads.size():
		var tween := create_tween()
		tween.tween_interval(0.15 * i)
		tween.tween_callback(pads[i].ring)
	Fx.sparkle(global_position + Vector2(0, -300), Color("#7fe08a"), 40)
	remove_from_group(GROUP)
	calmed.emit()


func is_listening() -> bool:
	return phase == Phase.LISTEN


func is_showing() -> bool:
	return phase == Phase.SHOW


func crest_tip() -> Vector2:
	return global_position + Vector2(28, -398)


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
	Fx.sparkle(global_position + Vector2(0, -260), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	var bob := 0.0
	var tilt := 0.0
	match phase:
		Phase.SHOW, Phase.LISTEN, Phase.WAIT:
			bob = 6.0 * sin(_wobble_time * TAU / Beat.beat_length() / 2.0)
		Phase.CHEER:
			bob = -absf(sin(_phase_time * 9.0)) * 40.0
		Phase.OOPS:
			tilt = -0.18 * sin(minf(_phase_time * 4.0, PI))
		Phase.CALM:
			tilt = 0.25 * minf(_phase_time * 2.0, 1.0) if not hugging else 0.0
	# Podium.
	PaintedBar.bar(self, PODIUM, Rect2(-134, -44, 268, 46))
	_look.position = Vector2(0, -40 + bob)
	_look.rotation = tilt
	var anim := &"idle"
	if phase == Phase.SHOW:
		anim = &"walk" # he swings his arms while he conducts
	elif phase == Phase.CHEER:
		anim = &"roar"
	elif hugging:
		anim = &"hug"
	_look.call(&"show_anim", anim)
	_front.queue_redraw()


func _draw_front() -> void:
	# The tip of his crest glows with the note he plays.
	if _crest_glow > 0.0:
		_front.draw_circle(to_local(crest_tip()), 30.0 + 18.0 * _crest_glow, Color(_crest_color, 0.6 * _crest_glow))
	_draw_bubble()
	for n in _notes:
		Beat.draw_quaver(_front, n[0] - global_position, 18.0, n[2], 1.0 - float(n[1]) / 1.4)


## His bubble: the shapes of the notes as he plays them, then three slots
## that fill as she repeats them (wordless).
func _draw_bubble() -> void:
	if phase == Phase.WAIT or phase == Phase.CALM:
		return
	var centre := Vector2(-40, -470)
	var size := Vector2(260, 100)
	var r := Rect2(centre - size / 2.0, size)
	_front.draw_rect(r.grow(5.0), Beat.EDGE)
	_front.draw_rect(r, BUBBLE)
	_front.draw_colored_polygon(PackedVector2Array([centre + Vector2(10, 48), centre + Vector2(40, 48), centre + Vector2(40, 90)]), Beat.EDGE)
	_front.draw_colored_polygon(PackedVector2Array([centre + Vector2(15, 44), centre + Vector2(36, 44), centre + Vector2(37, 80)]), BUBBLE)
	for i in series.size():
		var at := centre + Vector2((i - (series.size() - 1) / 2.0) * 80.0, 0)
		var pad_i := series[i]
		var col := Pad.COLORS[pad_i % Pad.COLORS.size()]
		var shape_name := Pad.SHAPES[pad_i % Pad.SHAPES.size()]
		var show := false
		var alpha := 1.0
		match phase:
			Phase.SHOW:
				show = i < _shown
			Phase.LISTEN:
				show = i < got or brain.hits == 0
				alpha = 1.0 if i < got else 0.3
			Phase.CHEER:
				show = true
			Phase.OOPS:
				show = false
		_front.draw_circle(at, 32.0, Color(Beat.EDGE, 0.15))
		if show:
			Pad.draw_shape(_front, shape_name, at, 26.0, Color(Beat.EDGE, alpha), 6.0)
			Pad.draw_shape(_front, shape_name, at, 26.0, Color(col, alpha))
		if phase == Phase.LISTEN and i == got:
			var b := 0.5 + 0.5 * sin(_wobble_time * 8.0)
			_front.draw_arc(at, 36.0, 0.0, TAU, 24, Color(Beat.EDGE, 0.4 + 0.4 * b), 4.0)
	if phase == Phase.OOPS:
		# A kind little "again" swirl instead of the shapes.
		_front.draw_arc(centre, 30.0, 0.0, PI * 1.6, 20, Beat.EDGE, 7.0)
		_front.draw_colored_polygon(PackedVector2Array([centre + Vector2(30, 6), centre + Vector2(16, -14), centre + Vector2(42, -12)]), Beat.EDGE)
