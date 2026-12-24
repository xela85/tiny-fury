extends CanvasLayer
## Wordless cleaning gauge at the top of the screen: a soapy bar that fills
## from a goo splat to a star. Pops in while she cleans, then leaves.

const GOO := preload("res://assets/ai/menage/stain2.png")
const STAR := preload("res://assets/sprites/pickups/painted/star.png")
const SIZE := Vector2(380, 30)
const STAY := 2.6

var value := 0.0
var _goal := 0.0
var _left := 0.0
var _kick := 0.0
var _face: Control


func _ready() -> void:
	layer = 5
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_face.position = Vector2(0, 64)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.modulate.a = 0.0
	_face.draw.connect(_draw_face)
	add_child(_face)


## The room is now `share` (0..1) of the way to spotless.
func bump(share: float) -> void:
	if share < _goal:
		value = 0.0 # another room
	_goal = minf(share, 1.0)
	_left = STAY
	_kick = 1.0


func _process(delta: float) -> void:
	_left -= delta
	_kick = maxf(0.0, _kick - delta * 4.0)
	var a := move_toward(_face.modulate.a, 1.0 if _left > 0.0 else 0.0, delta * 4.0)
	if a <= 0.0 and _face.modulate.a <= 0.0:
		return
	_face.modulate.a = a
	value = move_toward(value, _goal, delta * 0.9)
	_face.queue_redraw()


func _draw_face() -> void:
	var r := Rect2(-SIZE / 2.0, SIZE)
	var ink := StyleBoxFlat.new()
	ink.bg_color = Color("#2f2030")
	ink.set_corner_radius_all(22)
	_face.draw_style_box(ink, r.grow(6.0))
	ink.bg_color = Color("#8a6a4a")
	ink.set_corner_radius_all(16)
	_face.draw_style_box(ink, r)
	if value > 0.04:
		ink.bg_color = Color("#6fd8ee")
		_face.draw_style_box(ink, Rect2(r.position, Vector2(SIZE.x * value, SIZE.y)))
		ink.bg_color = Color(1, 1, 1, 0.55)
		_face.draw_style_box(ink, Rect2(r.position + Vector2(8, 5), Vector2(maxf(SIZE.x * value - 16.0, 2.0), 7)))
	_face.draw_texture_rect(GOO, Rect2(r.position + Vector2(-42, -12), Vector2(54, 54)), false)
	var s := 64.0 * (1.0 + 0.25 * _kick + (0.3 if value >= 1.0 else 0.0))
	_face.draw_texture_rect(STAR, Rect2(Vector2(SIZE.x / 2.0 + 8.0, 0) - Vector2(s, s) / 2.0, Vector2(s, s)), false)
