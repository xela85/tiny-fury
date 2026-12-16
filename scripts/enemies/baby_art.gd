extends Node2D
## The Bébé Glouton (candy-world boss): a giant baby dinosaur in his high
## chair, with a bib. A painted skeleton character (assets/ai/baby_glouton),
## one picture per mood; chair and tray are drawn in code. Origin at the feet
## of the high chair; he looks left.

enum Mood { CRY, THROW, OPEN, CHEW, HAPPY, SULK, SLEEP }

const Painted := preload("res://scripts/fx/painted.gd")
const EDGE := Color("#2b1a3a")
const CHAIR := Color("#ffb36b")
const CHAIR_DARK := Color("#d9823b")
const PUFF := Color("#fff7ee")
## Painted body: size of one picture pixel, and where his bottom rests.
const K := 0.75
const SEAT := Vector2(-25, -200)

## Where his mouth is, relative to the origin (candies go there).
const MOUTH := Vector2(-100, -405)
## Where a thrown cream puff leaves his hand.
const HAND_UP := Vector2(40, -560)

var mood := Mood.CRY:
	set(value):
		mood = value
		queue_redraw()
## 0..3 candies eaten: the tummy grows.
var fullness := 0
var time := 0.0


var _body: Node2D
var _front: Node2D


func _ready() -> void:
	_body = Painted.make("baby_glouton", K)
	add_child(_body)
	# The tray and the Zzz go in front of him.
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)


## Pure: the painted animation of a mood.
static func anim_for(of: Mood) -> StringName:
	match of:
		Mood.CRY:
			return &"cry"
		Mood.THROW:
			return &"roar"
		Mood.CHEW, Mood.HAPPY:
			return &"chew"
		Mood.SLEEP:
			return &"sleep"
	return &"idle"


func _process(delta: float) -> void:
	time += delta
	var shake := sin(time * 40.0) * 4.0 if mood == Mood.CRY else 0.0
	_body.position = SEAT + Vector2(shake, 0)
	# The tummy grows with each candy.
	_body.scale = Vector2.ONE * (1.0 + 0.05 * fullness)
	_body.call(&"show_anim", anim_for(mood))
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	_chair()


func _draw_front() -> void:
	# Tray of the high chair in front of him.
	_front.draw_rect(Rect2(-200, -232, 170, 22), EDGE)
	_front.draw_rect(Rect2(-196, -228, 162, 14), CHAIR)
	if mood == Mood.THROW:
		_front.draw_circle(HAND_UP, 34.0, EDGE)
		_front.draw_circle(HAND_UP, 30.0, PUFF)
		_front.draw_circle(HAND_UP + Vector2(0, -26), 10.0, Color("#ff3b5c"))
	elif mood == Mood.SLEEP:
		for k in 3:
			var t := fposmod(time * 0.5 + k / 3.0, 1.0)
			_zed(Vector2(30 + t * 60, -540 - t * 120), 14.0 + t * 14.0, Color(1, 1, 1, 1.0 - t))


func _chair() -> void:
	for x in [-110.0, 110.0]:
		draw_line(Vector2(x * 0.8, -200), Vector2(x, 0), EDGE, 22.0, true)
		draw_line(Vector2(x * 0.8, -200), Vector2(x, 0), CHAIR, 14.0, true)
	draw_line(Vector2(-100, -80), Vector2(100, -80), CHAIR_DARK, 10.0, true)
	draw_rect(Rect2(-120, -215, 240, 30), EDGE)
	draw_rect(Rect2(-116, -211, 232, 22), CHAIR)
	draw_rect(Rect2(70, -520, 26, 320), EDGE)
	draw_rect(Rect2(74, -516, 18, 312), CHAIR)


func _zed(at: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(-s, -s), at + Vector2(s, -s), at + Vector2(-s, s), at + Vector2(s, s)])
	_front.draw_polyline(pts, Color(EDGE, col.a), 8.0, true)
	_front.draw_polyline(pts, col, 4.0, true)
