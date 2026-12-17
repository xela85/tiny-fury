extends StaticBody2D
## Clock world: a golden barred door from a floor up to the ceiling (the way
## on), with an empty gear-shaped lock on the floor beside it (`lock_offset`:
## its pulsing dashed outline asks for a gear, no text). When she brings the
## golden gear to the lock, the gear clicks in and turns, and the door slides
## up into the ceiling. Golden, so immune to time: it stays open when she
## rewinds. Origin: the door's foot, centred.

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
const ClockProp := preload("res://scripts/level/horloge/clock_prop.gd")

const WIDTH := 56.0
const REACH := 120.0
const OPEN_TIME := 1.2
const GOLD := Color("#ffd24a")
const GOLD_DARK := Color("#b07a1e")
const PICTURE := preload("res://assets/sprites/tiles/horloge/painted/door.png")
const LOCK := preload("res://assets/sprites/tiles/horloge/painted/lock.png")
const EMBLEM := preload("res://assets/sprites/tiles/horloge/painted/gear_small.png")
const INK := Color("#3a2414")

signal opened

## Height of the door (px), floor to ceiling.
@export var height := 320.0
## Where the lock is, from the origin (its centre).
@export var lock_offset := Vector2(200, -50)
var is_open := false
var rewind_immune := true
var _shape: CollisionShape2D
var _t := 0.0
var _gear: Node2D
var _slid := 0.0


func _ready() -> void:
	add_to_group(&"gold_doors")
	collision_layer = 1
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH, height)
	_shape = CollisionShape2D.new()
	_shape.shape = rect
	_shape.position = Vector2(0, -height / 2.0)
	add_child(_shape)


func lock_position() -> Vector2:
	return global_position + lock_offset


func _physics_process(delta: float) -> void:
	_t += delta
	if is_open:
		return
	queue_redraw()
	var tr := TimeRewind.find(self)
	if tr != null and tr.rewinding:
		return
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null or p.global_position.distance_to(lock_position()) > REACH:
		return
	for g in get_tree().get_nodes_in_group(&"gold_gears"):
		if g.get(&"carried"):
			open_with(g)
			return


func open_with(gear: Node) -> void:
	if is_open:
		return
	is_open = true
	_gear = gear as Node2D
	gear.call(&"insert", lock_position())
	_shape.set_deferred(&"disabled", true)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "gear_lock", 0.0)
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void:
		Fx.sparkle(lock_position(), GOLD, 40)
		Fx.sparkle(global_position + Vector2(0, -height / 2.0), GOLD, 40))
	tw.tween_method(_set_slid, 0.0, 1.0, OPEN_TIME).set_trans(Tween.TRANS_SINE)
	opened.emit()


func _set_slid(v: float) -> void:
	_slid = v
	if is_instance_valid(_gear):
		_gear.rotation = v * TAU
	queue_redraw()


func _draw() -> void:
	# The lock: an empty gear outline that pulses (until the gear is in).
	var lc := lock_offset
	draw_texture_rect(LOCK, Rect2(lc - Vector2(50, 50), Vector2(100, 100)), false)
	if not is_open:
		var pulse := 0.6 + 0.4 * sin(_t * 5.0)
		var dashed := PackedVector2Array()
		for q in ClockProp.gear_outline(34.0, 9):
			dashed.append(lc + q)
		dashed.append(dashed[0])
		draw_polyline(dashed, Color(GOLD, pulse), 4.0, true)
		draw_circle(lc, 8.0, Color(GOLD, pulse))
		# A dotted line from the lock to the door: they go together.
		var a := lc + (Vector2(-lc.x, 0).normalized() * 50.0)
		var b := Vector2(signf(lc.x) * WIDTH * 0.6, lc.y)
		for k in 6:
			draw_circle(a.lerp(b, (k + 0.5) / 6.0), 3.0, Color(GOLD, 0.5 * pulse))
	if _slid >= 1.0:
		return
	# The door slides up into the ceiling (clipped at the top).
	var up := height * _slid
	var r := Rect2(-WIDTH / 2.0, -height, WIDTH, height - up)
	draw_rect(Rect2(r.position + Vector2(6, 0), r.size), Color(0, 0, 0, 0.2))
	draw_rect(r.grow_side(SIDE_LEFT, -4.0).grow_side(SIDE_RIGHT, -4.0), Color(GOLD_DARK, 0.85))
	var size := Vector2(PICTURE.get_size())
	draw_texture_rect_region(PICTURE, r, Rect2(0, size.y * _slid, size.x, size.y * (1.0 - _slid)))
	var emblem := Vector2(0, -height / 2.0 - up)
	if emblem.y < 0.0:
		draw_texture_rect(EMBLEM, Rect2(emblem - Vector2(26, 26), Vector2(52, 52)), false)
