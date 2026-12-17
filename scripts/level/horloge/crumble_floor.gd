extends StaticBody2D
## Clock world: a floor of clock-face tiles that crumbles half a second after
## she stands on it (or at once when `collapse()` is called: the golden gear's
## bridge). The pieces fall, and come back up by themselves REBUILD s later
## (never stuck). Its state is a function of the clock's time, so rewinding
## puts the floor back together: the pieces fly back up into place.
## Origin: top-left corner of the floor (on the tile grid).

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
const Cull := preload("res://scripts/fx/cull.gd")

const TILE := 64.0
## Seconds standing on it before it falls.
const DELAY := 0.5
## Seconds before it puts itself back together.
const REBUILD := 6.0
## The lesson bridge gives way almost at once (no running across it).
const ONCE_DELAY := 0.12
const GOLD := Color("#ffd24a")
## Seconds the pieces take to fall out of sight / to fly back up.
const FALL_TIME := 1.2
const GRAVITY := 1800.0
const FACE := Color("#fbf1d8")
const EDGE := Color("#c9a46a")
const INK := Color("#3a2414")
const CRACK := Color("#8a6a4a")

signal collapsed

@export var tiles := 4
## Rows of tiles (2 = a pillar down to the floor below).
@export var rows := 1
## false: only `collapse()` breaks it (the golden gear's bridge).
@export var auto := true
## The rewind lesson's bridge: breaks the moment she lands on it, and once
## she rewinds to before that, it is mended for good (shines gold).
@export var once := false
## `once` bridge rewound back into place: never breaks again.
var mended := false
## Clock time when it fell (INF = never, or rewound to before it fell).
var broke_at := INF
var _stand := 0.0
var _own_time := 0.0
var _shape: CollisionShape2D
var _drawn_state := -1.0


## Pure: is the floor broken at clock time `t`?
static func is_broken_at(t: float, fell_at: float) -> bool:
	return t >= fell_at and t < fell_at + REBUILD


## Pure: how far (0..1) the pieces are out: 0 = in place, 1 = gone.
static func scatter(t: float, fell_at: float) -> float:
	if not is_broken_at(t, fell_at):
		return 0.0
	var age := t - fell_at
	var back := fell_at + REBUILD - t
	return clampf(minf(age, back) / FALL_TIME, 0.0, 1.0)


func _ready() -> void:
	collision_layer = 1
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tiles * TILE, rows * TILE)
	_shape = CollisionShape2D.new()
	_shape.shape = rect
	_shape.position = Vector2(tiles * TILE / 2.0, rows * TILE / 2.0)
	add_child(_shape)


func now() -> float:
	var tr := TimeRewind.find(self)
	return tr.world_time if tr != null else _own_time


func is_broken() -> bool:
	return is_broken_at(now(), broke_at)


func _physics_process(delta: float) -> void:
	_own_time += delta
	var t := now()
	var tr := TimeRewind.find(self)
	var rewinding: bool = tr != null and tr.rewinding
	if t < broke_at and broke_at < INF:
		broke_at = INF # rewound to before it fell
		if once:
			mended = true
			queue_redraw()
	var broken := is_broken_at(t, broke_at)
	_shape.set_deferred(&"disabled", broken)
	if not broken and not rewinding and auto and not mended:
		if _player_on():
			_stand += delta
			if _stand >= (ONCE_DELAY if once else DELAY):
				collapse()
		else:
			_stand = 0.0
	var s := scatter(t, broke_at) + (0.02 * _stand if _stand > 0.0 else 0.0)
	if not is_equal_approx(s, _drawn_state) and Cull.on_screen(self, tiles * TILE + 200.0):
		_drawn_state = s
		queue_redraw()


func _player_on() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if p == null or not p.is_on_floor():
		return false
	var feet := p.global_position + Vector2(0, 60)
	var local := feet - global_position
	return local.x > -20.0 and local.x < tiles * TILE + 20.0 and absf(local.y) < 14.0


## Falls now (the gear's bridge, or she stood on it too long).
func collapse() -> void:
	if is_broken():
		return
	broke_at = now()
	_stand = 0.0
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "crumble")
	if is_inside_tree():
		Fx.shake(3.0, 0.15)
	collapsed.emit()


func _draw() -> void:
	var s := scatter(now(), broke_at)
	var shaky := _stand > 0.0 and s == 0.0
	for k in tiles * rows:
		var i := k % tiles
		var row := k / tiles
		var seed := float(k * 37 % 11) / 11.0
		var off := Vector2((seed - 0.5) * 60.0 * s, 0.5 * GRAVITY * pow(s * FALL_TIME, 2.0))
		var rot := (seed - 0.5) * 2.5 * s
		if shaky:
			off.x += sin(_stand * 60.0 + i) * 2.0
		if s >= 1.0:
			continue
		draw_set_transform(Vector2(i * TILE + TILE / 2.0, row * TILE + TILE / 2.0) + off, rot)
		var a := 1.0 - s * 0.6
		var r := Rect2(-TILE / 2.0, -TILE / 2.0, TILE, TILE)
		draw_rect(r, Color(GOLD if mended else EDGE, a))
		draw_rect(r.grow(-5), Color(FACE, a))
		# A little clock dial on each tile.
		draw_arc(Vector2.ZERO, 18.0, 0, TAU, 16, Color(INK, a * 0.6), 2.0, true)
		for q in 4:
			var ang := q * PI / 2.0
			draw_line(Vector2(cos(ang), sin(ang)) * 12.0, Vector2(cos(ang), sin(ang)) * 17.0, Color(INK, a * 0.7), 2.0)
		draw_line(Vector2.ZERO, Vector2(0, -12).rotated(seed * TAU), Color(INK, a), 2.5)
		if shaky or s > 0.0:
			draw_line(Vector2(-20, -24), Vector2(4, 2), Color(CRACK, a), 2.0)
			draw_line(Vector2(4, 2), Vector2(22, 20), Color(CRACK, a), 2.0)
	draw_set_transform(Vector2.ZERO)
