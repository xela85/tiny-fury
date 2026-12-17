extends AnimatableBody2D
## Clock world: a wooden plank with brass ends that moves with the clock's
## time (TimeRewind.world_time), so it runs backwards when she rewinds.
## Made by gear_wheel.gd (`orbit`: round a gear, stays level) and
## pendulum.gd (`swing`: hangs under a pivot). One-way: she jumps up through it.

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")

const THICKNESS := 26.0
const TILE := 64.0
const WOOD := Color("#c98a4a")
const WOOD_DARK := Color("#7a4a26")
const BRASS := Color("#e2b85a")
const INK := Color("#3a2414")

## "orbit" or "swing".
@export var mode := "orbit"
## Orbit: distance from the centre (px). Swing: rod length (px).
@export var radius := 256.0
## Seconds per turn (orbit, < 0 = anticlockwise) or per swing back and forth.
@export var period := 10.0
## Start angle as a fraction of a turn (orbit) or of a swing.
@export var phase := 0.0
## Swing: amplitude (radians) on each side.
@export var amplitude := 0.6
@export var tiles := 3

## The centre of the orbit / pivot of the swing (local to the parent).
var centre := Vector2.ZERO
var _own_time := 0.0


## Pure: offset from the centre at clock time `t` (orbit: clockwise when
## period > 0, 0 = right of the centre; swing: 0 = straight down).
static func offset_at(kind: String, t: float, r: float, turn: float, start: float, amp: float) -> Vector2:
	if kind == "swing":
		var a := swing_angle(t, turn, start, amp)
		return Vector2(sin(a), cos(a)) * r
	var ang := TAU * (start + t / turn)
	return Vector2(cos(ang), sin(ang)) * r


## Pure: the pendulum angle (0 = straight down, > 0 = to the right).
static func swing_angle(t: float, turn: float, start: float, amp: float) -> float:
	return amp * sin(TAU * (start + t / turn))


func _ready() -> void:
	add_to_group(&"clock_planks")
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(tiles * TILE, THICKNESS)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, THICKNESS / 2.0)
	collision.one_way_collision = true
	collision.one_way_collision_margin = 16.0
	add_child(collision)
	position = centre + offset_at(mode, _time(), radius, period, phase, amplitude)


func _time() -> float:
	var tr := TimeRewind.find(self)
	return tr.world_time if tr != null else _own_time


func _physics_process(delta: float) -> void:
	_own_time += delta
	position = centre + offset_at(mode, _time(), radius, period, phase, amplitude)


func _draw() -> void:
	var half := tiles * TILE / 2.0
	var r := Rect2(-half, 0, tiles * TILE, THICKNESS)
	draw_rect(Rect2(r.position + Vector2(0, 6), r.size), Color(0, 0, 0, 0.18))
	draw_rect(r, WOOD_DARK)
	draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 12)), WOOD)
	for i in range(1, tiles):
		var x := -half + i * TILE
		draw_line(Vector2(x, 4), Vector2(x, THICKNESS - 6), WOOD_DARK, 2.0)
	for sx: float in [-half + 12.0, half - 12.0]:
		draw_rect(Rect2(sx - 12, -2, 24, THICKNESS + 2), BRASS)
		draw_circle(Vector2(sx, THICKNESS / 2.0 - 2), 4.0, INK)
	draw_line(Vector2(-half, 1), Vector2(half, 1), Color(1, 0.9, 0.7, 0.6), 2.0)
