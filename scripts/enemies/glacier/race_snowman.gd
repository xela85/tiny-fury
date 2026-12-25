extends Node2D
## A snowman standing on the run of the sled race. Jump over it, or blow it
## away (scream, or land on it). Bumping into it bursts it into snow and slows
## her down a little: `bumped`. Never a heart lost. Origin at its bottom.

signal bumped

const SledTrack := preload("res://scripts/fx/sled_track.gd")
const PICTURE := preload("res://assets/ai/glacier/race/snowman.png")
const SCALE := 0.46
## What touches her: his round belly and head, not his stick arms.
const HALF_WIDTH := 34.0
const HEIGHT := 112.0
const HER_HALF_WIDTH := 28.0
const PUSH := Vector2(-260, -430)

var track: SledTrack
## Where he stands on the run (px, see SledTrack.scroll).
var s := 0.0
var _gone := false
var _player: CharacterBody2D
var _t := 0.0


func _ready() -> void:
	add_to_group(&"enemies")
	_player = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	_follow()
	reset_physics_interpolation()


func _follow() -> void:
	var x := s - track.scroll
	position = track.position + Vector2(x, -track.height_at(x))
	rotation = track.slope_at(x) * 0.6 + 0.05 * sin(_t * 9.0)


func _physics_process(delta: float) -> void:
	if _gone:
		return
	if not is_instance_valid(track):
		queue_free()
		return
	_t += delta
	_follow()
	if s - track.scroll < -100.0:
		queue_free()
		return
	_check_player()


## Pure: does her box (feet at `feet`) touch him (bottom at `at`)?
static func touches(feet: Vector2, at: Vector2) -> bool:
	return absf(feet.x - at.x) < HALF_WIDTH + HER_HALF_WIDTH \
		and feet.y > at.y - HEIGHT and feet.y - 120.0 < at.y


func _check_player() -> void:
	if not is_instance_valid(_player) or _player.call(&"is_respawning"):
		return
	var feet := _player.global_position + Vector2(0, 60)
	if not touches(feet, global_position):
		return
	if _player.velocity.y > 0.0 and feet.y < global_position.y - HEIGHT * 0.45:
		_player.call(&"stomp_bounce", true)
	elif not _player.call(&"is_super_furious"):
		_player.velocity = PUSH
		bumped.emit()
	burst()


# --- Enemy contract (sonic scream) -------------------------------------------

func is_alive() -> bool:
	return not _gone


func push(_from: Vector2, _strength: float) -> void:
	pass


func pop(_from: Vector2 = Vector2.ZERO) -> void:
	burst()


## Pouf: only snow and his hat's sparkles.
func burst() -> void:
	if _gone:
		return
	_gone = true
	remove_from_group(&"enemies")
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = 26
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 36.0
	p.direction = Vector2(-0.4, -1)
	p.spread = 65.0
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 460.0
	p.gravity = Vector2(-300, 1200)
	p.scale_amount_min = 8.0
	p.scale_amount_max = 20.0
	p.color = Color("#f4fbff")
	get_parent().add_child(p)
	p.position = position + Vector2(0, -HEIGHT / 2.0)
	p.emitting = true
	get_tree().create_timer(1.3, false).timeout.connect(p.queue_free)
	Fx.sparkle(global_position + Vector2(0, -HEIGHT), Color("#a673ee"), 8)
	Fx.shake(4.0, 0.12)
	Sfx.play("plop")
	queue_free()


func _draw() -> void:
	var size := PICTURE.get_size() * SCALE
	draw_texture_rect(PICTURE, Rect2(Vector2(-size.x / 2.0, -size.y + 4.0), size), false)
