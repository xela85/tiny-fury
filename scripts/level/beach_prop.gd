@tool
extends Node2D
## Big beach landmarks, one per act so a child knows where she is (drawn in
## code until painted art exists): "parasol" (act 1), "lighthouse" (act 2),
## "wreck" (act 3, the stranded boat's hull) and "cabin" (the front wall of
## the boat's cabin, which fades away to reveal a secret).
## Origin: on the ground at the middle of the prop ("cabin": bottom-left).

@export_enum("parasol", "lighthouse", "wreck", "cabin") var kind := "parasol":
	set(v):
		kind = v
		queue_redraw()
## Size in px (wreck and cabin: width x height; lighthouse: height).
@export var size := Vector2(576, 448):
	set(v):
		size = v
		queue_redraw()

const WOOD := Color("#a8743f")
const WOOD_DARK := Color("#5e3a1c")
const WOOD_LIGHT := Color("#c99560")
const RED := Color("#ff5a4e")
const WHITE := Color("#fff8ec")
const YELLOW := Color("#ffd93b")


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
	draw_line(Vector2(0, 0), Vector2(-20, -250), WOOD_DARK, 12.0, true)
	draw_line(Vector2(0, 0), Vector2(-20, -250), WOOD_LIGHT, 6.0, true)
	var top := Vector2(-20, -270)
	var n := 8
	for i in n:
		var a0 := PI + PI * float(i) / n
		var a1 := PI + PI * float(i + 1) / n
		var p0 := top + Vector2(cos(a0) * 190.0, sin(a0) * 90.0 + 70.0)
		var p1 := top + Vector2(cos(a1) * 190.0, sin(a1) * 90.0 + 70.0)
		draw_colored_polygon(PackedVector2Array([top, p0, p1]), RED if i % 2 == 0 else WHITE)
	draw_circle(top, 10.0, YELLOW)
	# A towel and a bucket at its foot.
	draw_rect(Rect2(30, -10, 120, 10), Color("#7cc8ff"))
	draw_rect(Rect2(30, -10, 120, 3), WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(-110, 0), Vector2(-70, 0), Vector2(-64, -40), Vector2(-116, -40)]), YELLOW)


func _lighthouse() -> void:
	var h := size.y
	var bottom_w := 150.0
	var top_w := 100.0
	var bands := 6
	for i in bands:
		var y0 := -h * float(i) / bands
		var y1 := -h * float(i + 1) / bands
		var w0 := lerpf(bottom_w, top_w, float(i) / bands) / 2.0
		var w1 := lerpf(bottom_w, top_w, float(i + 1) / bands) / 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(-w0, y0), Vector2(w0, y0), Vector2(w1, y1), Vector2(-w1, y1)]),
				RED if i % 2 == 0 else WHITE)
	draw_rect(Rect2(-14, -60, 28, 60), WOOD_DARK)
	# Lantern room, roof and a happy light.
	var lt := -h
	draw_rect(Rect2(-40, lt - 70, 80, 70), Color("#fff7b0"))
	draw_rect(Rect2(-40, lt - 70, 80, 70), WOOD_DARK, false, 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-54, lt - 70), Vector2(54, lt - 70), Vector2(0, lt - 120)]), RED)
	draw_circle(Vector2(0, lt - 36), 18.0, YELLOW)


func _wreck() -> void:
	var w := size.x
	var h := size.y
	var half := w / 2.0
	# Hull: a fat boat lying on its belly, planks and portholes.
	var hull := PackedVector2Array([Vector2(-half - 30, -8), Vector2(half + 50, -40), Vector2(half - 10, h),
			Vector2(-half + 20, h)])
	draw_colored_polygon(hull, WOOD)
	for i in 6:
		var y := -8.0 + (h / 6.0) * i
		draw_line(Vector2(-half - 20 + i * 8, y), Vector2(half + 40 - i * 8, y - 30 + i * 6), WOOD_DARK, 3.0, true)
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[0]]), WOOD_DARK, 5.0, true)
	for i in 3:
		var c := Vector2(-half + 90 + i * 150, 70)
		draw_circle(c, 22.0, WOOD_DARK)
		draw_circle(c, 16.0, Color("#7fd6ff"))
	# Rail along the deck and a broken mast.
	draw_line(Vector2(-half - 30, -8), Vector2(half + 50, -40), WOOD_DARK, 8.0, true)
	draw_line(Vector2(-half + 60, -8), Vector2(-half + 80, -260), WOOD_DARK, 14.0, true)
	draw_line(Vector2(-half + 80, -260), Vector2(-half + 140, -300), WOOD_DARK, 10.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-half + 78, -240), Vector2(-half + 160, -200), Vector2(-half + 74, -120)]),
			Color("#f2e6c9"))


func _cabin() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, -h, w, h), WOOD)
	for i in int(h / 24.0):
		draw_line(Vector2(0, -h + 24 * i), Vector2(w, -h + 24 * i), WOOD_DARK, 2.0)
	draw_rect(Rect2(0, -h, w, h), WOOD_DARK, false, 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -h), Vector2(w + 20, -h), Vector2(w / 2.0, -h - 60)]), RED)
	# A closed door and a round window.
	draw_rect(Rect2(30, -130, 70, 130), WOOD_DARK)
	draw_circle(Vector2(88, -66), 5.0, YELLOW)
	draw_circle(Vector2(w - 70, -h + 70), 26.0, WOOD_DARK)
	draw_circle(Vector2(w - 70, -h + 70), 20.0, Color("#7fd6ff"))
