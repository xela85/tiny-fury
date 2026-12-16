extends "res://scripts/enemies/raptor.gd"
## Raptor with a spiked helmet (scene: res://scenes/enemies/spiked_raptor.tscn).
## Landing on its spikes is harmless but does not pop it: she just bounces off
## (boing + sparks). Only the sonic scream (X / J) or the rage (B / K) pops it.
## A pictogram of the scream button teaches this the first time.

const PowerPrompt := preload("res://scripts/fx/power_prompt.gd")
const HELMET := Color("#8a8f9c")
const HELMET_DARK := Color("#4a4e5a")
const SPIKE := Color("#e9edf5")
const SPIKE_TIP := Color("#ff5a4f")

var _helmet: Node2D


func _ready() -> void:
	super()
	_helmet = Node2D.new()
	_helmet.name = "Helmet"
	_helmet.z_index = 1
	_helmet.draw.connect(_draw_helmet)
	_visual.add_child(_helmet)
	var prompt := PowerPrompt.new()
	prompt.name = "PowerPrompt"
	prompt.kind = PowerPrompt.SCREAM
	prompt.position = Vector2(0, -215)
	add_child(prompt)


func _process(_delta: float) -> void:
	if _helmet != null and not _popped:
		# The helmet follows the head: the raptor walks facing `direction`.
		_helmet.scale.x = 1.0 if direction < 0 else -1.0


func _stomp_pops() -> bool:
	return false


func _on_stomp_resisted(_player: Player) -> void:
	Fx.sparkle(global_position + Vector2(0, -80), Color("#ff9a4f"), 14)
	Fx.shake(3.0, 0.12)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "boing")
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector2(1.15, 0.85), 0.05)
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.12)


## Pure: points of the helmet dome and its spikes (head on the left, as the
## sprite faces left). Origin = its feet.
static func spike_tips() -> Array[Vector2]:
	return [Vector2(-34, -98), Vector2(-20, -112), Vector2(-4, -116), Vector2(12, -108)]


func _draw_helmet() -> void:
	var dome := PackedVector2Array([Vector2(-48, -80), Vector2(-40, -98), Vector2(-24, -106),
			Vector2(0, -104), Vector2(14, -92), Vector2(10, -80)])
	_helmet.draw_colored_polygon(dome, HELMET)
	_helmet.draw_polyline(dome, HELMET_DARK, 3.0, true)
	for tip in spike_tips():
		var base := tip + Vector2(0, 16)
		var point := tip + Vector2(0, -34)
		_helmet.draw_colored_polygon(PackedVector2Array([base + Vector2(-10, 0), point, base + Vector2(10, 0)]), SPIKE)
		_helmet.draw_polyline(PackedVector2Array([base + Vector2(-10, 0), point, base + Vector2(10, 0)]), HELMET_DARK, 2.0, true)
		_helmet.draw_circle(point, 5.0, SPIKE_TIP)
