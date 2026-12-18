extends Node2D
## A big star carried by a flying enemy (a krakoukass) on a little string.
## It can't be taken while carried; when the enemy pops (stomp or scream) the
## star floats down to the ground below and can be picked up. A secret that
## is in plain sight. Child of a level: the enemy is spawned by level.gd.

## Name of the enemy marker (= enemy node under `Enemies`).
const Cull := preload("res://scripts/fx/cull.gd")
@export var enemy_name := "Krakoukass1"
## The star (a pickups/star.tscn instance), relative to this node.
@export var star_path: NodePath

## The star hangs this far under the enemy (px).
const HANG := 90.0
## Floats down at this speed (px/s).
const DROP_SPEED := 260.0
## Rests this far above the ground it lands on (px).
const REST_HEIGHT := 70.0
const STRING_COLOR := Color("#fff3c4")

var enemy: Node2D
var star: Area2D
var dropped := false


## Pure: where the star rests once dropped from `from`, with ground (if any)
## found at `ground_y` below.
static func landing_point(from: Vector2, ground_y: float, has_ground: bool) -> Vector2:
	if not has_ground:
		return from
	return Vector2(from.x, maxf(from.y, ground_y - REST_HEIGHT))


func _ready() -> void:
	star = get_node_or_null(star_path) as Area2D
	z_index = 2
	_hook.call_deferred()


func _hook() -> void:
	enemy = get_parent().get_node_or_null(NodePath("Enemies/" + enemy_name)) as Node2D
	if star == null:
		return
	if enemy == null:
		dropped = true
		return
	star.set_deferred(&"monitoring", false)
	if enemy.has_signal(&"popped"):
		enemy.connect(&"popped", _on_popped)


func _physics_process(_delta: float) -> void:
	if Cull.on_screen(self, 600.0):
		queue_redraw()
	if dropped or star == null or not is_instance_valid(enemy):
		return
	star.global_position = enemy.global_position + Vector2(0, HANG)


func _on_popped(at: Vector2) -> void:
	if dropped or star == null:
		return
	dropped = true
	var from := at + Vector2(0, HANG)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 3000), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var to := landing_point(from, (hit["position"] as Vector2).y if not hit.is_empty() else 0.0, not hit.is_empty())
	star.global_position = from
	var tween := star.create_tween()
	tween.tween_property(star, "global_position", to, maxf(0.2, (to.y - from.y) / DROP_SPEED)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: star.monitoring = true)
	Fx.pop_text(from + Vector2(0, -40), "!", Color("#fff27a"))


func _draw() -> void:
	if dropped or star == null or not is_instance_valid(enemy):
		return
	draw_line(to_local(enemy.global_position + Vector2(0, 20)), to_local(star.global_position), STRING_COLOR, 3.0, true)
