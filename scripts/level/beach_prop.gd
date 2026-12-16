@tool
extends Node2D
## Big beach landmarks, one per act so a child knows where she is (drawn in
## code until painted art exists): "parasol" (act 1), "lighthouse" (act 2),
## "wreck" (act 3, the stranded boat's hull) and "cabin" (the front wall of
## the boat's cabin, which fades away to reveal a secret).
## Origin: on the ground at the middle of the prop ("cabin": bottom-left).

const Art := preload("res://scripts/fx/prop_art.gd")
@export_enum("parasol", "lighthouse", "wreck", "cabin") var kind := "parasol":
	set(v):
		kind = v
		queue_redraw()
## Size in px (wreck and cabin: width x height; lighthouse: height).
@export var size := Vector2(576, 448):
	set(v):
		size = v
		queue_redraw()



func _draw() -> void:
	match kind:
		"parasol":
			_parasol()
		"lighthouse":
			_lighthouse()
		"wreck":
			_wreck()
		"cabin":
			_cabin()


func _parasol() -> void:
	Art.stand(self, "parasol", 300.0, 1.0, Vector2(-10, 0))


func _lighthouse() -> void:
	Art.stand(self, "lighthouse", size.y + 120.0)


func _wreck() -> void:
	var half := size.x / 2.0
	var w := size.x + 80.0
	# The mast above the deck line, the hull below it.
	Art.fit(self, "wreck", Rect2(-half - 30.0, -300.0, w, 272.0), Rect2(0, 0, 1, 0.52))
	Art.fit(self, "wreck", Rect2(-half - 30.0, -28.0, w, size.y + 28.0), Rect2(0, 0.52, 1, 0.48))


func _cabin() -> void:
	var w := size.x
	var h := size.y
	# Walls cover the whole secret; the roof sticks out above them.
	Art.fit(self, "cabin", Rect2(0, -h, w, h), Rect2(0.1, 0.45, 0.8, 0.55))
	Art.fit(self, "cabin", Rect2(-20, -h - 60.0, w + 40.0, 64.0), Rect2(0, 0, 1, 0.45))
