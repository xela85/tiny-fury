extends Node2D
## Sells the sled race in the banquise boss arena (one locked screen): snow
## lumps and little pines rush past on the ground, wind streaks fly by, and
## she wears red skis the whole time (she glides, never walks). Added by the Yéti boss; origin on the ground at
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
	_set_skis(true)


func _exit_tree() -> void:
	_set_skis(false)


func _set_skis(on: bool) -> void:
	if is_instance_valid(_player) and &"skiing" in _player:
		_player.set(&"skiing", on)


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
	_draw_skis()


func _pine(at: Vector2, s: float) -> void:
	var green := Color("#2f6b5a")
	for k in 3:
		var w := (60.0 - 14.0 * k) * s
		var y := at.y - (20.0 + 38.0 * k) * s
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-w, y - at.y), at + Vector2(w, y - at.y), at + Vector2(0, y - at.y - 60.0 * s)]), green)
		draw_line(at + Vector2(-w * 0.8, y - at.y - 4.0), at + Vector2(w * 0.8, y - at.y - 4.0), Color(1, 1, 1, 0.9), 5.0 * s)
	draw_rect(Rect2(at + Vector2(-6, -20) * s, Vector2(12, 20) * s), Color("#5a3a2a"))


## Her red skis, always on her feet during the race (even in the air).
func _draw_skis() -> void:
	if not is_instance_valid(_player):
		return
	var feet := to_local(_player.global_position + Vector2(0, 60))
	if feet.x < -80.0 or feet.x > WIDTH + 80.0:
		return
	var face := float(_player.get(&"facing")) if _player.get(&"facing") != null else 1.0
	var vy := (_player as CharacterBody2D).velocity.y if _player is CharacterBody2D else 0.0
	var tilt := clampf(vy / 2500.0, -0.25, 0.25) * face
	var bob := sin(_t * 18.0) * 1.5
	for k in 2:
		var off := Vector2(-8.0 * face, -2.0) if k == 0 else Vector2(6.0 * face, 2.0)
		var col := LUGE.darkened(0.25) if k == 0 else LUGE
		var pts := ski_points(face)
		for i in pts.size():
			pts[i] = feet + off + Vector2(0, bob) + pts[i].rotated(tilt)
		draw_polyline(pts, LUGE_DARK, 11.0, true)
		draw_polyline(pts, col, 7.0, true)
	# Little snow spray behind her when she glides.
	if (_player as CharacterBody2D).is_on_floor():
		var k2 := fmod(_t * 6.0, 1.0)
		draw_circle(feet + Vector2(-70.0 * face - 20.0 * k2 * face, -4), 10.0 * (1.0 - k2), Color(1, 1, 1, 0.8))


## Pure: a ski as a polyline under her feet, tip curled up in front.
static func ski_points(face: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-62 * face, 0), Vector2(50 * face, 0), Vector2(64 * face, -4),
		Vector2(72 * face, -14)])
