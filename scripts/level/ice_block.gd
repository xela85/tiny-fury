extends StaticBody2D
## Cracked ice block (Banquise): solid until the heroine screams at it (X) or
## bumps it from below with her head, then it shatters into shards with a
## crystal "tiling!". Blocks sharing the same `chain` (> 0) shatter together,
## one after the other (a whole wall breaks from one scream). Origin at the
## top-left of the 64 x 64 tile. Drawn in code.

signal shattered

const Scream := preload("res://scripts/player/scream.gd")

const SIZE := 64.0
## Delay between two blocks of the same chain (s per tile of distance).
const CHAIN_DELAY := 0.04
## The head-bump sensor under the block is this much narrower on each side,
## so standing against a wall never counts as a bump.
const BUMP_INSET := 12.0
const BUMP_HEIGHT := 12.0
const FILL := Color(0.78, 0.93, 1.0, 0.78)
const SHINE := Color(1, 1, 1, 0.75)
const EDGE := Color("#4aa3d8")
const CRACK := Color("#2b6f9e")
const SHARD_COLOR := Color("#c8f0ff")

## Blocks with the same chain number (> 0) break together.
@export var chain := 0

var broken := false
var _shards: CPUParticles2D


func _ready() -> void:
	add_to_group(&"ice_blocks")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SIZE, SIZE)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(SIZE, SIZE) / 2.0
	add_child(collision)
	var bump := Area2D.new()
	bump.name = "BumpSensor"
	bump.monitorable = false
	var bump_shape := RectangleShape2D.new()
	bump_shape.size = Vector2(SIZE - 2.0 * BUMP_INSET, BUMP_HEIGHT)
	var bump_collision := CollisionShape2D.new()
	bump_collision.shape = bump_shape
	bump_collision.position = Vector2(SIZE / 2.0, SIZE + BUMP_HEIGHT / 2.0 - 2.0)
	bump.add_child(bump_collision)
	add_child(bump)
	bump.body_entered.connect(_on_bump)


func _physics_process(_delta: float) -> void:
	if broken:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null or not ("scream" in player):
		return
	var scream: Scream = player.get(&"scream")
	if scream == null or not scream.is_active():
		return
	if hit_by_scream(player.global_position, int(player.get(&"facing")), centre(), scream.reach()):
		shatter()


func centre() -> Vector2:
	return global_position + Vector2(SIZE, SIZE) / 2.0


## Pure: does a scream shouted from `origin` towards `facing` that reaches
## `reach` px touch a block centred on `block_centre`? Its near edge counts.
static func hit_by_scream(origin: Vector2, facing: int, block_centre: Vector2, reach: float) -> bool:
	return Scream.in_wave(origin, facing, block_centre, reach + SIZE / 2.0)


## Pure: is a body centred at `body_y` coming from below a block whose
## bottom edge is at `bottom_y`?
static func is_bump_from_below(body_y: float, bottom_y: float) -> bool:
	return body_y > bottom_y


func _on_bump(body: Node2D) -> void:
	if broken or not body.is_in_group(&"player"):
		return
	if is_bump_from_below(body.global_position.y, global_position.y + SIZE):
		shatter()


## Breaks this block (and its chain): shards, sparkles, a crystal sound.
func shatter() -> void:
	if broken:
		return
	broken = true
	($CollisionShape2D as CollisionShape2D).set_deferred(&"disabled", true)
	_burst()
	shattered.emit()
	if chain <= 0 or not is_inside_tree():
		return
	for other in get_tree().get_nodes_in_group(&"ice_blocks"):
		if other == self or other.get(&"chain") != chain or other.get(&"broken"):
			continue
		var tiles := (other as Node2D).global_position.distance_to(global_position) / SIZE
		get_tree().create_timer(CHAIN_DELAY * tiles, false).timeout.connect(other.shatter)


func _burst() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.12)
	if not is_inside_tree():
		return
	_shards = CPUParticles2D.new()
	_shards.name = "Shards"
	_shards.one_shot = true
	_shards.amount = 14
	_shards.lifetime = 0.8
	_shards.explosiveness = 0.95
	_shards.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_shards.emission_rect_extents = Vector2(SIZE, SIZE) / 2.5
	_shards.direction = Vector2.UP
	_shards.spread = 70.0
	_shards.initial_velocity_min = 220.0
	_shards.initial_velocity_max = 480.0
	_shards.angular_velocity_min = -540.0
	_shards.angular_velocity_max = 540.0
	_shards.gravity = Vector2(0, 1400)
	_shards.scale_amount_min = 6.0
	_shards.scale_amount_max = 13.0
	_shards.color = SHARD_COLOR
	get_parent().add_child(_shards)
	_shards.global_position = centre()
	_shards.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(_shards.queue_free)
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null:
		fx.call(&"sparkle", centre(), Color("#bff4ff"), 10)
		fx.call(&"shake", 3.0, 0.08)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		sfx.call(&"play", "ice_break", 0.15)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, Vector2(SIZE, SIZE))
	draw_rect(r.grow(-2), FILL)
	# Shine: a light band along the top-left edges and a glint.
	draw_rect(Rect2(5, 5, SIZE - 14, 6), SHINE)
	draw_rect(Rect2(5, 5, 6, SIZE - 14), SHINE)
	draw_line(Vector2(42, 14), Vector2(52, 24), Color(1, 1, 1, 0.9), 3.0, true)
	draw_rect(r.grow(-2), EDGE, false, 4.0)
	# Big, easy-to-see cracks (a different pattern per position).
	var seed_value := int(global_position.x / SIZE) * 7 + int(global_position.y / SIZE) * 3
	var start := Vector2(18.0 + float(seed_value % 3) * 10.0, 2.0)
	var crack := PackedVector2Array([start, start + Vector2(10, 16), start + Vector2(2, 30),
			start + Vector2(14, 44), start + Vector2(8, SIZE - 4)])
	draw_polyline(crack, CRACK, 3.0, true)
	draw_line(crack[2], crack[2] + Vector2(18, 4), CRACK, 2.5, true)
	draw_line(crack[3], crack[3] + Vector2(-12, 8), CRACK, 2.0, true)
