extends StaticBody2D
## One of the four big drums of the Maestro's stage (Music world boss).
## Each one has its own colour, its own shape painted on the front (circle,
## star, triangle, square) and its own note: the child can tell them apart
## by eye as well as by ear. She plays it by landing on it. When the
## Maestro plays it, it lights up and hops by itself. While he plays, the
## drums are asleep (dimmed): her landings only make a soft thud.
## Origin at the middle of its foot. Drawn in code.

const Beat := preload("res://scripts/level/music/beat.gd")

## She landed on it.
signal pressed(index: int)

const WIDTH := 150.0
const HEIGHT := 84.0
const LIGHT_TIME := 0.55
## Colour, shape and note of each drum, left to right.
const COLORS: Array[Color] = [Color("#ff4d5e"), Color("#ffd23f"), Color("#4cc35a"), Color("#3b9bff")]
const SHAPES: Array[String] = ["circle", "star", "triangle", "square"]
## Degrees of the pentatonic scale: C, E, G, high C (a happy arpeggio).
const DEGREES: Array[int] = [0, 2, 3, 5]

@export var index := 0
## Awake: her landings play the note. Asleep (he is playing): a soft thud.
var awake := false
var _light := 0.0
var _was_on := false
var _time := 0.0


func _ready() -> void:
	add_to_group(&"music_pads")
	process_physics_priority = 10
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH, HEIGHT)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -HEIGHT / 2.0)
	add_child(collision)


func color() -> Color:
	return COLORS[index % COLORS.size()]


func top() -> Vector2:
	return global_position + Vector2(0, -HEIGHT)


## Lights up and sings (the Maestro plays it, or she did while awake).
func ring() -> void:
	_light = LIGHT_TIME
	Beat.play_note(get_tree(), DEGREES[index % DEGREES.size()])
	Fx.sparkle(top() + Vector2(0, -10), color(), 14)


func is_lit() -> bool:
	return _light > 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	_light = maxf(0.0, _light - delta)
	var player := Beat.player_of(get_tree())
	var on := false
	if player != null:
		on = Beat.stands_on(Beat.feet_of(player), player.is_on_floor(), global_position.x - WIDTH / 2.0,
				global_position.x + WIDTH / 2.0, top().y)
		if on and not _was_on:
			press()
	_was_on = on
	queue_redraw()


## She lands on it (tests call it directly).
func press() -> void:
	if awake:
		ring()
	else:
		var sfx := get_node_or_null(^"/root/Sfx")
		if sfx != null and sfx.has_method(&"play_pitched"):
			sfx.call(&"play_pitched", "land", 0.8)
	pressed.emit(index)


func _draw() -> void:
	var col := color()
	var k := _light / LIGHT_TIME
	var hop := -sin(k * PI) * 10.0
	var dim := 0.0 if awake or k > 0.0 else 0.2
	var body := col.darkened(dim)
	var w := WIDTH / 2.0
	var r := Rect2(-w, -HEIGHT + hop, WIDTH, HEIGHT - hop)
	if k > 0.0:
		draw_circle(Vector2(0, -HEIGHT + hop), 80.0 + 20.0 * k, Color(col, 0.3 * k))
	draw_rect(r.grow(4.0), Beat.EDGE)
	draw_rect(r, body)
	draw_rect(Rect2(-w, -14, WIDTH, 14), body.darkened(0.25))
	# Skin on top.
	var skin := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		skin.append(Vector2(cos(a) * (w - 2), -HEIGHT + hop - 4 + sin(a) * 13.0))
	draw_colored_polygon(skin, Color("#fff6e0").lerp(col.lightened(0.6), k))
	draw_polyline(skin + PackedVector2Array([skin[0]]), Beat.EDGE, 3.0)
	# Its shape, big and white-rimmed on the front.
	var c := Vector2(0, -HEIGHT / 2.0 + hop + 6.0)
	draw_shape(self, SHAPES[index % SHAPES.size()], c, 24.0 + 6.0 * k, Color.WHITE, 6.0)
	draw_shape(self, SHAPES[index % SHAPES.size()], c, 24.0 + 6.0 * k, col.lightened(0.55 + 0.35 * k), 0.0)


## Draws shape `shape` ("circle", "star", "triangle", "square") centred on
## `c` (radius `r`); `grow` > 0 draws a rim that much bigger.
static func draw_shape(item: CanvasItem, shape: String, c: Vector2, r: float, col: Color, grow := 0.0) -> void:
	r += grow / 2.0
	match shape:
		"circle":
			item.draw_circle(c, r, col)
		"square":
			item.draw_rect(Rect2(c - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), col)
		"triangle":
			item.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.1), c + Vector2(r, r * 0.75),
					c + Vector2(-r, r * 0.75)]), col)
		_:
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r * 1.15 if i % 2 == 0 else r * 0.5))
			item.draw_colored_polygon(pts, col)
