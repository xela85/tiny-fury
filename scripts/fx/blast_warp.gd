extends CanvasLayer
## Blast : une vague qui déforme le rendu à l'écran autour d'un point du monde.
## Un seul ColorRect plein écran avec UNE lecture d'écran, vivant moins d'une
## seconde. Calque 8 : sous le filtre aquarelle (9) et le HUD (10).

const LAYER := 8
const SHADER := preload("res://scripts/fx/blast_warp.gdshader")

var _world_pos := Vector2.ZERO
var _max_radius := 300.0
var _strength := 30.0
var _duration := 0.5
var _time := 0.0
var _mat: ShaderMaterial


## Lance le blast en `at` (monde). `max_radius` en px écran.
static func launch(parent: Node, at: Vector2, max_radius: float, strength: float,
		duration: float) -> CanvasLayer:
	var w: CanvasLayer = (load("res://scripts/fx/blast_warp.gd") as GDScript).new()
	w.name = "BlastWarp"
	w._world_pos = at
	w._max_radius = max_radius
	w._strength = strength
	w._duration = duration
	parent.add_child(w)
	return w


## Pure : rayon du front à `progress` (sort vite puis freine).
static func front_radius(progress: float, max_radius: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return max_radius * (1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t))


## Pure : intensité restante (1 → 0).
static func fade_at(progress: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return (1.0 - t) * (1.0 - t)


func _ready() -> void:
	layer = LAYER
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	rect.material = _mat
	add_child(rect)
	_update()


func _process(delta: float) -> void:
	_time += delta
	if _time >= _duration:
		queue_free()
		return
	_update()


func _update() -> void:
	var p := _time / _duration
	var vp := get_viewport()
	var screen := vp.get_canvas_transform() * _world_pos
	# Les coordonnées du shader sont en pixels de la fenêtre.
	var win := Vector2(DisplayServer.window_get_size())
	var vs := vp.get_visible_rect().size
	if vs.x > 0.0:
		screen *= win / vs
	var k := win.x / maxf(vs.x, 1.0)
	_mat.set_shader_parameter("center", screen)
	_mat.set_shader_parameter("radius", front_radius(p, _max_radius) * k)
	_mat.set_shader_parameter("width", (40.0 + 60.0 * p) * k)
	_mat.set_shader_parameter("strength", _strength * k)
	_mat.set_shader_parameter("fade", fade_at(p))
