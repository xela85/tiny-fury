extends Control
## Big menu icon drawn in code, so a child who can't read yet still knows what
## a button does: PLAY (resume), RESTART (circular arrow), HOME (title menu),
## PAUSE (two bars) and PAD_A (the gamepad's green A button).

enum Kind { PLAY, RESTART, HOME, PAUSE, PAD_A }

const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const OUTLINE := Color("#2b1a4a")
const COLORS := {
	Kind.PLAY: Color("#3bd16f"),
	Kind.RESTART: Color("#ffb03b"),
	Kind.HOME: Color("#3b8bff"),
	Kind.PAUSE: Color("#ffd93b"),
	Kind.PAD_A: Color("#3bd16f"),
}

@export var kind := Kind.PLAY:
	set(v):
		kind = v
		queue_redraw()


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_center_pivot)
	_center_pivot()
	if kind == Kind.PAD_A and not Engine.is_editor_hint():
		InputSetup.device_changed.connect(queue_redraw)


func _center_pivot() -> void:
	pivot_offset = size / 2


func _draw() -> void:
	var c := size / 2
	var r := minf(size.x, size.y) / 2 * 0.9
	var color: Color = COLORS[kind]
	match kind:
		Kind.PLAY:
			_outlined_polygon(play_points(c, r), color, r * 0.16)
		Kind.RESTART:
			_draw_restart(c, r, color)
		Kind.HOME:
			_outlined_polygon(home_points(c, r), color, r * 0.16)
			# Door
			var door := Rect2(c + Vector2(-r * 0.2, r * 0.25), Vector2(r * 0.4, r * 0.6))
			draw_rect(door, OUTLINE)
		Kind.PAUSE:
			for dx in [-0.4, 0.4]:
				var bar := Rect2(c + Vector2(dx * r - r * 0.2, -r * 0.75), Vector2(r * 0.4, r * 1.5))
				draw_rect(bar.grow(r * 0.12), OUTLINE)
				draw_rect(bar, color)
		Kind.PAD_A:
			_draw_pad_a(c, r, color)


## Pure: a right-pointing triangle centered on `c`, radius `r`.
static func play_points(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(r * 0.85, 0), c + Vector2(-r * 0.6, r * 0.8),
	])


## Pure: a little house (roof + walls) centered on `c`, radius `r`.
static func home_points(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(0, -r * 0.9), c + Vector2(r * 0.95, -r * 0.05), c + Vector2(r * 0.65, -r * 0.05),
		c + Vector2(r * 0.65, r * 0.85), c + Vector2(-r * 0.65, r * 0.85),
		c + Vector2(-r * 0.65, -r * 0.05), c + Vector2(-r * 0.95, -r * 0.05),
	])


func _outlined_polygon(points: PackedVector2Array, color: Color, width: float) -> void:
	draw_colored_polygon(points, color)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, OUTLINE, width, true)


func _draw_restart(c: Vector2, r: float, color: Color) -> void:
	var radius := r * 0.6
	var start := deg_to_rad(-30.0)
	var end := deg_to_rad(250.0)
	draw_arc(c, radius, start, end, 32, OUTLINE, r * 0.42, true)
	# Arrow head at the end of the arc, pointing on clockwise (angles grow
	# clockwise on screen).
	var tip := c + Vector2.from_angle(end) * radius
	var tangent := Vector2.from_angle(end + PI / 2)
	var normal := Vector2.from_angle(end)
	var head := PackedVector2Array([
		tip + tangent * r * 0.5, tip + normal * r * 0.42, tip - normal * r * 0.42,
	])
	var closed := head.duplicate()
	closed.append(head[0])
	draw_colored_polygon(head, OUTLINE)
	draw_polyline(closed, OUTLINE, r * 0.18, true)
	draw_arc(c, radius, start, end, 32, color, r * 0.24, true)
	draw_colored_polygon(head, color)


func _draw_pad_a(c: Vector2, r: float, color: Color) -> void:
	if ButtonGlyph.draw_key(self, "A", c, r, color):
		return
	draw_circle(c + Vector2(0, r * 0.1), r, OUTLINE.lerp(Color.BLACK, 0.3))
	draw_circle(c, r, OUTLINE)
	draw_circle(c, r * 0.84, color)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.35))
	var font := get_theme_default_font()
	var font_size := int(r * 1.3)
	var text_size := font.get_string_size("A", HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var pos := c + Vector2(-text_size.x / 2, font.get_ascent(font_size) / 2 - r * 0.08)
	draw_string_outline(font, pos, "A", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(r * 0.2), OUTLINE)
	draw_string(font, pos, "A", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
