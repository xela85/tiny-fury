extends Node2D
## Candy jar hanging above the boss belt (Bébé Glouton fight). When lit
## (glowing, bouncing arrow under it) a head-bump from below or a scream
## drops a giant candy onto the belt. Origin at the bottom of the jar.

const EDGE := Color("#2b1a3a")
const PICTURE := preload("res://assets/ai/objets/jar.png")
const CANDY := preload("res://assets/ai/objets/candy.png")
const WIDTH := 110.0
const HEIGHT := 120.0

var lit := false:
	set(value):
		lit = value
		queue_redraw()
var time := 0.0
var candy_color := Color("#ff5fa2")


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


## Pure: is a head at `head` (global) bumping a jar whose bottom centre is
## `bottom`? She must be moving up and right under it.
static func is_head_bump(head: Vector2, vel_y: float, bottom: Vector2) -> bool:
	return vel_y < 0.0 and absf(head.x - bottom.x) <= WIDTH * 0.6 and head.y <= bottom.y + 12.0 and head.y >= bottom.y - HEIGHT


func _draw() -> void:
	# Rope up to the ceiling.
	draw_line(Vector2(0, -HEIGHT), Vector2(0, -HEIGHT - 900), EDGE, 6.0)
	if lit:
		var glow := 0.5 + 0.5 * sin(time * 8.0)
		draw_circle(Vector2(0, -HEIGHT / 2.0), WIDTH * (0.8 + 0.1 * glow), Color(1, 0.95, 0.4, 0.35))
	draw_texture_rect(PICTURE, Rect2(-WIDTH / 2.0 - 8, -HEIGHT - 20, WIDTH + 16, HEIGHT + 22), false)
	for i in 6:
		var p := Vector2(-26 + (i % 3) * 26, -28 - (i / 3) * 32)
		draw_texture_rect(CANDY, Rect2(p - Vector2(22, 12), Vector2(44, 24)), false,
				candy_color if i % 2 == 0 else Color("#ffd93b"))
	# Bump button under the jar.
	draw_rect(Rect2(-24, 0, 48, 14), Color("#ffd93b") if lit else Color("#c9a0b8"))
	draw_rect(Rect2(-24, 0, 48, 14), EDGE, false, 3.0)
	if lit:
		# Big arrow under it pointing UP: "bump here".
		var y := 120.0 + 10.0 * sin(time * 8.0)
		var arrow := PackedVector2Array([Vector2(-16, y + 50), Vector2(16, y + 50), Vector2(16, y + 20),
				Vector2(36, y + 20), Vector2(0, y - 16), Vector2(-36, y + 20), Vector2(-16, y + 20)])
		draw_colored_polygon(arrow, Color("#ffd93b"))
		arrow.append(arrow[0])
		draw_polyline(arrow, EDGE, 4.0, true)
