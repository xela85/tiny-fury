extends Node2D
## Something that falls from the sky at a marked spot (boss mechanics).
## Origin = the spot on the ground. First a pulsing warning mark on the ground
## (`warn_time`), then the object drops (`fall_time`). On impact it hurts the
## heroine if she stands in `radius` (1 heart, never a game over). Then:
## - `stays` > 0: it stays as a boulder for that many seconds (a boss can bump it);
## - otherwise it pops away.

signal landed(rock: Node2D)

@export var warn_time := 1.2
@export var fall_time := 0.25
@export var from_height := 700.0
@export var radius := 90.0
@export var stays := 0.0
@export var color := Color("#7a5a48")
@export var warn_color := Color("#ff6b3b")
## What falls.
@export var picture: Texture2D = preload("res://assets/ai/plein_air/boulder.png")

var is_boulder := false
var _t := 0.0
var _done := false


func _ready() -> void:
	add_to_group(&"boss_hazards")
	z_index = 5


func _physics_process(delta: float) -> void:
	_t += delta
	if not _done and _t >= warn_time + fall_time:
		_land()
	elif _done and is_boulder and _t >= warn_time + fall_time + stays:
		pop()
	queue_redraw()


## Pure: how far above the ground it is, `t` seconds after being created.
static func height_at(t: float, warn: float, fall: float, from: float) -> float:
	if t <= warn:
		return from
	if t >= warn + fall:
		return 0.0
	var k := (t - warn) / fall
	return from * (1.0 - k * k)


## Pure: is the heroine under it? Same column and feet near the ground.
static func is_under(spot_x: float, player_x: float, player_feet_y: float, ground_y: float, r: float) -> bool:
	return absf(player_x - spot_x) <= r and player_feet_y >= ground_y - 60.0


func _land() -> void:
	_done = true
	Fx.shake(7.0, 0.25)
	Fx.sparkle(global_position + Vector2(0, -20), color.lightened(0.3), 20)
	var player := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if player != null and player.has_method(&"take_hit") \
			and is_under(global_position.x, player.global_position.x, player.global_position.y + 60.0, global_position.y, radius):
		player.call(&"take_hit", global_position)
	if stays > 0.0:
		is_boulder = true
	landed.emit(self)
	if not is_boulder:
		queue_free()


func pop() -> void:
	Fx.sparkle(global_position + Vector2(0, -50), color.lightened(0.4), 30)
	Fx.confetti(global_position + Vector2(0, -50), 20)
	queue_free()


func _draw() -> void:
	var h := height_at(_t, warn_time, fall_time, from_height)
	if not _done:
		var pulse := 0.5 + 0.5 * sin(_t * 14.0)
		var r := radius * (0.7 + 0.3 * minf(_t / warn_time, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, r, Color(warn_color, 0.25 + 0.3 * pulse))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(warn_color, 0.9), 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var base := Vector2(0, -h - radius * 0.6)
	draw_texture_rect(picture, Rect2(base - Vector2.ONE * radius * 0.65, Vector2.ONE * radius * 1.3), false)