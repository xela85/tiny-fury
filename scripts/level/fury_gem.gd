extends Area2D
## Fury crystal: touch it and the fury gauge fills up at once, ready for the
## rage (B / K). Placed just before a rage gate so a child is never stuck.
## It comes back a few seconds after being taken. Origin at its centre.

const Cull := preload("res://scripts/fx/cull.gd")
const RESPAWN_TIME := 3.0
const RADIUS := 44.0
const FILL := Color("#ff5a4f")
const LIGHT := Color("#ffb3a0")
const OUTLINE := Color("#8a1f2e")

var _time := 0.0
var _taken_left := 0.0
var _visual: Node2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var shape := CircleShape2D.new()
	shape.radius = RADIUS
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	_visual = Node2D.new()
	_visual.draw.connect(_draw_gem)
	add_child(_visual)


func _physics_process(delta: float) -> void:
	_time += delta
	if _taken_left > 0.0:
		_taken_left -= delta
		if _taken_left <= 0.0:
			_visual.visible = true
			Fx.sparkle(global_position, Color("#ff9a8f"), 8)
		return
	if Cull.on_screen(self, 120.0):
		_visual.position.y = sin(_time * 3.0) * 6.0
		_visual.queue_redraw()
	for body in get_overlapping_bodies():
		if _fill(body):
			return


func _fill(body: Node) -> bool:
	if not body.has_method(&"add_fury") or not "fury" in body:
		return false
	var fury = body.get(&"fury")
	if fury.is_full() or fury.is_super():
		return false
	body.call(&"add_fury", fury.MAX)
	_taken_left = RESPAWN_TIME
	_visual.visible = false
	Fx.sparkle(global_position, FILL, 30)
	Fx.confetti(global_position, 24)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "fury_full")
	return true


func _draw_gem() -> void:
	var glow := 0.5 + 0.5 * sin(_time * 5.0)
	_visual.draw_circle(Vector2.ZERO, RADIUS + 6.0 * glow, Color(1.0, 0.45, 0.3, 0.25))
	var pts := PackedVector2Array([Vector2(0, -38), Vector2(26, -8), Vector2(18, 30),
			Vector2(-18, 30), Vector2(-26, -8)])
	_visual.draw_colored_polygon(pts, FILL)
	_visual.draw_colored_polygon(PackedVector2Array([Vector2(0, -38), Vector2(-26, -8), Vector2(-4, 4)]), LIGHT)
	_visual.draw_polyline(pts + PackedVector2Array([pts[0]]), OUTLINE, 4.0, true)
