extends AnimatableBody2D
## Dancing note (Music world): a big double quaver floating over a pit. Its
## beam is the platform; it hops gently on every beat of the music (half of
## them on the off-beat, like an equaliser), and sings its note when she
## lands on it. Never far: a small hop she rides without thinking. Solid from
## above only. Origin at the middle of the top of the beam. Drawn in code.

const Beat := preload("res://scripts/level/music/beat.gd")
const Cull := preload("res://scripts/fx/cull.gd")

signal sung(degree: int)

const WIDTH := 176.0
const THICK := 24.0
## Height of each hop (px).
const HOP := 18.0
const STEM := 70.0

## Degree it sings (see Beat.pitch); also its colour.
@export var note := 0
## Hops half a beat later than the others.
@export var offbeat := false

var base_y := 0.0
var _clock := 0.0
var _was_on := false
var _glow := 0.0


func _ready() -> void:
	add_to_group(&"beat_platforms")
	base_y = position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH, THICK)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, THICK / 2.0)
	collision.one_way_collision = true
	add_child(collision)


## Pure: height above its rest position `t` s into the music.
static func hop_offset(t: float, off: bool) -> float:
	return HOP * Beat.pulse(t + (Beat.beat_length() / 2.0 if off else 0.0))


func _physics_process(delta: float) -> void:
	_clock = Beat.follow(_clock, delta, Beat.music_position(get_tree()))
	position.y = base_y - hop_offset(_clock, offbeat)
	_glow = maxf(0.0, _glow - delta)
	var player := Beat.player_of(get_tree())
	var on := false
	if player != null:
		on = Beat.stands_on(Beat.feet_of(player), player.is_on_floor(), global_position.x - WIDTH / 2.0,
				global_position.x + WIDTH / 2.0, global_position.y)
		if on and not _was_on:
			_glow = 0.5
			Beat.play_note(get_tree(), note)
			Fx.sparkle(global_position + Vector2(0, -6), Beat.note_color(note), 8)
			sung.emit(note)
	_was_on = on
	if Cull.on_screen(self, WIDTH + 260.0):
		queue_redraw()


func _draw() -> void:
	var col := Beat.note_color(note)
	var w := WIDTH / 2.0
	var lit := col.lerp(Color.WHITE, 0.35 + _glow)
	# Stems down to two note heads.
	for sx in [-w + 18.0, w - 18.0]:
		draw_line(Vector2(sx, THICK - 2), Vector2(sx, THICK + STEM), Beat.EDGE, 9.0)
		draw_line(Vector2(sx, THICK - 2), Vector2(sx, THICK + STEM), col.darkened(0.15), 5.0)
		var head := PackedVector2Array()
		for i in 14:
			var a := TAU * i / 14.0
			head.append(Vector2(sx - 16.0, THICK + STEM + 4.0) + Vector2(cos(a) * 24.0, sin(a) * 16.0).rotated(-0.4))
		draw_colored_polygon(head, col)
		draw_polyline(head + PackedVector2Array([head[0]]), Beat.EDGE, 3.0)
	# The beam (the platform).
	var beam := Rect2(-w, 0, WIDTH, THICK)
	draw_rect(beam.grow(3.0), Beat.EDGE)
	draw_rect(beam, col)
	draw_rect(Rect2(-w + 4, 3, WIDTH - 8, 7), lit)
