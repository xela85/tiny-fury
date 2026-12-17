extends StaticBody2D
## Show-jumping obstacle (Pony world): a bar on two striped stands, a hedge,
## an oxer (two bars) or a little wall of painted blocks. It is SOLID: the pony
## is stopped (softly, no damage, nothing lost) if she does not jump over it.
## - Over it (hooves above its top when she passes its middle): a bright
##   "ding", sparkles and a star for her (once per obstacle).
## - Into it: a soft "tonk", the obstacle wobbles, a puff of dust. Try again
##   as many times as she wants.
## Origin on the ground at its middle. Painted, moved in code.

enum State { UP, CLEARED, KNOCKED }

## Thickness of the solid core (px): thin, so landing on top works too.
const CORE_WIDTH := 24.0
const BUMP_COOLDOWN := 0.5

## "bar", "hedge", "oxer" or "wall".
@export var kind := "bar"
## Height of its top above the ground (px).
@export var height := 90.0
## Distance between the two stands (px).
@export var width := 120.0

## Hooves this far below the top still count as over (the pony is long).
const Cull := preload("res://scripts/fx/cull.gd")
const TOLERANCE := 14.0
## She rides back this far behind it: it stands up again.
const RESET_DISTANCE := 260.0
const STAR_VALUE := 1
const POLE := Color("#e8304a")
const POLE_2 := Color("#fffaf0")
const FLAG_COLORS: Array[Color] = [Color("#e8304a"), Color("#ffd24a"), Color("#4fb3ff"), Color("#5fd36a")]
const STAND_PICTURE := preload("res://assets/ai/plein_air/stand.png")
const POLE_PICTURE := preload("res://assets/ai/plein_air/pole.png")
const HEDGE_PICTURE := preload("res://assets/ai/plein_air/hedge.png")
const BLOCK_PICTURE := preload("res://assets/ai/plein_air/block.png")
const INK := Color("#3a2638")

signal cleared
signal knocked

var state := State.UP
var star_given := false
var _prev_x := NAN
## 0..1 animations: the bar falling, the joy wiggle.
var _fall := 0.0
var _joy := 0.0
var _time := 0.0
var _player: Node2D


var _bump_cd := 0.0


func _ready() -> void:
	add_to_group(&"jump_obstacles")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(CORE_WIDTH, height)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -height / 2.0)
	add_child(collision)


## Pure: is she over the obstacle (her `feet_y` above its `top_y`, + tolerance)?
static func is_over(feet_y: float, top_y: float) -> bool:
	return feet_y <= top_y + TOLERANCE


## Pure: did she pass `x` going right between two frames?
static func crossed(prev_x: float, now_x: float, x: float) -> bool:
	return prev_x < x and now_x >= x


func top_y() -> float:
	return global_position.y - height


func _physics_process(delta: float) -> void:
	_time += delta
	_joy = maxf(0.0, _joy - delta * 1.5)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player == null:
		return
	_bump_cd -= delta
	var feet := _player.global_position + Vector2(0, 60)
	if not is_nan(_prev_x):
		if state != State.CLEARED and crossed(_prev_x, feet.x, global_position.x) and is_over(feet.y, top_y()):
			_clear()
		elif is_bumping(feet, global_position, height) and _bump_cd <= 0.0:
			_bump()
	_prev_x = feet.x
	if Cull.on_screen(self, width + 420.0):
		queue_redraw()


## Pure: is she pressed against the obstacle's side (feet below its top)?
static func is_bumping(feet: Vector2, base: Vector2, h: float) -> bool:
	return feet.y > base.y - h + TOLERANCE and absf(feet.x - base.x) < CORE_WIDTH / 2.0 + 62.0


func _bump() -> void:
	_bump_cd = BUMP_COOLDOWN
	_joy = 0.6
	_sfx("bar_knock")
	Fx.sparkle(global_position + Vector2(0, -height / 2.0), Color("#ffffff"), 8)
	knocked.emit()


func _clear() -> void:
	state = State.CLEARED
	_joy = 1.0
	var top := global_position + Vector2(0, -height - 30)
	Fx.sparkle(top, Color("#fff27a"), 24)
	_sfx("bar_clear")
	if not star_given:
		star_given = true
		if _player.has_method(&"add_star"):
			_player.call(&"add_star", STAR_VALUE)
		Fx.confetti(top, 24)
	cleared.emit()


func _sfx(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)


# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	var w := width / 2.0
	match kind:
		"hedge":
			_hedge(-w + 10.0, w - 10.0, height - 18.0)
			_stand(-w)
			_stand(w)
			_pole(-w, w, height, POLE_2, Color("#4fb3ff"))
		"oxer":
			_stand(-w)
			_stand(w)
			_stand(-w + 44.0)
			_stand(w + 44.0)
			_pole(-w + 44.0, w + 44.0, height, POLE, POLE_2)
			_pole(-w, w, height - 18.0, Color("#ffd24a"), POLE_2)
		"wall":
			_stand(-w)
			_stand(w)
			_wall(-w + 8.0, w - 8.0)
		_:
			_stand(-w)
			_stand(w)
			_pole(-w, w, height, POLE, POLE_2)
			_pole(-w, w, height * 0.45, Color("#4fb3ff"), POLE_2, 0.5)


## A wing stand: a white post with blue stripes and a little flag on top.
func _stand(x: float) -> void:
	var h := height + 26.0
	draw_texture_rect(STAND_PICTURE, Rect2(x - 14.0, -h, 28.0, h), false)
	var wave := 4.0 * sin(_time * 5.0 + x * 0.05) + 10.0 * _joy * sin(_time * 22.0)
	var c := FLAG_COLORS[posmod(int(x / 37.0 + height), FLAG_COLORS.size())]
	var tip := Vector2(x + 26.0, -h - 6.0 + wave * 0.3)
	draw_colored_polygon(PackedVector2Array([Vector2(x, -h - 14.0), tip, Vector2(x, -h + 2.0)]), c)
	draw_polyline(PackedVector2Array([Vector2(x, -h - 14.0), tip, Vector2(x, -h + 2.0)]), INK, 1.5)


## A striped pole from stand `x0` to `x1` at `h` px up (or lying on the grass).
func _pole(x0: float, x1: float, h: float, c1: Color, c2: Color, fall_scale := 1.0) -> void:
	var a := Vector2(x0, -h)
	var b := Vector2(x1, -h)
	if state == State.KNOCKED:
		# Falls: one end first, then it lies on the grass, rolled a bit forward.
		var t := _fall
		var land := Vector2(18.0 * fall_scale, -7.0)
		a = a.lerp(Vector2(x0, -7.0) + land, ease(clampf(t * 1.4, 0.0, 1.0), 2.0))
		b = b.lerp(Vector2(x1, -7.0) + land, ease(t, 2.0))
	elif _joy > 0.0:
		var wob := 5.0 * _joy * sin(_time * 30.0)
		a.y += wob
		b.y -= wob
	var dir := (b - a).normalized()
	var seg := a.distance_to(b) / 6.0
	var size := Vector2(POLE_PICTURE.get_size())
	draw_set_transform(a, dir.angle())
	for i in 6:
		draw_texture_rect_region(POLE_PICTURE, Rect2(seg * i, -8.0, seg, 16.0),
				Rect2(size.x / 6.0 * i, 0, size.x / 6.0, size.y), c1 if i % 2 == 0 else c2)
	draw_set_transform(Vector2.ZERO)

func _hedge(x0: float, x1: float, h: float) -> void:
	# It breathes a little in the breeze.
	var tall := (h + 4.0) * (1.0 + 0.04 * sin(_time * 2.0))
	draw_texture_rect(HEDGE_PICTURE, Rect2(x0, -tall, x1 - x0, tall), false)

## A little wall of painted blocks: they tumble when knocked.
func _wall(x0: float, x1: float) -> void:
	var rows := maxi(1, int(round(height / 30.0)))
	var bh := height / rows
	var cols := 3
	var bw := (x1 - x0) / cols
	for r in rows:
		for c in cols:
			var off := Vector2.ZERO
			var spin := 0.0
			if state == State.KNOCKED and r >= rows - 2:
				# The top rows tumble forward onto the grass.
				var t := ease(_fall, 2.0)
				off = Vector2(30.0 + 22.0 * c, (rows - r - 0.5) * bh - bh * 0.5) * t
				spin = (0.6 + 0.3 * c) * t
			var centre := Vector2(x0 + bw * (c + 0.5) + (bw * 0.5 if r % 2 else 0.0) - (bw * 0.25 if r % 2 else 0.0),
					-bh * (r + 0.5)) + off
			var col := POLE if (r + c) % 2 == 0 else POLE_2
			draw_set_transform(centre, spin)
			draw_texture_rect(BLOCK_PICTURE, Rect2(-bw * 0.5, -bh * 0.5, bw, bh), false, col)
	draw_set_transform(Vector2.ZERO)