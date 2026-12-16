class_name Enemy
extends CharacterBody2D
## Shared base for every enemy (raptor, pterodactyl...). Enemies are
## cartoonish: they never "die", they POP in confetti.
##
## Expected children (see scenes/enemies/*.tscn):
## - `Visual/AnimatedSprite2D`: sprite facing LEFT, with a `squashed` animation.
## - `Hurtbox` (Area2D, mask = world/player layer 1): contact with the heroine.
##
## Contract used by the heroine's powers (e.g. the sonic scream):
## - every live enemy is in the group `&"enemies"`;
## - `pop(from_position)`, `push(from_position, strength)`, `is_alive()`.
##
## Subclasses implement `_move(delta)` and may override `_stomp_line()`,
## `_pop_fx()` and `_on_hit_player()`.

const Player := preload("res://scripts/player/player.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")

## Emitted when the enemy pops (before it frees itself).
signal popped(at: Vector2)

const GROUP := &"enemies"
const PLAYER_GROUP := &"player"
const POP_HITSTOP := 0.06
const POP_FREE_DELAY := 0.4
const POP_CONFETTI := 30
## "Pancake" squash of the Visual node when popped.
const POP_SQUASH := Vector2(1.4, 0.45)
## A push (scream) slows down by this many px/s every second.
const KNOCKBACK_DECAY := 900.0

## Knockback from `push()`, added to the enemy's own movement.
var knockback := Vector2.ZERO
var _popped := false

@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D
@onready var _hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	if _popped:
		return
	knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	_move(delta)
	_check_player_contact()


func is_alive() -> bool:
	return not _popped


## Pops the enemy: squashed sprite, confetti, a 60 ms hitstop, collisions
## off, the heroine is told (fury + `enemy_popped` signal), then it frees
## itself after POP_FREE_DELAY. Safe to call more than once.
func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	if _popped:
		return
	_popped = true
	remove_from_group(GROUP)
	velocity = Vector2.ZERO
	knockback = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	_hurtbox.set_deferred(&"monitoring", false)
	if _sprite.sprite_frames.has_animation(&"squashed"):
		_sprite.play(&"squashed")
	var centre := _centre()
	Fx.confetti(centre, POP_CONFETTI)
	Fx.pop_text(centre + Vector2(0, -40), "POP !")
	_pop_fx()
	Fx.hitstop(POP_HITSTOP)
	var player := find_player()
	if player != null:
		player.on_enemy_popped(global_position)
	popped.emit(global_position)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", POP_SQUASH, 0.08) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "modulate:a", 0.0, POP_FREE_DELAY - 0.08)
	tween.tween_callback(queue_free)


## Knockback away from `from_position` (px/s), e.g. the scream's shock wave.
func push(from_position: Vector2, strength: float) -> void:
	if _popped:
		return
	knockback = push_velocity(from_position, global_position, strength)


## Pure: knockback velocity pushing `at` away from `from_position`.
static func push_velocity(from_position: Vector2, at: Vector2, strength: float) -> Vector2:
	var dir := at - from_position
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT
	return dir.normalized() * strength


## Pure: does the heroine land ON the enemy (rather than bump into it)?
## She must be falling and her feet must be above the enemy's stomp line
## (`stomp_line_y`, a y offset from `enemy_pos`: the top part of its body).
static func is_stomp(player_pos: Vector2, player_vel_y: float, enemy_pos: Vector2,
		stomp_line_y: float, player_half_height := Player.SIZE.y / 2.0) -> bool:
	if player_vel_y <= 0.0:
		return false
	return player_pos.y + player_half_height <= enemy_pos.y + stomp_line_y


func find_player() -> Player:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(PLAYER_GROUP) as Player


## Contact with the heroine: super fury pops, a stomp pops and bounces her,
## anything else hurts her.
func _check_player_contact() -> void:
	if not _hurtbox.monitoring:
		return
	for body in _hurtbox.get_overlapping_bodies():
		var player := body as Player
		if player == null or player.is_respawning():
			continue
		if player.is_super_furious():
			pop(player.global_position)
		elif is_stomp(player.global_position, player.velocity.y, global_position, _stomp_line()):
			if _stomp_pops():
				pop(player.global_position)
			else:
				_on_stomp_resisted(player)
			player.stomp_bounce(Input.is_action_pressed(Actions.JUMP))
		elif player.take_hit(global_position):
			_on_hit_player(player)
		return


# --- Overridable --------------------------------------------------------------

func _move(_delta: float) -> void:
	pass


## y offset (from the origin) of the stomp line: the heroine's feet above it
## while she falls = stomp.
func _stomp_line() -> float:
	return 0.0


## False for an enemy a stomp cannot pop (spiked helmet): she just bounces off
## without harm and needs her scream (X).
func _stomp_pops() -> bool:
	return true


func _on_stomp_resisted(_player: Player) -> void:
	pass


## Centre of the enemy's body (confetti spot).
func _centre() -> Vector2:
	return global_position


## Extra pop effects (feathers...).
func _pop_fx() -> void:
	pass


func _on_hit_player(_player: Player) -> void:
	pass
