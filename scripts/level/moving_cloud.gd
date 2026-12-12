extends AnimatableBody2D
## Moving cloud platform: glides between its spawn point and spawn + `travel`
## (a smooth back-and-forth), one-way so she can jump up through it. The
## heroine rides along. Origin at the middle of the top surface. Drawn in code.

## Offset of the far end of the trip (px).
@export var travel := Vector2(320, 0)
## Seconds for a full round trip.
@export var period := 6.0
## Width in tiles.
@export var tiles := 3
## Start of the trip (0..1 of a round trip), to desynchronise clouds.
@export var phase := 0.0

const THICKNESS := 28.0
const TILE := 64.0

var _origin := Vector2.ZERO
var _time := 0.0


## Pure: offset along the trip at `time` seconds (0 -> travel -> 0, eased).
static func offset_at(time: float, trip: Vector2, round_trip: float, start_phase := 0.0) -> Vector2:
	var t := time / round_trip + start_phase
	return trip * (0.5 - 0.5 * cos(TAU * t))


## Pure: the horizontal span (min x, max x) the cloud ever covers.
static func span_x(origin_x: float, trip_x: float, width: float) -> Vector2:
	return Vector2(minf(origin_x, origin_x + trip_x) - width / 2.0, maxf(origin_x, origin_x + trip_x) + width / 2.0)


func _ready() -> void:
	_origin = position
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
	position = _origin + offset_at(0.0, travel, period, phase)


func _physics_process(delta: float) -> void:
	_time += delta
	position = _origin + offset_at(_time, travel, period, phase)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var half := tiles * TILE / 2.0
	var n := tiles * 2
	for i in n:
		var x := -half + (i + 0.5) * (tiles * TILE / n)
		var r := 22.0 + 6.0 * sin(i * 1.7)
		draw_circle(Vector2(x, 14.0 + 4), r, Color("#9fb4e6"))
	for i in n:
		var x := -half + (i + 0.5) * (tiles * TILE / n)
		var r := 22.0 + 6.0 * sin(i * 1.7)
		draw_circle(Vector2(x, 12.0), r * 0.9, Color("#ffffff"))
