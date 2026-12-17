extends Node2D
## Rewind lesson (Clock world, first floor): a clock-face bridge gives way
## under her and she lands in a safe pit too deep to jump out of. Only
## rewinding brings her back up, and the bridge, rewound into place, is
## mended for good. While she is in the pit a big bubble shows the button
## pressing itself, with clock ticks; after ASSIST_AFTER s the rewind starts
## by itself (holding it for her) so a child can never be stuck. Wordless.

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")

## Seconds stuck in the pit before the rewind starts on its own.
const ASSIST_AFTER := 8.0
const TICK_EVERY := 0.8

## The pit, in level coordinates (px).
@export var pit := Rect2()
@export var bridge_path: NodePath

var stuck := 0.0
var _tick := 0.0


## Pure: is she in the pit (feet inside the rect)?
static func in_pit(feet: Vector2, area: Rect2) -> bool:
	return area.has_point(feet)


## Pure: should the rewind be held for her?
static func should_assist(stuck_s: float, mended: bool) -> bool:
	return stuck_s >= ASSIST_AFTER and not mended


func _physics_process(delta: float) -> void:
	var tr := TimeRewind.find(self)
	if tr == null or not is_instance_valid(tr.player):
		return
	var bridge := get_node_or_null(bridge_path)
	var mended: bool = bridge != null and bool(bridge.get(&"mended"))
	var feet: Vector2 = tr.player.global_position + Vector2(0, 60)
	var inside := in_pit(feet, pit)
	# While she waits in the pit the past is kept as it is (never forgotten).
	tr.hold_history = inside and not mended
	if mended:
		stuck = 0.0
		tr.assist = false
		set_physics_process(false)
		return
	if inside and not tr.rewinding:
		stuck += delta
		var prompt: Node = tr.get(&"_prompt")
		if prompt != null:
			prompt.call(&"show_lesson")
		_tick -= delta
		if _tick <= 0.0:
			_tick = TICK_EVERY
			var sfx := get_node_or_null(^"/root/Sfx")
			if sfx != null:
				sfx.call(&"play", "tick")
	if should_assist(stuck, mended):
		tr.assist = true
