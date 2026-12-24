@tool
extends StaticBody2D
## Solid steps of the flat, made of piled-up things: "book", "plate", "towel"
## (bars) or "cube" (toy blocks). Origin: middle of the bottom (on the floor).
## Drawn once.

const Painted := preload("res://scripts/fx/painted_bar.gd")
const TILE := 64.0
const PICTURES := {
	"book": [preload("res://assets/ai/menage/house_book1.png"), preload("res://assets/ai/menage/house_book2.png"),
			preload("res://assets/ai/menage/house_book3.png"), preload("res://assets/ai/menage/house_book4.png")],
	"plate": [preload("res://assets/ai/menage/house_plate1.png"), preload("res://assets/ai/menage/house_plate2.png"),
			preload("res://assets/ai/menage/house_plate1.png"), preload("res://assets/ai/menage/house_plate3.png")],
	"towel": [preload("res://assets/ai/menage/house_towel1.png"), preload("res://assets/ai/menage/house_towel2.png"),
			preload("res://assets/ai/menage/house_towel3.png")],
	"cube": [preload("res://assets/ai/menage/house_cube1.png"), preload("res://assets/ai/menage/house_cube2.png"),
			preload("res://assets/ai/menage/house_cube3.png"), preload("res://assets/ai/menage/house_cube4.png"),
			preload("res://assets/ai/menage/house_cube5.png")],
}
## Height of one bar of each pile (px).
const BAR := {"book": 42.67, "plate": 32.0, "towel": 42.67, "cube": 64.0}

@export var kind := "book"
## Size in tiles.
@export var tiles := Vector2i(3, 2)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(tiles) * TILE
	var c := CollisionShape2D.new()
	c.shape = shape
	c.position = Vector2(0, -tiles.y * TILE / 2.0)
	add_child(c)


func _draw() -> void:
	var w := tiles.x * TILE
	var h := tiles.y * TILE
	var pics: Array = PICTURES[kind]
	var rows := maxi(1, roundi(h / float(BAR[kind])))
	var rh := h / rows
	var start := int(absf(position.x) / TILE)
	for r in rows:
		var y := -(r + 1) * rh
		if kind == "cube":
			for c in tiles.x:
				draw_texture_rect(pics[(start + r * 2 + c) % pics.size()], Rect2(-w / 2.0 + c * TILE, y, TILE, TILE), false)
			continue
		# The pile is a bit crooked, except the top one: it is what she stands on.
		var crook := 0.0 if r == rows - 1 else 7.0 * sin(r * 2.3 + start)
		Painted.bar(self, pics[(start + r) % pics.size()], Rect2(-w / 2.0 + crook, y, w, rh + 2.0))
