extends RefCounted
## Draws a key cap for a button prompt when the player uses the keyboard:
## green space bar for jump ("A"), blue J key for the power ("X"), arrow key
## for "down". Callers draw their usual pad button when `draw_key` is false.

const InputSetupScript := preload("res://scripts/autoload/input_setup.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const OUTLINE := Color("#2b1d3a")
const SHADE := Color(0, 0, 0, 0.35)


## Pure: what the key cap shows for a pad button name.
static func key_for(button: String) -> String:
	match button:
		"A":
			return "space"
		"X":
			return "J"
		"down":
			return "down"
		"B":
			return "K"
		"Y":
			return "R"
		"LB":
			return "L"
	return button


## Pure: size of the key cap for a prompt of radius `r` (space bar is wide).
static func cap_size(key: String, r: float) -> Vector2:
	return Vector2(r * 3.4, r * 1.5) if key == "space" else Vector2(r * 1.8, r * 1.8)


## Draws the key cap on `ci` centred on `c` if the keyboard is in use.
## Returns false (and draws nothing) when the gamepad is in use.
static func draw_key(ci: CanvasItem, button: String, c: Vector2, r: float, fill: Color, alpha := 1.0) -> bool:
	if TouchControls.active:
		return TouchControls.draw_prompt(ci, button, c, r, fill, alpha)
	if not InputSetupScript.using_keyboard:
		return false
	var key := key_for(button)
	var size := cap_size(key, r)
	var rect := Rect2(c - size / 2, size)
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(int(r * 0.35))
	box.anti_aliasing = true
	box.bg_color = Color(SHADE, SHADE.a * alpha)
	ci.draw_style_box(box, rect.grow(r * 0.12).grow_side(SIDE_BOTTOM, r * 0.18))
	box.bg_color = Color(fill, alpha)
	box.border_color = Color(OUTLINE, alpha)
	box.set_border_width_all(maxi(2, int(r * 0.12)))
	ci.draw_style_box(box, rect)
	var ink := Color(1, 1, 1, alpha)
	match key:
		"space":
			# The usual space-bar sign: an open box.
			var w := size.x * 0.28
			var h := size.y * 0.22
			var y := c.y + h * 0.6
			ci.draw_polyline(PackedVector2Array([c + Vector2(-w, -h), Vector2(c.x - w, y),
					Vector2(c.x + w, y), c + Vector2(w, -h)]), ink, maxf(3.0, r * 0.16), true)
		"down":
			var s := r * 0.45
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.5),
					c + Vector2(s, -s * 0.5), c + Vector2(0, s * 0.7)]), ink)
		_:
			var font := ThemeDB.fallback_font
			var font_size := int(r * 1.3)
			var text_size := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var pos := c + Vector2(-text_size.x / 2, font.get_ascent(font_size) / 2 - r * 0.08)
			ci.draw_string(font, pos, key, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	return true
