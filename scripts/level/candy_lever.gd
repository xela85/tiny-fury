extends Node2D
## Lollipop lever (Pays des Bonbons): a giant lollipop on a hinge. When the
## heroine screams at it (X) or simply bumps into it, it swings to the other
## side and every conveyor belt of its `chain` turns around. The lollipop
## always leans the way its belts go, with a big arrow, so the child reads
## it without words. Origin at its foot. Painted, moved in code.

signal pulled(direction: int)

const Cull := preload("res://scripts/fx/cull.gd")
const Scream := preload("res://scripts/player/scream.gd")

const HEIGHT := 150.0
const HEAD_RADIUS := 42.0
## She bumps it when her body centre comes this close to its head (px).
const TOUCH_REACH := 70.0
## No double pull: a pause between two pulls (s).
const COOLDOWN := 1.0
const LEAN := 0.42
const EDGE := Color("#2b1a1a")
const ARROW := Color("#ffd93b")
const LOLLY := preload("res://assets/ai/bonbons/lolly.png")
const STICK := preload("res://assets/ai/bonbons/stick.png")
const GUMDROP := preload("res://assets/ai/bonbons/gumdrop.png")
## Belts flipped by this lever (conveyor_belt.gd `chain`).
@export var chain := 1
## 0: the lever swings both ways. 1 or -1: it only turns its belts back to
## that direction (the boss arena: it can't be undone by walking past).
@export var one_way := 0

## Direction of its belts (1 right, -1 left), read from them at start.
var direction := 1
var _cooldown := 0.0
## Touching pulls once: she has to step away before the next touch counts.
var _was_touching := false
var _lean := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group(&"candy_levers")
	_sync_direction.call_deferred()


func _sync_direction() -> void:
	var belts := belts_of_chain()
	if not belts.is_empty():
		direction = int(belts[0].get(&"direction"))
	_lean = LEAN * direction


func belts_of_chain() -> Array[Node]:
	var out: Array[Node] = []
	if not is_inside_tree():
		return out
	for belt in get_tree().get_nodes_in_group(&"conveyor_belts"):
		if int(belt.get(&"chain")) == chain:
			out.append(belt)
	return out


func head() -> Vector2:
	return global_position + Vector2(0, -HEIGHT)


## Pure: does she bump the lever with her body?
static func is_touch(body_centre: Vector2, head_pos: Vector2, foot: Vector2) -> bool:
	if body_centre.distance_to(head_pos) <= TOUCH_REACH:
		return true
	# Along the stick too (she walks into it).
	return absf(body_centre.x - foot.x) <= TOUCH_REACH * 0.5 and body_centre.y <= foot.y and body_centre.y >= head_pos.y


## Pure: does a scream reach the lollipop?
static func hit_by_scream(origin: Vector2, facing: int, head_pos: Vector2, reach: float) -> bool:
	return Scream.in_wave(origin, facing, head_pos, reach + HEAD_RADIUS)


func _physics_process(delta: float) -> void:
	_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_lean = move_toward(_lean, LEAN * direction, delta * 3.0)
	if Cull.on_screen(self, 700.0):
		queue_redraw()
	if _cooldown > 0.0:
		return
	for p in get_tree().get_nodes_in_group(&"player"):
		var body := p as Node2D
		if body == null:
			continue
		var scream: Variant = body.get(&"scream")
		if scream is Scream and (scream as Scream).is_active() \
				and hit_by_scream(body.global_position, int(body.get(&"facing")), head(), (scream as Scream).reach()):
			pull()
			return
		var touching := is_touch(body.global_position, head(), global_position)
		if touching and not _was_touching:
			_was_touching = true
			pull()
			return
		_was_touching = touching


## Swings the lever: every belt of the chain turns around.
func pull() -> void:
	if _cooldown > 0.0 or (one_way != 0 and direction == one_way):
		return
	_cooldown = COOLDOWN
	direction = -direction
	for belt in belts_of_chain():
		belt.call(&"set_direction", direction)
	Fx.sparkle(head(), Color("#ff9fcf"), 24)
	Fx.shake(3.0, 0.15)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		var player: AudioStreamPlayer = sfx.call(&"play", "lever", 0.0)
		if player != null:
			player.pitch_scale = 0.8 if direction < 0 else 1.2
	pulled.emit(direction)


func _draw() -> void:
	var tip := Vector2(sin(_lean), -cos(_lean)) * HEIGHT
	draw_set_transform(Vector2.ZERO, _lean)
	draw_texture_rect(STICK, Rect2(-7, -HEIGHT, 14, HEIGHT), false)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(GUMDROP, Rect2(-24, -30, 48, 44), false)
	# The swirl turns as it leans.
	draw_set_transform(tip, _lean * 2.0)
	var r := HEAD_RADIUS + 4.0
	draw_texture_rect(LOLLY, Rect2(-r, -r, 2.0 * r, 2.0 * r), false)
	draw_set_transform(Vector2.ZERO)
	# Big arrow above: where the belts go.
	var bob := 6.0 * sin(_time * 5.0)
	var c := tip + Vector2(0, -HEAD_RADIUS - 40 + bob)
	var d := float(direction)
	var arrow := PackedVector2Array([c + Vector2(-26 * d, -10), c + Vector2(4 * d, -10), c + Vector2(4 * d, -24),
			c + Vector2(30 * d, 0), c + Vector2(4 * d, 24), c + Vector2(4 * d, 10), c + Vector2(-26 * d, 10)])
	draw_colored_polygon(arrow, ARROW)
	arrow.append(arrow[0])
	draw_polyline(arrow, EDGE, 4.0, true)
