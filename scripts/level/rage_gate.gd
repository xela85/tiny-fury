extends StaticBody2D
## Wall of big boulders that blocks the way. Only the RAGE (B / K, full gauge)
## breaks it: touch it while furious and it bursts into rocks. A fury crystal
## (fury_gem.gd) just before it fills the gauge. Origin at the foot, centred.
## Drawn in code.

const Cull := preload("res://scripts/fx/cull.gd")
const PowerPrompt := preload("res://scripts/fx/power_prompt.gd")

signal broken_open

## The rage fades this long after a gate burst: the wall spends it.
const RAGE_LEFT := 0.6
const WIDTH := 104.0
## Taller than any jump (about 220 px, 255 px on the pony).
const HEIGHT := 320.0
## Reach of the furious heroine (px beyond the wall's side).
const TOUCH_MARGIN := 70.0
const ROCK := Color("#8c7b6c")
const ROCK_LIGHT := Color("#b8a794")
const ROCK_DARK := Color("#4f4338")
const CRACK_GLOW := Color("#ff5a2b")

var broken := false
var _time := 0.0
var _rocks: Array = []


func _ready() -> void:
	add_to_group(&"rage_gates")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH, HEIGHT)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -HEIGHT / 2.0)
	add_child(collision)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x)) + 7
	var y := 0.0
	while y < HEIGHT:
		var r := rng.randf_range(34.0, 46.0)
		_rocks.append([Vector2(rng.randf_range(-22.0, 22.0), -y - r * 0.75), r, rng.randf_range(0.0, 1.0)])
		y += r * 1.1
	var prompt := PowerPrompt.new()
	prompt.name = "PowerPrompt"
	prompt.kind = PowerPrompt.RAGE
	prompt.position = Vector2(0, -HEIGHT - 80.0)
	add_child(prompt)


## Pure: does a furious heroine at `player_pos` touch a gate at `gate_pos`?
static func touches(gate_pos: Vector2, player_pos: Vector2) -> bool:
	return absf(player_pos.x - gate_pos.x) <= WIDTH / 2.0 + TOUCH_MARGIN \
		and player_pos.y <= gate_pos.y + 40.0 and player_pos.y >= gate_pos.y - HEIGHT - 40.0


func _physics_process(delta: float) -> void:
	_time += delta
	if broken:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null and player.has_method(&"is_super_furious") and player.call(&"is_super_furious") \
			and touches(global_position, player.global_position):
		burst()
	elif _on_screen():
		queue_redraw()


func _on_screen() -> bool:
	return Cull.on_screen(self, HEIGHT)


func burst() -> void:
	if broken:
		return
	broken = true
	collision_layer = 0
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and "fury" in player:
		player.fury.shorten(RAGE_LEFT)
	var centre := global_position + Vector2(0, -HEIGHT / 2.0)
	Fx.confetti(centre, 70)
	Fx.sparkle(centre, Color("#ffb347"), 30)
	Fx.shake(14.0, 0.4)
	Fx.hitstop(0.08)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play_pitched", "ice_break", 0.55)
	broken_open.emit()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.5, 0.2), 0.25).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	for rock: Array in _rocks:
		var c: Vector2 = rock[0]
		var r: float = rock[1]
		draw_circle(c, r, ROCK_DARK)
		draw_circle(c, r - 4.0, ROCK)
		draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.4, ROCK_LIGHT)
		# Glowing crack: the rage will break it.
		var glow := 0.55 + 0.45 * sin(_time * 3.0 + float(rock[2]) * TAU)
		draw_polyline(PackedVector2Array([c + Vector2(-r * 0.4, -r * 0.1), c + Vector2(-r * 0.1, r * 0.1),
				c + Vector2(r * 0.1, -r * 0.1), c + Vector2(r * 0.4, r * 0.15)]),
				Color(CRACK_GLOW, glow), 3.5, true)
