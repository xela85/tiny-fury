extends "res://scripts/enemies/falling_rock.gd"
## Lightning of the final storm: the golden mark pulses on the ground, then a
## bolt strikes it (1 heart if she stands on it) and fades. Nothing falls.

const GOLD := Color("#ffd93b")
const TOP := 900.0
const FADE := 0.3


func _init() -> void:
	fall_time = 0.02
	radius = 62.0
	stays = FADE
	color = GOLD
	warn_color = GOLD


func _ready() -> void:
	super()
	add_to_group(&"storm_bolts")


## It just fades: no confetti.
func pop() -> void:
	queue_free()


## Pure: the zigzag of the bolt, from the sky to the mark.
static func zigzag(top: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		pts.append(Vector2((34.0 if i % 2 == 0 else -34.0) * (1.0 - k) + (14.0 if i == 4 else 0.0), -top * (1.0 - k)))
	return pts


func _draw() -> void:
	if not _done:
		var pulse := 0.5 + 0.5 * sin(_t * 14.0)
		var r := radius * (0.7 + 0.3 * minf(_t / warn_time, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, r, Color(warn_color, 0.25 + 0.3 * pulse))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(warn_color, 0.95), 6.0)
		draw_set_transform(Vector2.ZERO)
		return
	var a := clampf(1.0 - (_t - warn_time - fall_time) / FADE, 0.0, 1.0)
	var pts := zigzag(TOP)
	draw_polyline(pts, Color(1.0, 0.7, 0.2, 0.3 * a), 40.0, true)
	draw_polyline(pts, Color(GOLD, 0.9 * a), 18.0, true)
	draw_polyline(pts, Color(1, 1, 1, a), 7.0, true)
