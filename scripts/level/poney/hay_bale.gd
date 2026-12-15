extends StaticBody2D
## A stack of hay bales (Pony world): solid, the pony must jump over it (or
## climb it in two hops). Never hurts. When she lands on top, a puff of
## straw flies up. Origin on the ground at the middle of the stack.
## Drawn in code.

## Bales side by side and stacked.
@export var columns := 2
@export var rows := 1

const BALE := Vector2(64, 46)
const HAY := Color("#f2c84b")
const HAY_DARK := Color("#d19a2a")
const TWINE := Color("#b0532a")
const INK := Color("#3a2638")

var _was_on := false


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(columns * BALE.x, rows * BALE.y)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -shape.size.y / 2.0)
	add_child(collision)


## Pure: height of a stack of `rows` bales (px).
static func stack_height(row_count: int) -> float:
	return row_count * BALE.y


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if player == null:
		return
	var feet := player.global_position + Vector2(0, 60)
	var half := columns * BALE.x / 2.0
	var on := player.is_on_floor() and absf(feet.x - global_position.x) <= half + 30.0 \
			and absf(feet.y - (global_position.y - stack_height(rows))) <= 10.0
	if on and not _was_on:
		Fx.sparkle(Vector2(feet.x, feet.y - 6.0), HAY, 16)
	_was_on = on


func _draw() -> void:
	var left := -columns * BALE.x / 2.0
	for r in rows:
		var n := columns - (1 if r % 2 == 1 and columns > 1 else 0)
		var x0 := left + (BALE.x / 2.0 if r % 2 == 1 and columns > 1 else 0.0)
		for c in n:
			_bale(Rect2(x0 + c * BALE.x + 1.0, -(r + 1) * BALE.y + 1.0, BALE.x - 2.0, BALE.y - 2.0), r * 7 + c)


func _bale(r: Rect2, seed_i: int) -> void:
	draw_rect(r, HAY)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.62), Vector2(r.size.x, r.size.y * 0.38)), HAY_DARK)
	# Straw lines.
	for i in 6:
		var y := r.position.y + 6.0 + i * (r.size.y - 12.0) / 5.0
		var x := r.position.x + 4.0 + fposmod(seed_i * 13.0 + i * 17.0, r.size.x - 24.0)
		draw_line(Vector2(x, y), Vector2(x + 14.0, y + 1.5), HAY_DARK.darkened(0.15), 1.5)
	for f: float in [0.28, 0.72]:
		var x := r.position.x + r.size.x * f
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), TWINE, 3.0)
	draw_rect(r, INK, false, 2.0)
