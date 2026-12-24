extends Node2D
## Twinkling lights, one set per world (fireflies in the jungle, embers over the lava,
## star dust on the moon, a garland of bulbs at the circus...). Soft additive halos
## (radial gradient: no hard edge), anchored in the world and recycled around the camera,
## so they work in every level without knowing its layout. ~30 draw calls, one node.
## Level.gd adds it from the scene file name (`AmbientLights.add_to`).

const GLOW_SIZE := 128

## Per world: n lights, colours, size (px, min/max), flicker speed (Hz-ish), drift (px/s),
## band = share of the screen height they live in (top, bottom), `mode`:
## "float" (wander), "rise" (embers), "fall", "twinkle" (still, stars), "beat" (music),
## "garland" (bulbs along the top).
const PRESETS := {
	"jungle": {"n": 26, "colors": ["#d9ff6e", "#ffe97a"], "size": [44.0, 96.0], "speed": 0.7, "drift": 26.0, "band": [0.1, 0.68], "mode": "float", "alpha": 0.85},
	"volcan": {"n": 30, "colors": ["#ff8a2b", "#ffc04a", "#ff5a2a"], "size": [26.0, 70.0], "speed": 1.6, "drift": 70.0, "band": [0.0, 1.0], "mode": "rise", "alpha": 0.9},
	"banquise": {"n": 30, "colors": ["#e6f6ff", "#bfe8ff", "#d9d4ff"], "size": [24.0, 60.0], "speed": 1.2, "drift": 22.0, "band": [0.0, 1.0], "mode": "fall", "alpha": 0.85},
	"plage": {"n": 22, "colors": ["#fff2b0", "#ffffff", "#ffd9a0"], "size": [40.0, 90.0], "speed": 0.9, "drift": 14.0, "band": [0.0, 0.7], "mode": "twinkle", "alpha": 0.7},
	"bonbons": {"n": 28, "colors": ["#ff9ad5", "#ffe36e", "#9bffd5", "#b9a0ff"], "size": [36.0, 84.0], "speed": 1.0, "drift": 20.0, "band": [0.0, 1.0], "mode": "float", "alpha": 0.8},
	"jardin": {"n": 26, "colors": ["#fff59a", "#d6ff8a", "#ffd0f0"], "size": [40.0, 90.0], "speed": 0.6, "drift": 24.0, "band": [0.1, 0.68], "mode": "float", "alpha": 0.85},
	"lune": {"n": 40, "colors": ["#e4ecff", "#ffffff", "#cfd8ff"], "size": [18.0, 54.0], "speed": 1.4, "drift": 0.0, "band": [0.0, 0.8], "mode": "twinkle", "alpha": 0.95},
	"musique": {"n": 24, "colors": ["#ff5b6e", "#ffa13b", "#ffd93b", "#5fd36a", "#4fb3ff", "#9b7bff"], "size": [50.0, 110.0], "speed": 1.0, "drift": 18.0, "band": [0.0, 1.0], "mode": "beat", "alpha": 0.8},
	"poney": {"n": 24, "colors": ["#ffe9a0", "#fff7d0", "#ffd27a"], "size": [30.0, 74.0], "speed": 0.8, "drift": 20.0, "band": [0.1, 0.68], "mode": "float", "alpha": 0.8},
	"horloge": {"n": 26, "colors": ["#ffe3a0", "#ffd27a", "#fff2cf"], "size": [24.0, 60.0], "speed": 0.5, "drift": 14.0, "band": [0.0, 1.0], "mode": "float", "alpha": 0.7},
	"menage": {"n": 26, "colors": ["#fff6d8", "#ffffff", "#d8f6ff"], "size": [16.0, 40.0], "speed": 0.5, "drift": 22.0, "band": [0.0, 0.9], "mode": "float", "alpha": 0.6},
	"cirque": {"n": 0, "colors": ["#ff5b6e", "#ffd93b", "#4fb3ff", "#5fd36a", "#ff7ad9"], "size": [70.0, 70.0], "speed": 1.0, "drift": 0.0, "band": [0.0, 1.0], "mode": "garland", "alpha": 0.95},
	"nuages": {"n": 28, "colors": ["#fff2b8", "#ffffff", "#ffd9ec"], "size": [30.0, 80.0], "speed": 1.1, "drift": 16.0, "band": [0.0, 1.0], "mode": "twinkle", "alpha": 0.85},
}
const GARLAND_SPACING := 150.0
const GARLAND_SAG := 46.0

static var _glow_tex: Texture2D

var world := ""
var _preset := {}
var _lights: Array = []
var _clock := 0.0
var _view := Vector2(1920, 1080)
var _cam := Vector2.ZERO


## Pure: the world name from a level scene path ("res://scenes/levels/volcan_2_1.tscn" -> "volcan").
static func world_of(scene_path: String) -> String:
	return scene_path.get_file().get_basename().split("_")[0]


## Pure: soft twinkle 0..1 that never goes fully dark (a lantern, not a strobe).
static func flicker(t: float, phase: float, speed: float) -> float:
	var a := 0.5 + 0.5 * sin(t * speed * TAU * 0.5 + phase * TAU)
	var b := 0.5 + 0.5 * sin(t * speed * TAU * 1.37 + phase * 17.0)
	return clampf(0.25 + 0.5 * a + 0.25 * b, 0.0, 1.0)


## Pure: wraps `x` into [lo, lo + span): a light leaving the view comes back on the other side.
static func wrap_into(x: float, lo: float, span: float) -> float:
	return lo + fposmod(x - lo, span)


## Pure: height (px, positive = down) of bulb `i` of the garland: it sags between poles.
static func garland_sag(i: int, sag := GARLAND_SAG) -> float:
	var u := float(posmod(i, 4)) / 4.0
	return sag * 4.0 * u * (1.0 - u)


static func glow_texture() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = GLOW_SIZE
		t.height = GLOW_SIZE
		_glow_tex = t
	return _glow_tex


## Adds the lights of the level's world; returns null for worlds without a preset.
static func add_to(level: Node) -> Node2D:
	var w := world_of(level.scene_file_path)
	if not PRESETS.has(w):
		return null
	var node: Node2D = (load("res://scripts/fx/ambient_lights.gd") as GDScript).new()
	node.world = w
	node.name = "AmbientLights"
	level.add_child(node)
	return node


func _ready() -> void:
	_preset = PRESETS.get(world, {})
	if _preset.is_empty():
		return
	z_index = 4
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(world)
	var sizes: Array = _preset["size"]
	var band: Array = _preset["band"]
	for i in int(_preset["n"]):
		_lights.append({
			"u": rng.randf(), "v": lerpf(band[0], band[1], rng.randf()),
			"size": rng.randf_range(sizes[0], sizes[1]), "phase": rng.randf(),
			"speed": rng.randf_range(0.6, 1.4), "color": Color(_preset["colors"][rng.randi() % _preset["colors"].size()]),
			"wob": rng.randf_range(0.5, 1.5),
		})


func _process(delta: float) -> void:
	if _preset.is_empty():
		return
	_clock += delta
	var vp := get_viewport()
	var zoom := vp.get_canvas_transform().x.length()
	_view = vp.get_visible_rect().size / maxf(zoom, 0.01)
	_cam = -vp.get_canvas_transform().origin / maxf(zoom, 0.01)
	queue_redraw()


func _draw() -> void:
	if _preset.is_empty():
		return
	var tex := glow_texture()
	var drift: float = _preset["drift"]
	var mode: String = _preset["mode"]
	var alpha: float = _preset["alpha"]
	if mode == "garland":
		_draw_garland(tex, alpha)
		return
	var beat := 0.0
	if mode == "beat":
		beat = beat_pulse(_clock)
	for l in _lights:
		# World-anchored position, recycled inside the view (+ a margin so nothing pops).
		var bx: float = float(l["u"]) * 4096.0
		var by: float = _cam.y + float(l["v"]) * _view.y
		var t := _clock * float(l["speed"])
		var x := bx + sin(t * 0.6 * float(l["wob"]) + float(l["phase"]) * 9.0) * drift * 2.0
		var y := by
		match mode:
			"rise": y = _cam.y + wrap_into(by - _cam.y - t * drift, -60.0, _view.y + 120.0)
			"fall": y = _cam.y + wrap_into(by - _cam.y + t * drift, -60.0, _view.y + 120.0)
			"float": y += cos(t * 0.5 * float(l["wob"]) + float(l["phase"]) * 7.0) * drift * 1.5
		x = wrap_into(x, _cam.x - 80.0, _view.x + 160.0)
		var f := flicker(_clock, float(l["phase"]), float(_preset["speed"]) * float(l["speed"]))
		var s: float = l["size"] * (0.75 + 0.35 * f)
		if mode == "beat":
			s *= 1.0 + 0.5 * beat
			f = clampf(f + 0.4 * beat, 0.0, 1.0)
		var c: Color = l["color"]
		c.a = alpha * f
		draw_texture_rect(tex, Rect2(Vector2(x, y) - Vector2(s, s) * 0.5 * 2.0, Vector2(s, s) * 2.0), false, c)


func beat_pulse(t: float) -> float:
	return exp(-fposmod(t, 60.0 / 108.0) / (60.0 / 108.0) * 6.0)


## Circus: a garland of coloured bulbs strung along the top of the screen, blinking in a chase.
func _draw_garland(tex: Texture2D, alpha: float) -> void:
	var colors: Array = _preset["colors"]
	var first := int(floor((_cam.x - 100.0) / GARLAND_SPACING))
	var count := int(_view.x / GARLAND_SPACING) + 3
	for k in count:
		var i := first + k
		var pos := Vector2(i * GARLAND_SPACING, _cam.y + 34.0 + garland_sag(i))
		var chase := 0.5 + 0.5 * sin(_clock * 4.0 - float(i) * 0.9)
		var f := 0.35 + 0.65 * chase
		var c := Color(colors[posmod(i, colors.size())])
		c.a = alpha * f
		var s := 78.0 * (0.8 + 0.3 * f)
		draw_texture_rect(tex, Rect2(pos - Vector2(s, s) * 0.5 * 2.0 * 0.5, Vector2(s, s)), false, c)
		# A tiny hot core so the bulb itself reads.
		draw_texture_rect(tex, Rect2(pos - Vector2(9, 9), Vector2(18, 18)), false, Color(1, 1, 1, f))
