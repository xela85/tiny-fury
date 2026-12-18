extends Node2D
## GROS blast de colère : le rendu de l'écran est déformé par une grande vague
## (blast_warp), éclair blanc bref, rayons de lumière en étoile (pas de cercles)
## et gerbe d'étincelles. Se libère tout seul.

const DURATION := 0.7
const RINGS: Array[Color] = [Color("#ffffff"), Color("#ffd93b"), Color("#ff6fd8"), Color("#3bd1ff")]
const BlastWarp := preload("res://scripts/fx/blast_warp.gd")
const RAYS := 14
const WARP_RADIUS := 760.0
const WARP_STRENGTH := 70.0
const MAX_RADIUS := 900.0
const OUTLINE := Color("#2b1a4a")

var _time := 0.0


## Lance l'onde en `at` (monde) dans `parent`.
static func launch(parent: Node, at: Vector2, flash := true) -> Node2D:
	var w: Node2D = (load("res://scripts/fx/shockwave.gd") as GDScript).new()
	w.name = "Shockwave"
	w.z_index = 55
	parent.add_child(w)
	w.global_position = at
	Fx.sparkle(at, Color("#ffd93b"), 60)
	Fx.sparkle(at, Color("#ff6fd8"), 40)
	BlastWarp.launch(parent, at, WARP_RADIUS, WARP_STRENGTH, 0.7)
	if flash:
		w.call(&"_screen_flash")
	return w


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
		return
	queue_redraw()


## Pure : rayon d'un anneau (sort en freinant).
static func ring_radius(progress: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return MAX_RADIUS * (1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t))


func _draw() -> void:
	# Rayons effilés qui jaillissent du centre (étoile), un cœur lumineux.
	var p := clampf(_time / DURATION, 0.0, 1.0)
	var a := 1.0 - p
	var core := 90.0 * (1.0 - p * p) + 10.0
	draw_circle(Vector2.ZERO, core * 1.6, Color(1, 0.9, 0.5, 0.25 * a))
	draw_circle(Vector2.ZERO, core, Color(1, 1, 1, 0.85 * a))
	for i in RAYS:
		var ang := TAU * i / RAYS + 0.2
		var dir := Vector2(cos(ang), sin(ang))
		var len := ring_radius(minf(p * 1.4, 1.0)) * (0.55 if i % 2 == 0 else 0.9)
		var from := dir * len * 0.25
		var to := dir * len
		var side := dir.orthogonal() * (13.0 * a + 2.0)
		var col: Color = RINGS[i % RINGS.size()]
		draw_colored_polygon(PackedVector2Array([from + side, to, from - side]),
			Color(col, 0.8 * a))


func _screen_flash() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	var rect := ColorRect.new()
	rect.color = Color(1, 1, 1, 0.75)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	add_child(layer)
	var t := rect.create_tween()
	t.tween_property(rect, "color:a", 0.0, 0.25)
