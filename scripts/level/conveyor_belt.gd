extends StaticBody2D
## Candy-factory conveyor belt (Pays des Bonbons): a chocolate belt that
## carries the heroine (and dropped candies) along. One-way from below so she
## can always jump up through it. Chevrons on the belt slide in its direction
## so the child SEES where it goes. Belts sharing a `chain` (> 0) are flipped
## together by a lollipop lever (candy_lever.gd). Origin at the middle of the
## top surface. Painted, moved in code.

signal flipped(direction: int)

const Cull := preload("res://scripts/fx/cull.gd")
const TILE := 64.0
const THICKNESS := 34.0
## Her feet must be this close to the top surface to ride (px).
const RIDE_TOLERANCE := 10.0
## Half the width of her body (player.gd SIZE.x / 2) and feet below her origin.
const PLAYER_HALF_WIDTH := 28.0
const PLAYER_FEET := 60.0
const CHEVRON_GAP := 48.0
const CHEVRON := Color("#ffd6ea")
const BELT := preload("res://assets/ai/bonbons/belt.png")
const ROLLER := preload("res://assets/ai/bonbons/roller.png")
const WAFER := preload("res://assets/ai/bonbons/wafer.png")
const Painted := preload("res://scripts/fx/painted_bar.gd")
const EDGE := Color("#2b1a1a")

@export var tiles := 6
## 1 = carries to the right, -1 = to the left.
@export var direction := 1
## Belt speed (px/s). Slower than her run (420), so she can always walk
## against it.
@export var speed := 170.0
## Belts with the same chain (> 0) are flipped together by a lever.
@export var chain := 0
## Drawn height (px). A belt set into the ground fills the whole tile row.
@export var depth := THICKNESS

var _scroll := 0.0
var _flip_flash := 0.0


func _ready() -> void:
	add_to_group(&"conveyor_belts")
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width(), THICKNESS)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, THICKNESS / 2.0)
	collision.one_way_collision = true
	collision.one_way_collision_margin = 16.0
	add_child(collision)


func width() -> float:
	return tiles * TILE


## Pure: is someone whose feet are at `feet` (global) and whose body is
## `half_width` wide standing on a belt whose top-centre is `top_centre`?
static func is_riding(feet: Vector2, half_width: float, top_centre: Vector2, belt_width: float, on_floor: bool) -> bool:
	if not on_floor:
		return false
	if absf(feet.y - top_centre.y) > RIDE_TOLERANCE:
		return false
	return feet.x + half_width > top_centre.x - belt_width / 2.0 and feet.x - half_width < top_centre.x + belt_width / 2.0


## Pure: horizontal push for one frame.
static func carry(dir: int, belt_speed: float, delta: float) -> float:
	return float(dir) * belt_speed * delta


## Turns the belt around (lever, boss tantrum).
func flip() -> void:
	set_direction(-direction)


func set_direction(dir: int) -> void:
	if dir == direction:
		return
	direction = dir
	_flip_flash = 0.4
	if is_inside_tree():
		_play_sound("belt_turn")
	flipped.emit(direction)


func _play_sound(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)


func velocity() -> float:
	return direction * speed


func _physics_process(delta: float) -> void:
	_scroll = fposmod(_scroll + carry(direction, speed, delta), CHEVRON_GAP)
	_flip_flash = maxf(0.0, _flip_flash - delta)
	for p in get_tree().get_nodes_in_group(&"player"):
		var body := p as CharacterBody2D
		if body == null or (body.has_method(&"is_respawning") and body.call(&"is_respawning")):
			continue
		var feet := body.global_position + Vector2(0, PLAYER_FEET)
		if is_riding(feet, PLAYER_HALF_WIDTH, global_position, width(), body.is_on_floor()):
			body.move_and_collide(Vector2(carry(direction, speed, delta), 0))
	if Cull.on_screen(self, width() / 2.0 + 500.0):
		queue_redraw()


func _draw() -> void:
	var w := width()
	var half := w / 2.0
	if depth > THICKNESS:
		# Waffle biscuits under the belt, down into the ground.
		var h := depth - THICKNESS + 4.0
		var x0 := -half + 6.0
		var step := (w - 12.0) / tiles
		for i in tiles:
			draw_texture_rect(WAFER, Rect2(x0 + i * step, THICKNESS - 4.0, step, h), false)
	# The chocolate belt, a bit dark so the chevrons stand out.
	Painted.bar(self, BELT, Rect2(-half, 0, w, THICKNESS), Color(0.78, 0.7, 0.68))
	# Chevrons sliding the way the belt goes.
	var x := -half + _scroll - CHEVRON_GAP
	var tint := CHEVRON.lerp(Color.WHITE, _flip_flash / 0.4)
	while x < half + CHEVRON_GAP:
		var cx := x
		if cx > -half + 10.0 and cx < half - 10.0:
			var d := float(direction)
			var pts := PackedVector2Array([Vector2(cx - 9 * d, 6), Vector2(cx + 7 * d, 16),
					Vector2(cx - 9 * d, 26), Vector2(cx - 2 * d, 16)])
			draw_colored_polygon(pts, tint)
			pts.append(pts[0])
			draw_polyline(pts, EDGE, 2.0, true)
		x += CHEVRON_GAP
	# Candy rollers at both ends, turning the way it goes.
	var a := direction * _scroll / CHEVRON_GAP * TAU
	var r := THICKNESS / 2.0 + 2.0
	for side in [-1.0, 1.0]:
		draw_set_transform(Vector2(side * (half - 4.0), THICKNESS / 2.0), a)
		draw_texture_rect(ROLLER, Rect2(-r, -r, 2.0 * r, 2.0 * r), false)
	draw_set_transform(Vector2.ZERO)