extends Node2D
## A ball of dust the Aspirosaure huffs along the floor (aspiro_boss.gd).
## Slow, big and easy to jump; a stomp or her scream pops it. Touching it
## costs one heart. Leaves by itself at the end of the arena.

const BALL := preload("res://assets/ai/dust_sheep/rig/body.png")
const Scream := preload("res://scripts/player/scream.gd")
const RADIUS := 44.0
const SPEED := 270.0
const HIT := Vector2(56, 78)

var floor_y := 0.0
var end_x := -INF
var _spin := 0.0
var _gone := false


## Pure: does the ball at `ball` touch her centre at `her`?
static func touches(ball: Vector2, her: Vector2) -> bool:
	return absf(ball.x - her.x) < HIT.x and absf(ball.y - her.y) < HIT.y


func _physics_process(delta: float) -> void:
	if _gone:
		return
	global_position.x -= SPEED * delta
	global_position.y = floor_y - RADIUS + 4.0 - 14.0 * absf(sin(_spin * 1.5))
	_spin += SPEED * delta / RADIUS
	queue_redraw()
	if global_position.x < end_x:
		pop()
		return
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p == null or p.get(&"hanging_on") != null:
		return
	var shout: Scream = p.get(&"scream")
	if shout != null and shout.is_active() and Scream.in_wave(p.global_position, p.get(&"facing"), global_position, shout.reach()):
		pop()
	elif touches(global_position, p.global_position):
		if p.velocity.y > 60.0 and p.global_position.y < global_position.y - 40.0:
			if p.has_method(&"stomp_bounce"):
				p.call(&"stomp_bounce", true)
			pop()
		elif p.has_method(&"take_hit"):
			p.call(&"take_hit", global_position)
			pop()


func pop() -> void:
	_gone = true
	Fx.sparkle(global_position, Color("#cfc4dc"), 24)
	Sfx.play("pop")
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, -_spin)
	draw_texture_rect(BALL, Rect2(-RADIUS, -RADIUS, RADIUS * 2.0, RADIUS * 2.0), false)
