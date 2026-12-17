extends Node2D
## The upper half of the Pony sky, alive: puffy clouds on three depths (they
## slide at different speeds against the camera), two hot-air balloons and two
## kites drifting by. Purely visual, follows the camera, a few dozen shapes in
## one `_draw`. Nothing outside the screen is ever drawn.

const VIEW := Vector2(1920.0, 1080.0)
const WRAP := 2600.0
## Per depth: parallax factor, drift (px/s), colour, scale, band of screen y.
const LAYERS: Array = [
	[0.06, 6.0, Color("#bfe3ff"), 0.7, Vector2(40.0, 230.0)],
	[0.14, 11.0, Color("#e6f4ff"), 1.0, Vector2(70.0, 330.0)],
	[0.26, 18.0, Color("#ffffff"), 1.4, Vector2(110.0, 400.0)],
]
## Clouds per depth, as x seeds in [0, 1] and y seeds in [0, 1].
const SEEDS: Array = [
	[Vector2(0.05, 0.3), Vector2(0.38, 0.8), Vector2(0.62, 0.1), Vector2(0.88, 0.6)],
	[Vector2(0.18, 0.7), Vector2(0.45, 0.2), Vector2(0.74, 0.9), Vector2(0.95, 0.4)],
	[Vector2(0.12, 0.5), Vector2(0.55, 0.85), Vector2(0.83, 0.15)],
]
const CLOUD := preload("res://assets/ai/plein_air/cloud.png")
const BALLOONS: Array[Texture2D] = [preload("res://assets/ai/plein_air/balloon.png"),
		preload("res://assets/ai/plein_air/balloon2.png")]
const KITE := preload("res://assets/ai/plein_air/kite.png")
const KITE_COLORS: Array[Color] = [Color("#7a5cff"), Color("#ff7a3d")]

var _time := 0.0
var _cam_x := 0.0


func _ready() -> void:
	z_index = 0


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		var centre := cam.get_screen_center_position()
		global_position = centre - VIEW / 2.0
		_cam_x = centre.x
	queue_redraw()


## Pure: screen x of an object wrapped around the view, `margin` px off both sides.
static func wrapped_x(seed_x: float, cam_x: float, parallax: float, drift: float, time: float, margin: float) -> float:
	var span := VIEW.x + 2.0 * margin
	return fposmod(seed_x * span - cam_x * parallax + time * drift, span) - margin


func _draw() -> void:
	for l in LAYERS.size():
		var layer: Array = LAYERS[l]
		var band: Vector2 = layer[4]
		for s: Vector2 in SEEDS[l]:
			var x := wrapped_x(s.x, _cam_x, layer[0], layer[1], _time, 220.0)
			var y := band.x + (band.y - band.x) * s.y + 6.0 * sin(_time * 0.4 + s.x * 9.0)
			_cloud(Vector2(x, y), layer[3], layer[2])
	for i in 2:
		_balloon(i)
		_kite(i)


func _cloud(at: Vector2, k: float, col: Color) -> void:
	draw_texture_rect(CLOUD, Rect2(at + Vector2(-108.0, -70.0) * k, Vector2(220.0, 128.0) * k), false, col)


func _balloon(i: int) -> void:
	var x := wrapped_x(0.2 + 0.5 * i, _cam_x, 0.18, 14.0 + 4.0 * i, _time, 200.0)
	var y := 150.0 + 150.0 * i + 14.0 * sin(_time * 0.6 + i * 2.0)
	draw_texture_rect(BALLOONS[i], Rect2(x - 50.0, y - 50.0, 100.0, 174.0), false)

func _kite(i: int) -> void:
	var x := wrapped_x(0.55 + 0.35 * i, _cam_x, 0.3, 22.0 + 6.0 * i, _time, 160.0)
	var y := 120.0 + 170.0 * i + 24.0 * sin(_time * 0.9 + i * 1.7)
	var col := KITE_COLORS[i]
	var tilt := 0.25 * sin(_time * 1.3 + i)
	draw_set_transform(Vector2(x, y), tilt)
	draw_texture_rect(KITE, Rect2(-26, -38, 52, 80), false, col)
	draw_set_transform(Vector2.ZERO)
	var tail := PackedVector2Array()
	for t in 6:
		tail.append(Vector2(x + 6.0 * sin(_time * 3.0 + t) - 4.0 * t, y + 38.0 + 16.0 * t))
	draw_polyline(tail, Color("#ff4d6d"), 3.0)
