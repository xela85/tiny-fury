extends Node2D
## The thunderstorm the Nuagosaure rides in the last act. Origin = his feet,
## sunk in the top of the cloud; the cloud hangs below. Made of painted clouds
## tinted like slate, breathing, with little sparks running over it. Each ram
## tears a few puffs off.

const CLOUD := preload("res://assets/ai/plein_air/cloud.png")
const DARK := Color(0.42, 0.42, 0.62)
const MID := Color(0.56, 0.56, 0.78)
const LIGHT := Color(0.7, 0.7, 0.92)
const SPARK := Color("#fff3a0")
## [centre, scale, tint, act of the ram that tears it off (0 = stays)].
const PUFFS := [
	[Vector2(-150, 60), 1.25, DARK, 1], [Vector2(150, 55), 1.25, DARK, 1],
	[Vector2(0, 50), 1.6, DARK, 0],
	[Vector2(-120, 125), 1.05, MID, 2], [Vector2(125, 130), 1.05, MID, 2],
	[Vector2(0, 105), 1.45, MID, 0],
	[Vector2(-55, 150), 0.8, LIGHT, 0], [Vector2(65, 155), 0.75, LIGHT, 0],
]

var _puffs: Array[Sprite2D] = []
var _time := 0.0
var _spark_left := 0.0
var _spark := PackedVector2Array()


func _ready() -> void:
	for p: Array in PUFFS:
		var s := Sprite2D.new()
		s.texture = CLOUD
		s.position = p[0]
		s.scale = Vector2.ONE * float(p[1])
		s.modulate = p[2]
		add_child(s)
		_puffs.append(s)
	var sparks := Node2D.new()
	sparks.name = "Sparks"
	sparks.draw.connect(_draw_spark.bind(sparks))
	add_child(sparks)


func _process(delta: float) -> void:
	_time += delta
	for i in _puffs.size():
		if is_instance_valid(_puffs[i]):
			var k := 1.0 + 0.035 * sin(_time * 2.2 + i * 1.3)
			_puffs[i].scale = Vector2(k, 2.0 - k) * float(PUFFS[i][1])
	_spark_left -= delta
	if _spark_left < -0.7:
		crackle()
	get_node(^"Sparks").queue_redraw()


## A small zigzag spark over the cloud.
func crackle() -> void:
	_spark_left = 0.35
	_spark.clear()
	var x := randf_range(-170.0, 60.0)
	for i in 6:
		_spark.append(Vector2(x + i * 24.0, 90.0 + (26.0 if i % 2 == 0 else -22.0) + randf_range(-10.0, 10.0)))


func _draw_spark(on: Node2D) -> void:
	if _spark_left <= 0.0 or _spark.size() < 2:
		return
	var a := clampf(_spark_left / 0.35, 0.0, 1.0)
	on.draw_polyline(_spark, Color(1.0, 0.75, 0.25, 0.45 * a), 13.0, true)
	on.draw_polyline(_spark, Color(SPARK, a), 5.0, true)


## Ram number `n`: its puffs fly off and fade.
func lose_puffs(n: int) -> void:
	for i in _puffs.size():
		if PUFFS[i][3] == n:
			_fly_off(i, 0.6)


## The storm bursts: everything flies away, turning white.
func burst() -> void:
	set_process(false)
	_spark_left = 0.0
	get_node(^"Sparks").queue_redraw()
	for i in _puffs.size():
		_fly_off(i, 0.9)
	create_tween().tween_callback(queue_free).set_delay(1.0)


func _fly_off(i: int, time: float) -> void:
	var s := _puffs[i]
	if not is_instance_valid(s) or s.has_meta(&"gone"):
		return
	s.set_meta(&"gone", true)
	var out := (s.position - Vector2(0, 110)).normalized() * 420.0
	if out.length() < 1.0:
		out = Vector2(0, -420)
	var t := s.create_tween().set_parallel(true)
	t.tween_property(s, "position", s.position + out, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate", Color(1, 1, 1, 0), time)
