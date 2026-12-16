extends RefCounted
## Child-like use of the two powers, shared by the bot (tools/bot_run.gd,
## tools/boss_bot.gd) and the scripted playthrough tests: scream (POWER) at a
## spiked raptor coming up ahead, rage (RAGE) at a boulder wall once the
## gauge is full. One press per call, released on the next one.

const Actions := preload("res://scripts/autoload/input_setup.gd")
## Frames to wait after a press (the scream's cooldown is 0.6 s).
const WAIT := 75
const SCREAM_MIN := 20.0
const SCREAM_MAX := 200.0
const GATE_MAX := 150.0

var _wait := 0
var _pressed: Array[StringName] = []


## Pure: is `enemy` one a stomp cannot pop?
static func is_spiked(enemy: Node) -> bool:
	return enemy.has_method(&"_stomp_pops") and not enemy.call(&"_stomp_pops")


func tick(player: Node2D, tree: SceneTree) -> void:
	for a in _pressed:
		Input.action_release(a)
	_pressed.clear()
	if _wait > 0:
		_wait -= 1
		return
	if player.has_method(&"is_respawning") and player.call(&"is_respawning"):
		return
	for gate in tree.get_nodes_in_group(&"rage_gates"):
		var dx: float = (gate as Node2D).global_position.x - player.global_position.x
		if dx >= -40.0 and dx <= GATE_MAX and not gate.get(&"broken") and player.fury.is_full():
			_press(Actions.RAGE)
			return
	for enemy in tree.get_nodes_in_group(&"enemies"):
		if not is_spiked(enemy) or not enemy.call(&"is_alive"):
			continue
		var dx: float = (enemy as Node2D).global_position.x - player.global_position.x
		var dy: float = (enemy as Node2D).global_position.y - player.global_position.y
		if dx >= SCREAM_MIN and dx <= SCREAM_MAX and absf(dy) < 90.0:
			_press(Actions.POWER)
			return


func _press(action: StringName) -> void:
	Input.action_press(action)
	_pressed.append(action)
	_wait = WAIT


func stop() -> void:
	for a in _pressed:
		Input.action_release(a)
	_pressed.clear()
