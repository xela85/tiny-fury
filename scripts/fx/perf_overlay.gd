extends Label
## Debug only (web, page address ends with #perf): shows the frame time over the last second
## (average / worst, in ms) and the draw calls, to find what makes a phone slow. Never for the child.

var _acc := 0.0
var _frames := 0
var _worst := 0.0
var _last := 0


static func wanted() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.hash")) in ["#perf", "#perf60"]


## Page address ending with #perf60: same display, with the physics at 60 Hz instead of 120.
static func physics_60() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.hash")) == "#perf60"


func _ready() -> void:
	if physics_60():
		Engine.physics_ticks_per_second = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = Vector2(560, 6)
	add_theme_font_size_override(&"font_size", 34)
	add_theme_color_override(&"font_color", Color.WHITE)
	add_theme_color_override(&"font_outline_color", Color.BLACK)
	add_theme_constant_override(&"outline_size", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_last = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	_acc += ms
	_frames += 1
	_worst = maxf(_worst, ms)
	if _acc >= 1000.0:
		var calls := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		text = "%.1f ms (pire %.0f) %d i/s  %d appels" % [_acc / _frames, _worst, _frames, calls]
		_acc = 0.0
		_frames = 0
		_worst = 0.0
