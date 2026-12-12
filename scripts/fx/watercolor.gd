extends CanvasLayer
## Watercolor post-process (autoload "Watercolor"): paints everything below the HUD with
## paper grain, wobbly pigment edges and soft colour blotches. The HUD (layer 10) and the
## pause menu stay crisp so a child can always read them.

const SHADER := preload("res://scripts/fx/watercolor.gdshader")
const FILTER_LAYER := 9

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
	_material.set_shader_parameter("view_size", viewport.get_visible_rect().size)
	_material.set_shader_parameter("world_origin", canvas.origin)
	_material.set_shader_parameter("world_scale", world_scale_of(canvas))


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
