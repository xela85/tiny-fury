extends Node2D
## Clock world: the golden gear. Golden things are immune to time: once she
## has it, it stays with her even when she rewinds to before she took it
## (it floats over her head). Taking it can make a floor collapse
## (`collapse_path`, the bridge it sits on): she falls, rewinds, and is back
## on the safe side WITH the gear, ready for the golden door's lock.

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
const ClockProp := preload("res://scripts/level/horloge/clock_prop.gd")

const REACH := 80.0
const CARRY := Vector2(0, -150)
const GOLD := Color("#ffd24a")

signal picked

## The floor (crumble_floor.gd) that falls when she takes the gear.
@export var collapse_path: NodePath
var carried := false
var used := false
var rewind_immune := true
var _look: Node2D
var _t := 0.0
var _home := Vector2.ZERO


func _ready() -> void:
	add_to_group(&"gold_gears")
	_home = position
	_look = ClockProp.new()
	_look.set(&"kind", "gear")
	_look.set(&"size", 34.0)
	_look.set(&"spokes", 4)
	_look.set(&"spin", 0.0)
	_look.modulate = Color(1.25, 1.12, 0.7)
	add_child(_look)


func _physics_process(delta: float) -> void:
	_t += delta
	_look.rotation += delta * (3.0 if carried else 1.0)
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if used or p == null:
		return
	if carried:
		global_position = global_position.lerp(p.global_position + CARRY, minf(1.0, delta * 12.0))
		return
	position = _home + Vector2(0, sin(_t * 2.5) * 8.0)
	if global_position.distance_to(p.global_position) <= REACH:
		pick()


func pick() -> void:
	if carried:
		return
	carried = true
	top_level = true
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "star", 0.0)
	Fx.sparkle(global_position, GOLD, 30)
	var floor_node := get_node_or_null(collapse_path)
	if floor_node != null and floor_node.has_method(&"collapse"):
		floor_node.call(&"collapse")
		var tr := TimeRewind.find(self)
		if tr != null:
			get_tree().create_timer(0.5).timeout.connect(tr.hint)
	picked.emit()


## Flies into a lock at `at` (global) and stays there.
func insert(at: Vector2) -> void:
	used = true
	carried = false
	var tw := create_tween()
	tw.tween_property(self, "global_position", at, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
