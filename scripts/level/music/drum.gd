extends StaticBody2D
## Bouncy drum (Music world): a big round drum standing on the ground. When
## she lands on its skin it goes "boum" and throws her very high (about 8
## tiles, much more than a jump), over tall walls of the level. The skin
## wobbles, a ring of sound flies out. No button needed: landing is enough.
## Origin at the middle of its foot. Drawn in code.

const Beat := preload("res://scripts/level/music/beat.gd")
const Cull := preload("res://scripts/fx/cull.gd")

signal boomed

const WIDTH := 140.0
const HEIGHT := 72.0
## Vertical speed she gets from the skin (px/s, up).
const BOUNCE_VELOCITY := -1500.0
const WOBBLE_TIME := 0.4
const RING_TIME := 0.5
const BODY := Color("#e8484f")
const BODY_DARK := Color("#b02a3a")
const RIM := Color("#ffd23f")
const SKIN := Color("#fff6e0")
const CORD := Color("#fff1c9")

var _wobble := 0.0
var _ring := 0.0
var _was_on := false
var _time := 0.0


func _ready() -> void:
	add_to_group(&"drums")
	# After her own physics step: the bounce is not undone by her jump code.
	process_physics_priority = 10
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH, HEIGHT)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -HEIGHT / 2.0)
	add_child(collision)


## Pure: highest point (px above the skin) a bounce reaches.
static func bounce_height(gravity := 2200.0) -> float:
	return BOUNCE_VELOCITY * BOUNCE_VELOCITY / (2.0 * gravity)


func _physics_process(delta: float) -> void:
	_time += delta
	_wobble = maxf(0.0, _wobble - delta)
	_ring = maxf(0.0, _ring - delta)
	var player := Beat.player_of(get_tree())
	var on := false
	if player != null:
		var top := global_position.y - HEIGHT
		on = Beat.stands_on(Beat.feet_of(player), player.is_on_floor(), global_position.x - WIDTH / 2.0,
				global_position.x + WIDTH / 2.0, top)
		if on and not _was_on:
			bounce(player)
	_was_on = on
	if Cull.on_screen(self, 420.0):
		queue_redraw()


func bounce(player: CharacterBody2D) -> void:
	if player.has_method(&"launch"):
		player.call(&"launch", BOUNCE_VELOCITY)
	else:
		player.velocity.y = BOUNCE_VELOCITY
	_wobble = WOBBLE_TIME
	_ring = RING_TIME
	Fx.shake(3.0, 0.12)
	Fx.sparkle(global_position + Vector2(0, -HEIGHT), RIM, 12)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "drum_boom")
	boomed.emit()


func _draw() -> void:
	var w := WIDTH / 2.0
	var squash := sin(_wobble / WOBBLE_TIME * PI * 3.0) * 8.0 * (_wobble / WOBBLE_TIME)
	var top := -HEIGHT + squash
	var pulse := Beat.pulse(_time)
	# Body: a rounded box, darker at the bottom.
	draw_rect(Rect2(-w - 4, top - 2, WIDTH + 8, -top + 4), Beat.EDGE)
	draw_rect(Rect2(-w, top, WIDTH, -top), BODY)
	draw_rect(Rect2(-w, -18, WIDTH, 18), BODY_DARK)
	# Zig-zag cords.
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(Vector2(-w + i * WIDTH / 8.0, (top + 14) if i % 2 == 0 else -14.0))
	draw_polyline(pts, CORD, 4.0)
	# Gold rims.
	draw_rect(Rect2(-w - 6, top - 4, WIDTH + 12, 12), Beat.EDGE)
	draw_rect(Rect2(-w - 4, top - 2, WIDTH + 8, 8), RIM)
	draw_rect(Rect2(-w - 6, -12, WIDTH + 12, 12), Beat.EDGE)
	draw_rect(Rect2(-w - 4, -10, WIDTH + 8, 8), RIM)
	# Skin: an ellipse seen from slightly above, with a "hit me" glow on the beat.
	var skin := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		skin.append(Vector2(cos(a) * (w - 2), top - 4 + sin(a) * 12.0))
	draw_colored_polygon(skin, SKIN.lerp(Color.WHITE, pulse * 0.5))
	draw_polyline(skin + PackedVector2Array([skin[0]]), Beat.EDGE, 3.0)
	if _ring > 0.0:
		var k := 1.0 - _ring / RING_TIME
		draw_arc(Vector2(0, top - 4), 40.0 + k * 140.0, PI * 1.05, PI * 1.95, 18, Color(RIM, 1.0 - k), 6.0)
		draw_arc(Vector2(0, top - 4), 20.0 + k * 100.0, PI * 1.1, PI * 1.9, 14, Color(SKIN, 1.0 - k), 4.0)
