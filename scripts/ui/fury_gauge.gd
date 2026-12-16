extends Control
## Fury gauge drawn in code: a fat rounded bar that fills orange -> red,
## flashes when full (with the rage button B / K next to it) and pulses while super furious.

const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const HintSign := preload("res://scripts/level/hint_sign.gd")

const BG := Color(0.17, 0.1, 0.29, 0.92)
## Light halo around the bar: readable on dark skies too (Lune, quality round 3).
const HALO := Color(1.0, 0.97, 0.9, 0.85)
const OUTLINE := Color("#2b1a4a")
const FILL_LOW := Color("#ffb13b")
const FILL_HIGH := Color("#ff3b3b")
const FLASH := Color("#fff27a")
const FLASH_PERIOD := 0.3
## "Not yet!" wobble when RAGE is pressed with a non-full meter.
const WOBBLE_AMPLITUDE := 10.0
const WOBBLE_TIME := 0.35
const WOBBLE_SHAKES := 3.0

var ratio := 0.0:
	set(v):
		ratio = clampf(v, 0.0, 1.0)
		queue_redraw()
var full := false
var super_active := false
var _time := 0.0
var _wobble_left := 0.0


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(360, 48)


func _process(delta: float) -> void:
	_time += delta
	if _wobble_left > 0.0:
		_wobble_left = maxf(_wobble_left - delta, 0.0)
		queue_redraw()
	elif full or super_active:
		queue_redraw()


## Small sideways shake: "not full yet". Restarts if already wobbling.
func wobble() -> void:
	_wobble_left = WOBBLE_TIME
	queue_redraw()


func is_wobbling() -> bool:
	return _wobble_left > 0.0


## Pure: horizontal wobble offset with `left` seconds remaining (decays to 0).
static func wobble_offset(left: float) -> float:
	if left <= 0.0:
		return 0.0
	var t := 1.0 - left / WOBBLE_TIME
	return sin(t * TAU * WOBBLE_SHAKES) * WOBBLE_AMPLITUDE * (left / WOBBLE_TIME)


## Pure: is the "full" flash lit at `time`? Blinks every FLASH_PERIOD.
static func flash_on(is_full: bool, time: float) -> bool:
	return is_full and int(time / FLASH_PERIOD) % 2 == 0


## Pure: bar fill colour for a ratio.
static func fill_color(fill_ratio: float) -> Color:
	return FILL_LOW.lerp(FILL_HIGH, clampf(fill_ratio, 0.0, 1.0))


func _draw() -> void:
	draw_set_transform(Vector2(wobble_offset(_wobble_left), 0.0))
	var rect := Rect2(Vector2.ZERO, size)
	var radius := size.y / 2
	var halo := StyleBoxFlat.new()
	halo.bg_color = HALO
	halo.set_corner_radius_all(int(radius + 3))
	draw_style_box(halo, rect.grow(3))
	var bg := StyleBoxFlat.new()
	bg.bg_color = BG
	bg.set_corner_radius_all(int(radius))
	bg.border_color = OUTLINE
	bg.set_border_width_all(5)
	draw_style_box(bg, rect)
	if ratio <= 0.0:
		return
	var inner := rect.grow(-7)
	inner.size.x = maxf(inner.size.x * ratio, inner.size.y)
	var fill := StyleBoxFlat.new()
	fill.set_corner_radius_all(int(inner.size.y / 2))
	fill.bg_color = fill_color(ratio)
	if flash_on(full, _time):
		fill.bg_color = FLASH
	elif super_active:
		fill.bg_color = FILL_HIGH.lightened(0.3 * (0.5 + 0.5 * sin(_time * 12.0)))
	draw_style_box(fill, inner)
	# Shine on top of the bar.
	draw_rect(Rect2(inner.position + Vector2(inner.size.y / 2, 4),
			Vector2(maxf(inner.size.x - inner.size.y, 0.0), 6)), Color(1, 1, 1, 0.35))
	_draw_rage_button(rect)


## When the gauge is full: the rage button (B pad / K key) pulses at its end,
## the wordless "press this now".
func _draw_rage_button(rect: Rect2) -> void:
	if not full or super_active:
		return
	var c := Vector2(rect.end.x + 34.0, rect.get_center().y)
	var r := 20.0 * (1.0 + 0.12 * sin(_time * 10.0))
	var colour := HintSign.button_color("B")
	if ButtonGlyph.draw_key(self, "B", c, r, colour):
		return
	draw_circle(c, r + 4.0, OUTLINE)
	draw_circle(c, r, colour)
	draw_string(ThemeDB.fallback_font, c + Vector2(-r * 0.4, r * 0.4), "B",
			HORIZONTAL_ALIGNMENT_CENTER, r * 0.8, int(r * 1.2), Color.WHITE)
