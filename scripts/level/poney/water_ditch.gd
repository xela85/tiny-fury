extends Node2D
## Water jump (Pony world): a little stream in a shallow dip of the meadow.
## Jump it! If the pony lands in it: a big happy SPLASH (nothing lost), and
## she hops out (the dip is one step deep). Origin at the left edge of the
## dip, on its floor; the water fills `width` px up to `depth` px.

const Cull := preload("res://scripts/fx/cull.gd")
@export var width := 192.0
@export var depth := 52.0

const PICTURE := preload("res://assets/ai/plein_air/water.png")
const WATER := Color(1, 1, 1, 0.85)
const WATER_LIGHT := Color(0.8, 0.94, 1.0, 0.9)
const SPLASH := Color("#bfe6ff")

var _time := 0.0
var _was_in := false


func _ready() -> void:
	z_index = 1 # over her hooves: she wades in it
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## Pure: is a point (feet) in the water (local x in [0, width], below surface)?
static func in_water(local_feet: Vector2, w: float, d: float) -> bool:
	return local_feet.x >= 0.0 and local_feet.x <= w and local_feet.y >= -d


func _physics_process(delta: float) -> void:
	_time += delta
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		var feet := to_local(player.global_position + Vector2(0, 60))
		var inside := in_water(feet, width, depth)
		if inside and not _was_in:
			var at := global_position + Vector2(feet.x, -depth)
			Fx.sparkle(at, SPLASH, 30)
			Fx.confetti(at, 12)
			var sfx := get_node_or_null(^"/root/Sfx")
			if sfx != null and sfx.has_method(&"play"):
				sfx.call(&"play", "splash")
		_was_in = inside
	if Cull.on_screen(self, width + 320.0):
		queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	var steps := 12
	for i in steps + 1:
		var x := width * i / steps
		pts.append(Vector2(x, -depth + 3.0 * sin(_time * 3.0 + x * 0.05)))
	pts.append(Vector2(width, 0))
	pts.append(Vector2(0, 0))
	var uvs := PackedVector2Array()
	for p in pts:
		# The painted ripples flow along.
		uvs.append(Vector2((p.x + _time * 24.0) / 256.0, (p.y + depth) / 64.0 * 0.95))
	draw_colored_polygon(pts, WATER, uvs, PICTURE)
	for i in 3:
		var x := fposmod(_time * 40.0 + i * width / 3.0, width - 30.0) + 6.0
		draw_line(Vector2(x, -depth + 12.0), Vector2(x + 22.0, -depth + 12.0), WATER_LIGHT, 3.0)
