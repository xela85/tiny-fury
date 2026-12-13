@tool
extends Node2D
## Big landmark of the cloud world, one per act so a child knows where she is
## (docs/LEVEL_DESIGN.md): a rainbow, a hot-air balloon, the sky castle.
## Drawn in code, behind the ground. Origin at the bottom centre.

## "rainbow", "balloon" or "castle".
@export var kind := "rainbow":
	set(v):
		kind = v
		queue_redraw()
## Height of the castle tower (px).
@export var height := 1200.0

const RAINBOW: Array[Color] = [Color("#ff6b81"), Color("#ffa94d"), Color("#ffe066"),
		Color("#8ce99a"), Color("#74c0fc"), Color("#b197fc")]
const STONE := Color("#f3e9ff")
const STONE_DARK := Color("#c9b8ff")
const ROOF := Color("#ff8fc7")
const ROOF_DARK := Color("#d9589a")
const WINDOW := Color("#7a6bd1")

var _time := 0.0


func _process(delta: float) -> void:
	if kind == "balloon":
		_time += delta
		queue_redraw()


## Pure: vertical bob of the balloon (px) at `t` s.
static func balloon_bob(t: float) -> float:
	return 18.0 * sin(t * 1.3)


func _draw() -> void:
	match kind:
		"rainbow":
			_draw_rainbow()
		"balloon":
			_draw_balloon(Vector2(0, -620 + balloon_bob(_time)))
		"castle":
			_draw_castle()


func _draw_rainbow() -> void:
	for i in RAINBOW.size():
		var c := RAINBOW[i]
		c.a = 0.55
		draw_arc(Vector2.ZERO, 520.0 - i * 26.0, PI, TAU, 64, c, 26.0, true)
	for x: float in [-470.0, 470.0]:
		for k in 3:
			draw_circle(Vector2(x + (k - 1) * 46.0, -20.0 - 18.0 * (k % 2)), 44.0, Color(1, 1, 1, 0.9))


func _draw_balloon(c: Vector2) -> void:
	var stripes: Array[Color] = [Color("#ff6b81"), Color("#ffe066"), Color("#74c0fc"), Color("#ffe066"), Color("#ff6b81")]
	draw_circle(c, 132.0, Color("#5e3a1c"))
	for i in stripes.size():
		var w := 128.0 * (1.0 - absf(i - 2) * 0.28)
		draw_set_transform(c, 0.0, Vector2(w / 128.0, 1.0))
		draw_circle(Vector2.ZERO, 128.0, stripes[i])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(c + Vector2(-40, -50), 26.0, Color(1, 1, 1, 0.35))
	var basket := Rect2(c + Vector2(-34, 170), Vector2(68, 50))
	for sx: float in [-1.0, 1.0]:
		draw_line(c + Vector2(sx * 90, 90), basket.position + Vector2(34 + sx * 30, 0), Color("#5e3a1c"), 3.0, true)
	draw_rect(basket.grow(3), Color("#5e3a1c"))
	draw_rect(basket, Color("#c98a4b"))
	draw_line(basket.position + Vector2(0, 18), basket.position + Vector2(68, 18), Color("#8a5a2b"), 3.0)


func _draw_castle() -> void:
	var w := 300.0
	var top := -height
	# Main tower.
	draw_rect(Rect2(-w / 2.0 - 6, top - 6, w + 12, height + 6), STONE_DARK)
	draw_rect(Rect2(-w / 2.0, top, w, height), STONE)
	for y in range(int(top) + 80, -40, 140):
		for x: float in [-80.0, 80.0]:
			var win := Rect2(Vector2(x - 22, y), Vector2(44, 64))
			draw_rect(win.grow(4), STONE_DARK)
			draw_rect(win, WINDOW)
			draw_circle(Vector2(x, y), 22.0, WINDOW)
	# Battlements and pointy roof with a flag.
	for i in 5:
		draw_rect(Rect2(-w / 2.0 + i * w / 4.5, top - 40, w / 9.0, 40), STONE)
	var roof := PackedVector2Array([Vector2(-w / 2.0 - 30, top - 40), Vector2(w / 2.0 + 30, top - 40), Vector2(0, top - 360)])
	draw_colored_polygon(roof, ROOF_DARK)
	draw_colored_polygon(PackedVector2Array([roof[0] + Vector2(24, 0), roof[1] - Vector2(24, 0), roof[2] + Vector2(0, 30)]), ROOF)
	draw_line(Vector2(0, top - 360), Vector2(0, top - 470), Color("#5e3a1c"), 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, top - 470), Vector2(90, top - 440), Vector2(0, top - 410)]), Color("#ffe066"))
	# Side turrets.
	for sx: float in [-1.0, 1.0]:
		var tx := sx * (w / 2.0 + 60)
		var th := height * 0.45
		draw_rect(Rect2(tx - 50, -th, 100, th), STONE_DARK)
		draw_rect(Rect2(tx - 44, -th, 88, th), STONE)
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 64, -th), Vector2(tx + 64, -th), Vector2(tx, -th - 170)]), ROOF)
