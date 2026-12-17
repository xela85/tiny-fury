extends Node
## Clock world (world 12): hold LB / RB (L on the keyboard) to rewind time.
## Created by level.gd when the level has `rewind = true`.
##
## Every physics frame it records the heroine (position, speed, facing,
## hearts) and the small enemies (position, speed). Holding the button plays
## that history backwards: she flies back along her path, enemies walk back,
## and every clock object (gears, pendulums, crumbling floors, the cuckoo's
## eggs) runs backwards too, because they all read `world_time` instead of
## their own clock. The music plays backwards (Sfx.music_rewind), the screen
## turns violet with lines running up (RewindOverlay). Releasing picks
## everything up where it is, music included.
##
## Golden things are immune to time (like her stars once picked): the golden
## gear she carries, the golden doors once opened, and the Cuckoo boss himself.
## After the first second of holding, it rewinds twice as fast.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Overlay := preload("res://scripts/level/horloge/rewind_overlay.gd")
const Prompt := preload("res://scripts/level/horloge/rewind_prompt.gd")

const GROUP := &"time_rewind"
## Seconds of history kept.
const HISTORY_SECONDS := 30.0
## After this long holding the button, it rewinds FAST_SPEED times faster,
## then FASTER_SPEED after FASTER_AFTER (30 s of past in ~12 s of holding).
const FAST_AFTER := 1.0
const FAST_SPEED := 2
const FASTER_AFTER := 3.0
const FASTER_SPEED := 3
## Meta on a node (or `rewind_immune` property) that time does not touch.
const IMMUNE := &"rewind_immune"
## A drop of this many px (top of the jump to landing) shows the rewind bubble.
const BIG_DROP := 6.0 * 64.0

signal rewind_started
signal rewind_ended

## The clock of the world: goes forward with the game, backwards while
## rewinding. Clock objects are functions of it.
var world_time := 0.0
var rewinding := false
## Seconds the button has been held in this rewind.
var held := 0.0
var player: CharacterBody2D
## Snapshots, oldest first (one per physics frame).
var history: Array[Dictionary] = []
var _max_frames := 1440
var _frozen: Dictionary = {} ## enemy id -> its process_mode before the rewind
var _overlay: CanvasLayer
var _prompt: Node2D
## Highest point (smallest y) of her feet since she last stood on the floor.
var _air_top := INF
## Times she rewound (tests, the bot, the prompt).
var rewinds := 0
## The rewind lesson holds the button for her when she stays stuck too long.
var assist := false
## The rewind lesson's pit: no new snapshots while she waits in it, so the
## moment before the bridge gave way can never fall out of the 30 s memory.
var hold_history := false


## The controller of the level `node` is in, or null.
static func find(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(GROUP)


## Pure: how many snapshots one physics frame of rewind eats after holding
## the button `held_s` seconds.
static func speed_for(held_s: float) -> int:
	if held_s >= FASTER_AFTER:
		return FASTER_SPEED
	return FAST_SPEED if held_s >= FAST_AFTER else 1


## Pure: is a node immune to time?
static func is_immune(node: Object) -> bool:
	if node == null:
		return false
	if node is Node and (node as Node).has_meta(IMMUNE):
		return true
	return bool(node.get(&"rewind_immune")) if &"rewind_immune" in node else false


func _ready() -> void:
	add_to_group(GROUP)
	process_priority = -100
	process_physics_priority = -100
	_max_frames = int(HISTORY_SECONDS * Engine.physics_ticks_per_second)
	_overlay = Overlay.new()
	_overlay.name = "RewindOverlay"
	add_child(_overlay)
	_prompt = Prompt.new()
	_prompt.name = "RewindPrompt"
	add_child(_prompt)
	# Load the backwards music now, not on the first press (web freeze).
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"prepare_rewind"):
		var level := get_parent()
		var track: Variant = level.get(&"music") if level != null else null
		sfx.call(&"prepare_rewind", [String(track) if track != null else "", "boss_loop"])


func bind(p: CharacterBody2D) -> void:
	player = p
	_prompt.set(&"player", p)
	if p.has_signal(&"respawned"):
		p.respawned.connect(clear_history)


## Forget the past (respawn at a flag, boss fight starts): no rewinding into
## another place.
func clear_history() -> void:
	if rewinding:
		_end_rewind()
	history.clear()


func can_rewind() -> bool:
	return history.size() > 1 and is_instance_valid(player) \
			and not (player.has_method(&"is_respawning") and player.call(&"is_respawning"))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var want := assist or Input.is_action_pressed(Actions.REWIND)
	if want and not rewinding and can_rewind():
		_start_rewind()
	elif not want and rewinding:
		_end_rewind()
	if rewinding:
		held += delta
		_step_back(speed_for(held))
		return
	world_time += delta
	if not hold_history:
		_record()
	_watch_drop()


func _record() -> void:
	var snap := {
		"t": world_time,
		"pos": player.global_position,
		"vel": player.velocity,
		"facing": player.get(&"facing"),
		"hp": player.health.current if player.get(&"health") != null else 0,
	}
	var foes := {}
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Node2D and not is_immune(e) and e.is_inside_tree():
			var v: Variant = e.get(&"velocity")
			foes[e.get_instance_id()] = [(e as Node2D).global_position, v if v is Vector2 else Vector2.ZERO]
	snap["foes"] = foes
	history.append(snap)
	while history.size() > _max_frames:
		history.pop_front()


func _start_rewind() -> void:
	rewinding = true
	held = 0.0
	rewinds += 1
	player.set(&"rewinding", true)
	_frozen.clear()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is Node and not is_immune(e):
			_frozen[e.get_instance_id()] = (e as Node).process_mode
			(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_sfx_play("rewind")
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"music_rewind"):
		sfx.call(&"music_rewind", true, 1.0)
	_overlay.call(&"set_on", true)
	_prompt.call(&"learned")
	rewind_started.emit()


func _end_rewind() -> void:
	rewinding = false
	if is_instance_valid(player):
		player.set(&"rewinding", false)
	for id: int in _frozen:
		var e := instance_from_id(id) as Node
		if e != null and is_instance_valid(e):
			e.process_mode = _frozen[id]
	_frozen.clear()
	_sfx_play("rewind_stop")
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"music_rewind"):
		sfx.call(&"music_rewind", false)
	_overlay.call(&"set_on", false)
	_air_top = INF
	rewind_ended.emit()


func _step_back(steps: int) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if history.size() <= 1:
		# The past runs out: time stands still while she holds on.
		if sfx != null and sfx.has_method(&"music_rewind"):
			sfx.call(&"music_rewind", true, 0.0)
		_overlay.set(&"speed", 0.0)
		return
	var snap: Dictionary = history[history.size() - 1]
	for i in steps:
		if history.size() <= 1:
			break
		snap = history.pop_back()
	_apply(snap)
	if sfx != null and sfx.has_method(&"music_rewind"):
		sfx.call(&"music_rewind", true, float(steps))
	_overlay.set(&"speed", float(steps))


func _apply(snap: Dictionary) -> void:
	world_time = snap["t"]
	player.global_position = snap["pos"]
	player.velocity = snap["vel"]
	if snap["facing"] != null:
		player.set(&"facing", snap["facing"])
	var h: Variant = player.get(&"health")
	if h != null and int(snap["hp"]) > h.current:
		# Rewinding also undoes a bump (never takes a heart away).
		h.current = int(snap["hp"])
		player.health_changed.emit(h.current, h.max_hearts)
	var foes: Dictionary = snap["foes"]
	for id: int in foes:
		var e := instance_from_id(id) as Node2D
		if e != null and is_instance_valid(e) and e.is_inside_tree():
			e.global_position = foes[id][0]
			if &"velocity" in e:
				e.set(&"velocity", foes[id][1])


## A long fall shows the "hold LB" bubble over her head.
func _watch_drop() -> void:
	var feet_y := player.global_position.y
	if player.is_on_floor():
		if _air_top < INF and feet_y - _air_top >= BIG_DROP:
			_prompt.call(&"show_now")
		_air_top = INF
	else:
		_air_top = minf(_air_top, feet_y)


## Shows the bubble now (the golden gear's bridge collapsed under her...).
func hint() -> void:
	_prompt.call(&"show_now")


func _sfx_play(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound, 0.0)
