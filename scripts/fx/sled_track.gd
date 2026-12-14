extends Node2D
## Sells the sled race in the banquise boss arena (one locked screen): snow
## lumps and little pines rush past on the ground, wind streaks fly by, and
## she rides her own red luge. Added by the Yéti boss; origin on the ground at
## the arena's left edge.

const SPEED := 900.0
const WIDTH := 1920.0
const LUMPS := 9
const PINES := 4
const STREAKS := 14
const LUGE := Color("#e0453a")
const LUGE_DARK := Color("#7a1f1a")

var _t := 0.0
var _player: Node2D


func _ready() -> void:
	z_index = 2
	_player = get_tree().get_first_node_in_group(&"player") as Node2D


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Pure: x of a scrolling item `i` of `count` at time `t` (wraps the arena).
static func scroll_x(i: int, count: int, t: float, speed: float, width: float) -> float:
	return fposmod(width * float(i) / count - t * speed, width)


func _draw() -> void:
	for i in LUMPS:
		var x := scroll_x(i, LUMPS, _t, SPEED, WIDTH)
		draw_set_transform(Vector2(x, 2), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 26.0 + 8.0 * (i % 3), Color(1, 1, 1, 0.85))
	draw_set_transform(Vector2.ZERO)
	for i in PINES:
		var x := scroll_x(i, PINES, _t + 0.37, SPEED * 1.4, WIDTH)
		_pine(Vector2(x, 0), 0.7 + 0.15 * (i % 2))
	for i in STREAKS:
		var x := scroll_x(i, STREAKS, _t, SPEED * 2.2, WIDTH + 400.0) - 200.0
		var y := -60.0 - float((i * 137) % 700)
		draw_line(Vector2(x, y), Vector2(x + 90.0, y), Color(1, 1, 1, 0.45), 3.0)
	_draw_luge()


func _pine(at: Vector2, s: float) -> void:
	var green := Color("#2f6b5a")
	for k in 3:
		var w := (60.0 - 14.0 * k) * s
		var y := at.y - (20.0 + 38.0 * k) * s
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-w, y - at.y), at + Vector2(w, y - at.y), at + Vector2(0, y - at.y - 60.0 * s)]), green)
		draw_line(at + Vector2(-w * 0.8, y - at.y - 4.0), at + Vector2(w * 0.8, y - at.y - 4.0), Color(1, 1, 1, 0.9), 5.0 * s)
	draw_rect(Rect2(at + Vector2(-6, -20) * s, Vector2(12, 20) * s), Color("#5a3a2a"))


## Her red luge, under her feet.
func _draw_luge() -> void:
	if not is_instance_valid(_player):
		return
	if _player is CharacterBody2D and not (_player as CharacterBody2D).is_on_floor():
		return
	var feet := to_local(_player.global_position + Vector2(0, 60))
	if feet.x < -50.0 or feet.x > WIDTH + 50.0:
		return
	var bob := sin(_t * 18.0) * 2.0
	var body := PackedVector2Array([
		feet + Vector2(-50, -16 + bob), feet + Vector2(44, -16 + bob), feet + Vector2(58, -28 + bob),
		feet + Vector2(62, -10 + bob), feet + Vector2(48, -4 + bob), feet + Vector2(-50, -4 + bob)])
	draw_colored_polygon(body, LUGE)
	body.append(body[0])
	draw_polyline(body, LUGE_DARK, 3.0, true)
	draw_line(feet + Vector2(-46, 2 + bob), feet + Vector2(56, 2 + bob), LUGE_DARK, 4.0)
