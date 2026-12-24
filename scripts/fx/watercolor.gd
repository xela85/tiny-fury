extends CanvasLayer
## Watercolor post-process (autoload "Watercolor"): paints everything below the HUD with
## paper grain, wobbly pigment edges and soft colour blotches. The HUD (layer 10) and the
## pause menu stay crisp so a child can always read them.

const SHADER := preload("res://scripts/fx/watercolor.gdshader")
const FILTER_LAYER := 9
const TouchControls := preload("res://scripts/ui/touch_controls.gd")

var _rect: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	layer = FILTER_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.name = "Filter"
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func _process(_delta: float) -> void:
	var viewport := get_viewport()
	if viewport == null or _material == null:
		return
	var canvas := viewport.canvas_transform
	_material.set_shader_parameter("lite", TouchControls.active)
	_material.set_shader_parameter("view_size", viewport.get_visible_rect().size)
	_material.set_shader_parameter("world_origin", canvas.origin)
	_material.set_shader_parameter("world_scale", world_scale_of(canvas))


## Light per world: bloom, light shafts, vignette, colour grade.
const MOODS := {
	"jungle": {"bloom": 0.35, "shafts": 0.16, "shaft_color": "#fff3b0", "vignette": 0.25, "grade": "#fff9ee"},
	"volcan": {"bloom": 0.6, "shafts": 0.0, "shaft_color": "#ff9a4a", "vignette": 0.38, "grade": "#fff1e4"},
	"banquise": {"bloom": 0.3, "shafts": 0.1, "shaft_color": "#dff4ff", "vignette": 0.2, "grade": "#f2f8ff"},
	"plage": {"bloom": 0.32, "shafts": 0.14, "shaft_color": "#fff0c0", "vignette": 0.16, "grade": "#fffaf0"},
	"bonbons": {"bloom": 0.42, "shafts": 0.0, "shaft_color": "#ffd0ee", "vignette": 0.16, "grade": "#fff6fb"},
	"jardin": {"bloom": 0.32, "shafts": 0.14, "shaft_color": "#fff6b8", "vignette": 0.2, "grade": "#fffcee"},
	"lune": {"bloom": 0.55, "shafts": 0.0, "shaft_color": "#dfe6ff", "vignette": 0.42, "grade": "#eef1ff"},
	"musique": {"bloom": 0.45, "shafts": 0.08, "shaft_color": "#e6d0ff", "vignette": 0.22, "grade": "#fff6ff"},
	"poney": {"bloom": 0.3, "shafts": 0.14, "shaft_color": "#fff2c0", "vignette": 0.16, "grade": "#fffbee"},
	"horloge": {"bloom": 0.55, "shafts": 0.16, "shaft_color": "#c4d4ff", "vignette": 0.42, "grade": "#fff4e6"},
	"menage": {"bloom": 0.3, "shafts": 0.14, "shaft_color": "#fff0c8", "vignette": 0.2, "grade": "#fffaf0"},
	"cirque": {"bloom": 0.45, "shafts": 0.0, "shaft_color": "#ffe0f0", "vignette": 0.3, "grade": "#fff8f0"},
	"nuages": {"bloom": 0.36, "shafts": 0.12, "shaft_color": "#fff4d8", "vignette": 0.14, "grade": "#fffdf6"},
}
const DEFAULT_MOOD := {"bloom": 0.25, "shafts": 0.0, "shaft_color": "#fff3c0", "vignette": 0.15, "grade": "#ffffff"}


## Pure: the light mood of a world (the default one for menus and unknown worlds).
static func mood_for(world: String) -> Dictionary:
	return MOODS.get(world, DEFAULT_MOOD)


## Lights the picture like this world (level.gd calls it when a level starts).
func set_world(world: String) -> void:
	var mood := mood_for(world)
	_material.set_shader_parameter("bloom", float(mood["bloom"]))
	_material.set_shader_parameter("shafts", float(mood["shafts"]))
	_material.set_shader_parameter("shaft_color", Color(String(mood["shaft_color"])))
	_material.set_shader_parameter("vignette", float(mood["vignette"]))
	_material.set_shader_parameter("grade", Color(String(mood["grade"])))


func set_enabled(on: bool) -> void:
	visible = on


func is_enabled() -> bool:
	return visible


## 0 = off, 1 = full effect.
func set_intensity(value: float) -> void:
	_material.set_shader_parameter("intensity", clamp_intensity(value))


static func clamp_intensity(value: float) -> float:
	return clampf(value, 0.0, 1.0)


## Zoom of a canvas transform (camera zoom), used to keep paint blotches stuck to the world.
static func world_scale_of(canvas: Transform2D) -> float:
	var s := canvas.x.length()
	return s if s > 0.001 else 1.0
