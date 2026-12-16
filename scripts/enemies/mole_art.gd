extends Node2D
## The Taupinosaure (garden boss): a round, dusty-lilac mole-dino
## with a big pink star nose, round glasses, green back plates and shovel
## hands. A painted skeleton character (assets/ai/taupinosaure); moods change the picture and how far he
## sticks out of the ground (`rise`: 0 hidden, 0.35 peeking, 1 popped out).
## Origin at ground level, at the centre of his molehill.

enum Mood { PEEK, SURPRISED, GIGGLE, THROW, HAPPY }

const Painted := preload("res://scripts/fx/painted.gd")
const HEIGHT := 260.0
const K := HEIGHT / 400.0

var mood := Mood.PEEK
## 0 (under the ground) .. 1 (fully out).
var rise := 0.0
var time := 0.0
## Holding the doudou at the end.
var hugging := false


var _body: Node2D
var _front: Node2D


func _ready() -> void:
	_body = Painted.make("taupinosaure", K)
	add_child(_body)
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)


## Pure: the painted animation of a mood.
static func anim_for(of: Mood) -> StringName:
	match of:
		Mood.GIGGLE, Mood.HAPPY:
			return &"happy"
		Mood.THROW:
			return &"roar"
	return &"idle"


func _process(delta: float) -> void:
	time += delta
	_body.visible = rise > 0.01
	var wob := sin(time * (14.0 if mood == Mood.GIGGLE else 3.0)) * (6.0 if mood == Mood.GIGGLE else 2.0)
	# Everything below the ground line is hidden by the molehill drawn on top.
	_body.position = Vector2(wob, HEIGHT * (1.0 - rise))
	_body.scale = Vector2(0.92, 1.1) if mood == Mood.SURPRISED else Vector2.ONE
	_body.call(&"show_anim", anim_for(mood))
	_front.queue_redraw()


func _draw_front() -> void:
	if hugging and rise > 0.01:
		var at := Vector2(-20, HEIGHT * (1.0 - rise) - 80.0)
		_front.draw_circle(at, 46.0, Color("#2b1a3a"))
		_front.draw_circle(at, 41.0, Color("#8ec5ff"))
