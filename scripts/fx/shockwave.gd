extends Node2D
## Onde de choc de colère : anneaux colorés qui s'élargissent d'un coup, éclair
## blanc plein écran très bref (simple ColorRect alpha, pas de lecture d'écran)
## et gerbe d'étincelles. Se libère tout seul.

const DURATION := 0.7
const RINGS: Array[Color] = [Color("#ffffff"), Color("#ffd93b"), Color("#ff6fd8"), Color("#3bd1ff")]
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
	for i in RINGS.size():
		var p := (_time - i * 0.07) / (DURATION - 0.3)
		if p <= 0.0 or p >= 1.0:
			continue
		var r := ring_radius(p)
		var a := 1.0 - p
		var w := 26.0 * (1.0 - p) + 4.0
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(OUTLINE, a * 0.7), w + 8.0, true)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(RINGS[i], a), w, true)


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
