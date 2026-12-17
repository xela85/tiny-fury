extends Node2D
## A few little birds crossing the empty sky, slowly, so the sky is alive.
## Purely visual. Follows the camera, 4 tiny pictures (cheap).

const COUNT := 4
const SKY_BAND := Vector2(90.0, 360.0)
const PICTURE := preload("res://assets/ai/plein_air/swallow.png")

var _time := 0.0
var _seed: Array[Vector2] = []


func _ready() -> void:
	z_index = 0
	for i in COUNT:
		_seed.append(Vector2(float(i) * 570.0 + 130.0, SKY_BAND.x + (SKY_BAND.y - SKY_BAND.x) * float(i % 3) / 2.0 + 25.0 * i))


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		global_position = cam.get_screen_center_position() - Vector2(960.0, 540.0)
	queue_redraw()


func _draw() -> void:
	for i in _seed.size():
		var s := _seed[i]
		var x := fposmod(s.x + _time * (28.0 + 6.0 * i), 2200.0) - 140.0
		var y := s.y + 10.0 * sin(_time * 0.9 + i * 2.0)
		# Wings beating: the picture is squashed and stretched.
		var flap := sin(_time * 6.0 + i * 1.7)
		draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.35 + 0.75 * flap))
		draw_texture_rect(PICTURE, Rect2(-32, -13, 64, 26), false)
	draw_set_transform(Vector2.ZERO)