extends CanvasLayer
## Screen effect while time rewinds (time_rewind.gd): a violet veil with lines
## running up, and a big clock at the top of the screen whose hands spin
## backwards, with a "<<" sign. Fades in and out. Wordless.

const VeilShader := preload("res://scripts/level/horloge/rewind_overlay.gdshader")
const FADE := 6.0
const INK := Color("#2b1d3a")
const GOLD := Color("#ffd24a")

## Rewind speed (1, 2... 0 = the past ran out): spins the clock faster.
var speed := 1.0
var amount := 0.0
var _on := false
var _t := 0.0
var _veil: ColorRect
var _clock: Control
## Frames left drawing the (invisible) veil at level start, so WebGL compiles
## its shader then and not on the first rewind (that was a hitch).
var _warmup := 3


func _ready() -> void:
	layer = 40
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = VeilShader
	_veil.material = mat
	add_child(_veil)
	_clock = Control.new()
	_clock.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.draw.connect(_draw_clock)
	add_child(_clock)
	visible = true


func set_on(on: bool) -> void:
	_on = on
	if on:
		visible = true
		speed = 1.0


func _process(delta: float) -> void:
	if _warmup > 0:
		_warmup -= 1
		(_veil.material as ShaderMaterial).set_shader_parameter(&"amount", 0.0)
		if _warmup > 0 or _on:
			return
	amount = move_toward(amount, 1.0 if _on else 0.0, delta * FADE)
	if amount <= 0.0 and not _on:
		visible = false
		return
	_t += delta * speed
	(_veil.material as ShaderMaterial).set_shader_parameter(&"amount", amount)
	(_veil.material as ShaderMaterial).set_shader_parameter(&"t", _t)
	_clock.queue_redraw()


## Pure: angle of the big hand after `t` s of rewind (anticlockwise).
static func hand_angle(t: float) -> float:
	return -t * TAU * 0.75


func _draw_clock() -> void:
	var size := _clock.size
	var c := Vector2(size.x / 2.0, 120.0)
	var a := amount
	var r := 70.0
	_clock.draw_circle(c, r + 8.0, Color(INK, 0.8 * a))
	_clock.draw_circle(c, r, Color(1, 0.97, 0.88, 0.9 * a))
	for i in 12:
		var ang := i * TAU / 12.0
		var d := Vector2(cos(ang), sin(ang))
		_clock.draw_line(c + d * (r - 14.0), c + d * (r - 4.0), Color(INK, a), 4.0 if i % 3 == 0 else 2.0, true)
	var big := hand_angle(_t) - PI / 2.0
	var small := hand_angle(_t) / 12.0 - PI / 2.0
	_clock.draw_line(c, c + Vector2(cos(small), sin(small)) * r * 0.5, Color(INK, a), 7.0, true)
	_clock.draw_line(c, c + Vector2(cos(big), sin(big)) * r * 0.8, Color(INK, a), 4.0, true)
	_clock.draw_circle(c, 7.0, Color(GOLD, a))
	# "<<": two arrows pointing back, left of the clock.
	for k in 2:
		var x := c.x - r - 40.0 - k * 46.0
		var pts := PackedVector2Array([Vector2(x, c.y), Vector2(x + 40, c.y - 34), Vector2(x + 40, c.y + 34)])
		_clock.draw_colored_polygon(pts, Color(GOLD, a * (0.9 - 0.3 * k)))
		_clock.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(INK, a), 4.0, true)
