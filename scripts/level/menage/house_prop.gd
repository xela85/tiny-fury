extends Node2D
## Giant household things standing behind the path (she is tiny in this flat):
## broom, bucket, spray, mug, duck... Origin: middle of the bottom. Drawn once.

const PICTURES := {
	"broom": preload("res://assets/ai/menage/prop_broom.png"), "bucket": preload("res://assets/ai/menage/prop_bucket.png"),
	"spray": preload("res://assets/ai/menage/prop_spray.png"), "books": preload("res://assets/ai/menage/prop_books.png"),
	"mug": preload("res://assets/ai/menage/prop_mug.png"), "plates": preload("res://assets/ai/menage/prop_plates.png"),
	"duck": preload("res://assets/ai/menage/prop_duck.png"), "toothbrush": preload("res://assets/ai/menage/prop_toothbrush.png"),
	"blocks": preload("res://assets/ai/menage/prop_blocks.png"), "basket": preload("res://assets/ai/menage/prop_basket.png"),
}

@export var kind := "broom"
@export var height := 400.0
@export var tilt := 0.0


func _draw() -> void:
	var tex: Texture2D = PICTURES[kind]
	var dim := Vector2(tex.get_width() * height / tex.get_height(), height)
	draw_set_transform(Vector2.ZERO, tilt)
	# A little behind the action: softer than what she can touch.
	draw_texture_rect(tex, Rect2(-dim.x / 2.0, -dim.y, dim.x, dim.y), false, Color(0.86, 0.85, 0.92))
