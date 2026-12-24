extends Node2D
## Soapy water at the bottom of a pit (flat world): blue water under a thick
## row of foam that breathes. Drawn once, only the node bobs. Purely visual:
## a fall still puts her back on the last flag. Origin: top left of the pit.

const Cull := preload("res://scripts/fx/cull.gd")

@export var size := Vector2(640, 140)

var _time := 0.0
var _base := Vector2.ZERO


func _ready() -> void:
	_base = position
	_time = position.x * 0.01


func _process(delta: float) -> void:
	_time += delta
	if Cull.on_screen(self, size.x + 200.0):
		position.y = _base.y + 5.0 * sin(_time * 1.6)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, size.y + 60.0), Color("#5fb9dd"))
	draw_rect(Rect2(0, 34, size.x, size.y + 26.0), Color("#3f97c4"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x)
	var foam: Array[Vector3] = []
	var x := 0.0
	while x < size.x:
		foam.append(Vector3(x, rng.randf_range(-6, 10), rng.randf_range(20, 36)))
		x += rng.randf_range(30, 46)
	for f in foam:
		draw_circle(Vector2(f.x, f.y), f.z + 3.0, Color("#7fc2e0"))
	for f in foam:
		draw_circle(Vector2(f.x, f.y), f.z, Color("#e6f7ff"))
	for f in foam:
		draw_circle(Vector2(f.x - f.z * 0.25, f.y - f.z * 0.25), f.z * 0.5, Color.WHITE)
