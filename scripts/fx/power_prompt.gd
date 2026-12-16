extends Node2D
## Wordless power teacher: a bubble with the pictogram of the button to press
## (X / J = scream, B / K = rage). Shown above an obstacle that needs the power
## while the heroine is near, until she has used that power once (per game
## session). Drawn in code; pad button or key cap by the device in use.

const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const HintSign := preload("res://scripts/level/hint_sign.gd")

const SCREAM := "scream"
const RAGE := "rage"
## Horizontal / vertical distance at which the bubble appears (px).
const SHOW_DISTANCE := 560.0
const SHOW_HEIGHT := 360.0
const BUBBLE := Rect2(-84, -48, 168, 96)
const PAPER := Color(1, 0.98, 0.9, 0.96)
const INK := Color("#2b1d3a")

## Powers already used in this game session: the bubble is not shown again.
static var learned: Dictionary = {}

@export var kind := SCREAM

var _player: Node2D
var _time := 0.0
var _shown := false


func _ready() -> void:
	visible = false
	z_index = 50
	if not Engine.is_editor_hint():
		InputSetup.device_changed.connect(queue_redraw)


## Pure: pad button name of a power.
static func button_for(power_kind: String) -> String:
	return "B" if power_kind == RAGE else "X"


## Pure: should the bubble show for this distance / state?
static func should_show(is_learned: bool, dx: float, dy: float) -> bool:
	return not is_learned and absf(dx) <= SHOW_DISTANCE and absf(dy) <= SHOW_HEIGHT


static func mark_learned(power_kind: String) -> void:
	learned[power_kind] = true


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		if _player != null:
			_connect(_player)
		return
	var d := _player.global_position - global_position
	var show_now := should_show(learned.has(kind), d.x, d.y)
	if show_now != _shown:
		_shown = show_now
		visible = show_now
		queue_redraw()
	if _shown:
		_time += delta
		scale = Vector2.ONE * (1.0 + 0.08 * sin(_time * 6.0))


func _connect(player: Node) -> void:
	var sig := &"super_fury_started" if kind == RAGE else &"screamed"
	var callable := mark_learned.bind(kind)
	if player.has_signal(sig) and not player.is_connected(sig, callable):
		player.connect(sig, callable)


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = INK
	box.set_border_width_all(4)
	box.set_corner_radius_all(26)
	draw_style_box(box, BUBBLE)
	# Tail pointing at the obstacle below.
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 46), Vector2(14, 46), Vector2(0, 68)]), PAPER)
	draw_polyline(PackedVector2Array([Vector2(-14, 46), Vector2(0, 68), Vector2(14, 46)]), INK, 4.0, true)
	var button := button_for(kind)
	var c := Vector2(-34, 0)
	var colour := HintSign.button_color(button)
	if not ButtonGlyph.draw_key(self, button, c, 24.0, colour):
		draw_circle(c, 31.0, INK)
		draw_circle(c, 26.0, colour)
		draw_string(ThemeDB.fallback_font, c + Vector2(-12, 12), button,
				HORIZONTAL_ALIGNMENT_CENTER, 24, 34, Color.WHITE)
	var p := Vector2(38, 0)
	if kind == RAGE:
		# Flame.
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -34), p + Vector2(22, -4),
				p + Vector2(14, 28), p + Vector2(-14, 28), p + Vector2(-22, -4), p + Vector2(-8, -12)]),
				Color("#ff6a2b"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(11, 8),
				p + Vector2(0, 24), p + Vector2(-11, 8)]), Color("#ffe14d"))
	else:
		# Sound waves.
		for i in 3:
			var r := 12.0 + 12.0 * i
			draw_arc(p + Vector2(-18, 0), r, -0.8, 0.8, 12, INK, 5.0, true)
