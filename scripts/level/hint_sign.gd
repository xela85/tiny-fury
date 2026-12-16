@tool
extends Node2D
## Wordless hint sign: a little wooden board with a gamepad button (A, X, or
## "down" for the stick) and an arrow, so a child who can't read knows what
## to try here. Origin at the foot of the post. Drawn in code.

## "A" (jump, green), "X" (power, blue) or "down" (stick down).
@export var button := "A":
	set(v):
		button = v
		queue_redraw()
## Direction drawn next to the button ("right", "up", "upright" or "").
@export var arrow := "right":
	set(v):
		arrow = v
		queue_redraw()

const WOOD := Color("#b07a44")
const WOOD_DARK := Color("#5e3a1c")
const BOARD := Rect2(-70, -150, 140, 86)
const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")


func _ready() -> void:
	if not Engine.is_editor_hint():
		InputSetup.device_changed.connect(queue_redraw)


## Pure: fill colour of a button glyph (Xbox colours, kind and bright).
static func button_color(b: String) -> Color:
	match b:
		"A":
			return Color("#3fbf4f")
		"X":
			return Color("#3f8fe8")
		"B":
			return Color("#e8503f")
	return Color("#9a9a9a")


## Pure: unit vector for an arrow name (zero when none).
static func arrow_vector(a: String) -> Vector2:
	match a:
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
		"upright":
			return Vector2(1, -1).normalized()
		"down":
			return Vector2.DOWN
	return Vector2.ZERO


func _draw() -> void:
	draw_rect(Rect2(-7, -70, 14, 70), WOOD_DARK)
	draw_rect(Rect2(-4, -70, 8, 70), WOOD)
	draw_rect(BOARD.grow(4), WOOD_DARK)
	draw_rect(BOARD, WOOD)
	var centre := BOARD.get_center() + Vector2(-26, 0)
	if not ButtonGlyph.draw_key(self, button, centre, 17.0, button_color(button)):
		draw_circle(centre, 28.0, WOOD_DARK)
		draw_circle(centre, 24.0, button_color(button))
		var font := ThemeDB.fallback_font
		var glyph := "v" if button == "down" else button
		draw_string(font, centre + Vector2(-10, 11), glyph, HORIZONTAL_ALIGNMENT_CENTER, 20, 32, Color.WHITE)
	var dir := arrow_vector(arrow)
	if dir != Vector2.ZERO:
		var from := BOARD.get_center() + Vector2(30, 0) - dir * 18.0
		var to := from + dir * 36.0
		var side := dir.orthogonal() * 12.0
		draw_line(from, to - dir * 8.0, WOOD_DARK, 8.0, true)
		draw_colored_polygon(PackedVector2Array([to, to - dir * 16.0 + side, to - dir * 16.0 - side]), WOOD_DARK)
