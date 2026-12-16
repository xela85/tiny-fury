extends "res://scripts/enemies/raptor.gd"
## Raptor with a painted spiked helmet, assets/ai/spiky
## (scene: res://scenes/enemies/spiked_raptor.tscn).
## Landing on its spikes is harmless but does not pop it: she just bounces off
## (boing + sparks). Only the sonic scream (X / J) or the rage (B / K) pops it.
## A pictogram of the scream button teaches this the first time.

const PowerPrompt := preload("res://scripts/fx/power_prompt.gd")


func _ready() -> void:
	super()
	var prompt := PowerPrompt.new()
	prompt.name = "PowerPrompt"
	prompt.kind = PowerPrompt.SCREAM
	prompt.position = Vector2(0, -215)
	add_child(prompt)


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
