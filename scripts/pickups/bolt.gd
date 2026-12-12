extends Area2D
## Lightning bolt pickup: +20 fury. Bobs and glows, sparkles when collected.
## Never blocks movement (Area2D). Painted sprite (tools/paint/pickups_hazards.py).

signal collected

const TEXTURE := preload("res://assets/sprites/pickups/painted/bolt.png")
const Fury := preload("res://scripts/player/fury.gd")

const BOB_HEIGHT := 8.0
const BOB_SPEED := 4.0
const FILL := Color("#ffe14d")
const OUTLINE := Color("#ff6f3b")
const SHAPE: Array[Vector2] = [
	Vector2(6, -34), Vector2(-16, 4), Vector2(-2, 4),
	Vector2(-8, 34), Vector2(16, -6), Vector2(2, -6), Vector2(10, -34),
]

var _time := 0.0
var _taken := false
var _base_y := 0.0
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	monitorable = false
	_base_y = _visual.position.y
	_time = randf() * TAU
	_visual.draw.connect(_draw_bolt)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	if not _taken:
		_visual.position.y = _base_y + sin(_time * BOB_SPEED) * BOB_HEIGHT
		var glow := 1.0 + 0.25 * (0.5 + 0.5 * sin(_time * 8.0))
		_visual.modulate = Color(glow, glow, glow)


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.has_method(&"add_fury"):
		return
	_taken = true
	body.call(&"add_fury", Fury.GAIN_BOLT)
	Fx.sparkle(global_position, Color("#ff6f3b"), 24)
	Sfx.play("lightning")
	collected.emit()
	set_deferred(&"monitoring", false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_visual, "scale", Vector2(1.8, 1.8), 0.15)
	tween.tween_property(_visual, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(queue_free)


func _draw_bolt() -> void:
	_visual.draw_texture(TEXTURE, -TEXTURE.get_size() / 2.0)
