extends AnimatableBody2D
## Buoy: a round red-and-white float that rides the tide (tide.gd). At high
## tide it floats up level with the sand and carries the heroine; at low tide
## it sinks with the water, or rests on the sand under it (`floor_y`). One-way
## (she can jump up through it). Origin at the middle of its top surface.
## Drawn in code.

## Width in tiles.
@export var tiles := 2
## Lowest top (px, global): the sand it rests on at low tide. Very big = none.
@export var floor_y := 100000.0
## Desynchronises the little bobbing of neighbouring buoys.
@export var bob_phase := 0.0

const TILE := 64.0
## Invisible extra width of the top surface on each side (px).
const EDGE_GRACE := 14.0
const THICKNESS := 26.0
## The top of the buoy sits this far above the water line.
const FREEBOARD := 10.0
const BOB_HEIGHT := 3.0
const BOB_SPEED := 2.2
const RED := Color("#ff5a4e")
const RED_DARK := Color("#b0302a")
const WHITE := Color("#fff8ec")

var _tide: Node2D
var _time := 0.0


## Pure: global y of the buoy's top for a water line `water` and its sand.
static func top_y(water: float, sand: float) -> float:
	return minf(water - FREEBOARD, sand)


## Pure: is it floating (true) or resting on its sand (false)?
static func is_floating(water: float, sand: float) -> bool:
	return water - FREEBOARD < sand


func _ready() -> void:
	add_to_group(&"buoys")
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	z_index = 2
	var shape := RectangleShape2D.new()
	# A bit wider than drawn: a one-tile gap between two buoys is then
	# narrower than her feet, so walking across never drops her in (#89).
	shape.size = Vector2(tiles * TILE + EDGE_GRACE * 2.0, THICKNESS)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, THICKNESS / 2.0)
	collision.one_way_collision = true
	collision.one_way_collision_margin = 16.0
	add_child(collision)
	_tide = get_tree().get_first_node_in_group(&"tide") as Node2D
	_time = bob_phase
	global_position.y = _target_y()


func _target_y() -> float:
	if _tide == null or not _tide.has_method(&"water_y"):
		return global_position.y
	var water: float = _tide.call(&"water_y")
	var y := top_y(water, floor_y)
	if is_floating(water, floor_y):
		y += sin(_time * BOB_SPEED) * BOB_HEIGHT
	return y


func _physics_process(delta: float) -> void:
	_time += delta
	global_position.y = _target_y()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var w := tiles * TILE - 8.0
	var half := w / 2.0
	var r := THICKNESS / 2.0 + 4.0
	# A fat rounded float with stripes, and a soft ripple under it.
	draw_rect(Rect2(-half - 6, THICKNESS - 4, w + 12, 6), Color(1, 1, 1, 0.45))
	_capsule(Vector2(0, THICKNESS / 2.0 + 2), half, r + 3, RED_DARK)
	_capsule(Vector2(0, THICKNESS / 2.0), half, r, RED)
	var stripes := maxi(2, tiles * 2)
	for i in stripes:
		if i % 2 == 1:
			continue
		var x0 := -half + w * float(i) / stripes + 6.0
		var sw := w / stripes - 6.0
		draw_rect(Rect2(x0, 2, sw, THICKNESS - 4), WHITE)
	draw_line(Vector2(-half + 10, 4), Vector2(half - 10, 4), Color(1, 1, 1, 0.6), 3.0, true)


func _capsule(c: Vector2, half: float, r: float, col: Color) -> void:
	draw_rect(Rect2(c.x - half + r, c.y - r, (half - r) * 2.0, r * 2.0), col)
	draw_circle(c + Vector2(-half + r, 0), r, col)
	draw_circle(c + Vector2(half - r, 0), r, col)
