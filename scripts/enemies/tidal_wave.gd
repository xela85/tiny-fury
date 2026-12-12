extends Node2D
## A big wave sweeping over the arena floor (Crab King). Origin = on the
## ground at the START edge. First a telegraph (blue band + "Vague !"), then it
## rolls to the other edge. It never hurts: it splashes the heroine away if she
## stays on the ground (jump over it!), and washes the boss off his feet.

signal washed(boss: Node2D)

@export var direction := 1
@export var length := 1920.0
@export var warn_time := 1.4
@export var speed := 560.0
const HEIGHT := 150.0
const REACH := 90.0

var boss: Node2D
var player: CharacterBody2D
var _t := 0.0
var _boss_washed := false
var _player_splashed := false


func _physics_process(delta: float) -> void:
	_t += delta
	var travelled := wave_x(_t, warn_time, speed)
	if travelled > length + 200.0:
		queue_free()
		return
	var x := global_position.x + direction * travelled
	if _t > warn_time:
		_check(x)
	queue_redraw()


## Pure: how far the wave front has rolled `t` seconds after being made.
static func wave_x(t: float, warn: float, spd: float) -> float:
	return maxf(t - warn, 0.0) * spd


## Pure: is something standing on the floor at `x` caught by a wave at `wave_x`?
static func catches(wave_front_x: float, x: float, feet_above_ground: float, reach := REACH) -> bool:
	return absf(x - wave_front_x) <= reach and feet_above_ground < HEIGHT * 0.5


func _check(x: float) -> void:
	if is_instance_valid(boss) and not _boss_washed and boss.has_method(&"stun_now") \
			and catches(x, boss.global_position.x, global_position.y - boss.global_position.y):
		if boss.call(&"stun_now"):
			_boss_washed = true
			Fx.pop_text(boss.global_position + Vector2(0, -260), "PLOUF !", Color("#3bd1ff"))
			Fx.confetti(boss.global_position + Vector2(0, -150), 30)
			washed.emit(boss)
	if is_instance_valid(player) and not _player_splashed \
			and catches(x, player.global_position.x, global_position.y - (player.global_position.y + 60.0)):
		_player_splashed = true
		player.velocity = Vector2(direction * 520.0, -420.0)
		Fx.pop_text(player.global_position + Vector2(0, -120), "Splash !", Color("#8ee3ff"))
		Fx.sparkle(player.global_position, Color("#8ee3ff"), 25)


func _draw() -> void:
	var blue := Color("#3bb6ff")
	if _t <= warn_time:
		# Telegraph: a pulsing band on the start edge.
		var pulse := 0.5 + 0.5 * sin(_t * 12.0)
		draw_rect(Rect2(Vector2(-60 if direction > 0 else -20, -HEIGHT), Vector2(80, HEIGHT)),
				Color(blue, 0.25 + 0.3 * pulse))
		draw_string(ThemeDB.fallback_font, Vector2(-40, -HEIGHT - 20), "Vague !" , HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#ffffff"))
		return
	var x := direction * wave_x(_t, warn_time, speed)
	var pts := PackedVector2Array([Vector2(x - direction * 220.0, 0)])
	for i in 9:
		var k := i / 8.0
		var px := x - direction * 220.0 * (1.0 - k)
		pts.append(Vector2(px, -HEIGHT * sin(k * PI * 0.5) * (1.0 + 0.06 * sin(_t * 18.0 + i))))
	pts.append(Vector2(x + direction * 30.0, -HEIGHT * 0.35))
	pts.append(Vector2(x + direction * 30.0, 0))
	draw_colored_polygon(pts, Color(blue, 0.8))
	draw_polyline(pts, Color("#ffffff"), 6.0, true)
