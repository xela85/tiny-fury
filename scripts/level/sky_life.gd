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
const BALLOON_COLORS: Array[Color] = [Color("#ff6f91"), Color("#ffc145")]
const KITE_COLORS: Array[Color] = [Color("#7a5cff"), Color("#ff7a3d")]
const SHAPE := [Vector3(-60.0, 8.0, 46.0), Vector3(-20.0, -14.0, 58.0), Vector3(32.0, -6.0, 52.0), Vector3(72.0, 10.0, 38.0)]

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
	for c: Vector3 in SHAPE:
		draw_circle(at + Vector2(c.x, c.y) * k, c.z * k, col)
	draw_rect(Rect2(at + Vector2(-60.0, 8.0) * k, Vector2(132.0, 46.0) * k), col)


func _balloon(i: int) -> void:
	var x := wrapped_x(0.2 + 0.5 * i, _cam_x, 0.18, 14.0 + 4.0 * i, _time, 200.0)
	var y := 150.0 + 150.0 * i + 14.0 * sin(_time * 0.6 + i * 2.0)
	var col := BALLOON_COLORS[i]
	var r := 46.0
	draw_circle(Vector2(x, y), r, col)
	draw_circle(Vector2(x - 14.0, y), r * 0.5, col.lightened(0.35))
	draw_line(Vector2(x - 20.0, y + r - 6.0), Vector2(x - 12.0, y + r + 28.0), Color("#6b4a2b"), 3.0)
	draw_line(Vector2(x + 20.0, y + r - 6.0), Vector2(x + 12.0, y + r + 28.0), Color("#6b4a2b"), 3.0)
	draw_rect(Rect2(x - 15.0, y + r + 26.0, 30.0, 20.0), Color("#a9743d"))


func _kite(i: int) -> void:
	var x := wrapped_x(0.55 + 0.35 * i, _cam_x, 0.3, 22.0 + 6.0 * i, _time, 160.0)
	var y := 120.0 + 170.0 * i + 24.0 * sin(_time * 0.9 + i * 1.7)
	var col := KITE_COLORS[i]
	var tilt := 0.25 * sin(_time * 1.3 + i)
	var pts := PackedVector2Array([Vector2(0, -34), Vector2(24, 0), Vector2(0, 38), Vector2(-24, 0)])
	for j in pts.size():
		pts[j] = pts[j].rotated(tilt) + Vector2(x, y)
	draw_colored_polygon(pts, col)
	var tail := PackedVector2Array()
	for t in 6:
		tail.append(Vector2(x + 6.0 * sin(_time * 3.0 + t) - 4.0 * t, y + 38.0 + 16.0 * t))
	draw_polyline(tail, Color("#ff4d6d"), 3.0)
