extends Node2D
## Wordless rewind teacher (Clock world): a bubble over the heroine's head
## with the LB button (L key on the keyboard) and a little clock whose arrow
## turns backwards. Shown after a long fall (or when the golden gear's floor
## collapses) until she has rewound once in this game session.

const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")

const SHOW_TIME := 5.0
const ABOVE := Vector2(0, -150)
const BUBBLE := Rect2(-92, -50, 184, 100)
const PAPER := Color(1, 0.98, 0.9, 0.96)
const INK := Color("#2b1d3a")
const BUMPER := Color("#8a7cf0")

## Rewound once in this session: never shown again.
static var known := false

var player: Node2D
## The rewind lesson (stuck in its pit): big bubble, button pressing itself,
## shown even if she already knows (refreshed every frame by the lesson).
var lesson := false
var _left := 0.0
var _t := 0.0


func _ready() -> void:
	visible = false
	z_index = 60
	top_level = true
	if not Engine.is_editor_hint():
		InputSetup.device_changed.connect(queue_redraw)


## Pure: should the bubble show `left` s after being called?
static func should_show(is_known: bool, left: float) -> bool:
	return not is_known and left > 0.0


func show_now() -> void:
	if known:
		return
	_left = SHOW_TIME
	visible = true
	queue_redraw()


## Shown by the rewind lesson for the next instant (call every frame).
func show_lesson() -> void:
	lesson = true
	_left = 0.2
	visible = true


func learned() -> void:
	known = true
	lesson = false
	_left = 0.0
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	_t += delta
	if not should_show(known and not lesson, _left) or not is_instance_valid(player):
		visible = false
		lesson = false
		return
	global_position = player.global_position + ABOVE * (1.25 if lesson else 1.0)
	scale = Vector2.ONE * ((1.5 if lesson else 1.0) + 0.08 * sin(_t * 6.0))
	queue_redraw()


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = INK
	box.set_border_width_all(4)
	box.set_corner_radius_all(26)
	draw_style_box(box, BUBBLE)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 48), Vector2(14, 48), Vector2(0, 70)]), PAPER)
	draw_polyline(PackedVector2Array([Vector2(-14, 48), Vector2(0, 70), Vector2(14, 48)]), INK, 4.0, true)
	# In the lesson the button presses itself, again and again.
	var c := Vector2(-40, 5.0 if lesson and fmod(_t, 0.8) < 0.45 else 0.0)
	if not ButtonGlyph.draw_key(self, "LB", c, 24.0, BUMPER):
		# A shoulder button: a wide rounded bumper with "LB".
		var r := Rect2(c - Vector2(42, 20), Vector2(84, 40))
		var b := StyleBoxFlat.new()
		b.bg_color = BUMPER
		b.border_color = INK
		b.set_border_width_all(4)
		b.corner_radius_top_left = 22
		b.corner_radius_top_right = 22
		b.corner_radius_bottom_left = 8
		b.corner_radius_bottom_right = 8
		draw_style_box(b, r)
		draw_string(ThemeDB.fallback_font, c + Vector2(-20, 11), "LB", HORIZONTAL_ALIGNMENT_CENTER, 40, 28, Color.WHITE)
	# A clock with an arrow turning back (anticlockwise).
	var k := Vector2(48, 0)
	draw_circle(k, 32.0, INK)
	draw_circle(k, 27.0, Color("#fff6d8"))
	var a := -_t * 4.0 - PI / 2.0
	draw_line(k, k + Vector2(cos(a), sin(a)) * 20.0, INK, 4.0, true)
	draw_line(k, k + Vector2(0, -12), INK, 5.0, true)
	draw_arc(k, 38.0, -PI * 0.15, -PI * 1.1, 14, Color("#e8503f"), 5.0, true)
	var tip := k + Vector2(cos(-PI * 1.1), sin(-PI * 1.1)) * 38.0
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -2), tip + Vector2(9, -6), tip + Vector2(2, 10)]), Color("#e8503f"))
