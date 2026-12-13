extends Node2D
## Tide shell: a big pink conch lying on the sand. Two seconds before the sea
## starts to move it glows, hums softly and puffs bubbles, with a little arrow
## showing which way the water will go (up = rising). Wordless: a child learns
## "the shell shines -> the sea moves". Origin on the sand. Drawn in code.

const SHELL := Color("#ffb3c7")
const SHELL_DARK := Color("#d9718e")
const INSIDE := Color("#fff1e0")
const GLOW := Color("#fff27a")

var _tide: Node2D
var _time := 0.0
var _glow := 0.0
var _was_warning := false


func _ready() -> void:
	_tide = get_tree().get_first_node_in_group(&"tide") as Node2D


## Pure: arrow direction for the coming move.
static func arrow_for(rising: bool) -> Vector2:
	return Vector2.UP if rising else Vector2.DOWN


func _process(delta: float) -> void:
	_time += delta
	var warn: bool = _tide != null and bool(_tide.call(&"warning"))
	_glow = move_toward(_glow, 1.0 if warn else 0.0, delta * 3.0)
	if warn and not _was_warning and is_visible_in_tree():
		Fx.sparkle(global_position + Vector2(0, -40), Color("#bdf3ff"), 8)
	_was_warning = warn
	queue_redraw()


func _draw() -> void:
	if _glow > 0.0:
		var pulse := 0.6 + 0.4 * sin(_time * 10.0)
		draw_circle(Vector2(0, -26), 46.0 * (0.8 + 0.2 * pulse), Color(GLOW, 0.35 * _glow))
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(Vector2(cos(a) * 34.0, sin(a) * 30.0 - 4.0))
	pts.append(Vector2(30, 2))
	pts.append(Vector2(-30, 2))
	draw_colored_polygon(pts, SHELL)
	draw_polyline(pts, SHELL_DARK, 3.0, true)
	for k in 5:
		var x := -24.0 + 12.0 * k
		draw_line(Vector2(x * 0.3, -2), Vector2(x, -26 + absf(x) * 0.3), SHELL_DARK, 2.0, true)
	draw_circle(Vector2(0, -2), 8.0, INSIDE)
	if _glow > 0.05 and _tide != null:
		var dir := arrow_for(_tide.call(&"rising_next"))
		var c := Vector2(0, -86) + dir * sin(_time * 6.0) * 4.0
		var col := Color("#3fb6d8", _glow)
		draw_line(c - dir * 16.0, c + dir * 10.0, col, 7.0, true)
		var side := dir.orthogonal() * 12.0
		draw_colored_polygon(PackedVector2Array([c + dir * 20.0, c + dir * 4.0 + side, c + dir * 4.0 - side]), col)
