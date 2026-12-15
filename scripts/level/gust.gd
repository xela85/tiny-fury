extends Area2D
## Gust of wind (world 5, the twist): a zone where the wind blows sideways
## now and then, ACTIVE s on, REST s off. Wind streaks show up WARN s before
## it blows. It only ever helps (pushes the way the level goes) and is weak
## enough to walk against. Origin at the top-left of the zone. Drawn in code.

## Zone size (px).
@export var size := Vector2(384, 192)
## 1 = pushes right, -1 = left.
@export var direction := 1
## Start of the cycle (s), to desynchronise neighbours.
@export var offset := 0.0

const ACTIVE := 3.0
const REST := 3.0
const WARN := 1.0
const PUSH := 160.0
const WindShader := preload("res://scripts/fx/wind.gdshader")

## Visible wind (wind.gdshader) behind the streaks, power eased in and out.
var wind: ColorRect

var _time := 0.0


## Pure: is the gust blowing at time `t` (s since the start of the cycle)?
static func is_blowing(t: float) -> bool:
	return fposmod(t, ACTIVE + REST) < ACTIVE


## Pure: are the warning streaks shown (blowing, or about to)?
static func is_warning(t: float) -> bool:
	var c := fposmod(t, ACTIVE + REST)
	return c < ACTIVE or c >= ACTIVE + REST - WARN


func _ready() -> void:
	monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = size / 2.0
	add_child(collision)
	_time = offset
	# Fresh copy of the screen under the zone, so the wind bends what is drawn now.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	copy.rect = Rect2(Vector2.ZERO, size)
	copy.show_behind_parent = true
	add_child(copy)
	wind = ColorRect.new()
	wind.name = "Wind"
	wind.size = size
	wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = WindShader
	mat.set_shader_parameter(&"rect_size", size)
	mat.set_shader_parameter(&"dir", Vector2(direction, 0.0))
	mat.set_shader_parameter(&"power", 0.0)
	wind.material = mat
	add_child(wind)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var target := 1.0 if is_blowing(_time) else (0.3 if is_warning(_time) else 0.0)
	var mat := wind.material as ShaderMaterial
	var power: float = mat.get_shader_parameter(&"power")
	mat.set_shader_parameter(&"power", move_toward(power, target, delta * 2.0))
	if not is_blowing(_time):
		return
	for body in get_overlapping_bodies():
		if body.is_in_group(&"player") and body is CharacterBody2D:
			var p := body as CharacterBody2D
			if is_instance_valid(p.get(&"hanging_on")):
				continue
			p.move_and_collide(Vector2(PUSH * direction * delta, 0.0))


func _draw() -> void:
	if not is_warning(_time):
		return
	var blowing := is_blowing(_time)
	var alpha := 0.8 if blowing else 0.35
	for i in 7:
		var row := fposmod(i * 0.43, 1.0)
		var y := 24.0 + row * (size.y - 48.0)
		var t := fposmod(_time * (1.6 if blowing else 0.8) + i * 0.29, 1.0)
		var x0 := size.x * t if direction > 0 else size.x * (1.0 - t)
		var length := 90.0 * sin(PI * t)
		var points := PackedVector2Array()
		for k in 6:
			var x := x0 - direction * length * k / 5.0
			points.append(Vector2(x, y + 5.0 * sin(x * 0.04)))
		draw_polyline(points, Color(0.44, 0.66, 0.91, alpha * 0.6 * sin(PI * t)), 9.0, true)
		draw_polyline(points, Color(1, 1, 1, alpha * sin(PI * t)), 5.0, true)
	if blowing:
		# A little curl at the head of each gust.
		var c := Vector2(size.x * fposmod(_time * 0.9, 1.0), size.y / 2.0)
		draw_arc(c, 14.0, 0.0, PI * 1.5, 12, Color(1, 1, 1, 0.6), 3.0, true)
