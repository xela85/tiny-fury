extends Node2D
## Candy-world decor drawn in code (Pays des Bonbons): giant lollipops,
## candy canes, cupcakes and gumdrops standing behind the path. One big
## prop per act tells the child where she is. Origin at its foot. No collision.

const Art := preload("res://scripts/fx/prop_art.gd")
@export_enum("lollipop", "cane", "cupcake", "gumdrop") var kind := "lollipop":
	set(value):
		kind = value
		queue_redraw()
@export var size := 1.0:
	set(value):
		size = value
		queue_redraw()

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if kind == "lollipop":
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	match kind:
		"lollipop":
			_lollipop()
		"cane":
			_cane()
		"cupcake":
			_cupcake()
		"gumdrop":
			_gumdrop()


func _lollipop() -> void:
	Art.stand(self, "lollipop", 460, size, Vector2.ZERO, Vector2(0.5, 1.0), sin(_time * 1.5) * 0.03)


func _cane() -> void:
	Art.stand(self, "cane", 420, size, Vector2.ZERO, Vector2(0.14, 1.0))


func _cupcake() -> void:
	Art.stand(self, "cupcake", 455, size)


func _gumdrop() -> void:
	Art.stand(self, "gumdrop", 165, size)
