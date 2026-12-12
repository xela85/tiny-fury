extends Area2D
## Checkpoint flag. The node's origin is on the ground, at the foot of the pole.
## When the heroine touches it the first time: the flag goes up with a little
## bounce, confetti and a sound, and she will reappear here after a fall or
## after losing all her hearts. Never blocks movement.

## First touch by the heroine. Hook for sounds / FX / save.
signal reached(checkpoint: Area2D)

const TEX_DOWN := preload("res://assets/sprites/tiles/jungle/decor/checkpoint_down.svg")
const TEX_UP := preload("res://assets/sprites/tiles/jungle/decor/checkpoint_up.svg")

## Generous trigger zone (px), standing on the ground above the origin.
const TRIGGER_SIZE := Vector2(110, 200)
## Must match the heroine's collision box height (Player.SIZE.y).
const PLAYER_HALF_HEIGHT := 60.0
## Respawn a bit above the ground so she never spawns inside a tile.
const RESPAWN_LIFT := 4.0
const CONFETTI_AMOUNT := 70

var active := false
var _flag: Sprite2D


func _ready() -> void:
	monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = TRIGGER_SIZE
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(0, -TRIGGER_SIZE.y / 2)
	add_child(collision)
	_flag = Sprite2D.new()
	_flag.name = "Flag"
	_flag.texture = TEX_DOWN
	# Bottom-centre of the 64x128 picture on the origin (pole at x = 16 px).
	_flag.centered = false
	_flag.offset = Vector2(-16, -128)
	add_child(_flag)
	body_entered.connect(_on_body_entered)


## Pure: where the heroine (body centre) reappears for a flag at `flag_position`.
static func respawn_point_for(flag_position: Vector2) -> Vector2:
	return flag_position + Vector2(0, -PLAYER_HALF_HEIGHT - RESPAWN_LIFT)


func respawn_point() -> Vector2:
	return respawn_point_for(global_position)


func _on_body_entered(body: Node2D) -> void:
	if active or not body.has_method(&"set_respawn_point"):
		return
	activate(body)


## Raises the flag and makes it the heroine's respawn point.
func activate(player: Node2D) -> void:
	if active:
		return
	active = true
	player.call(&"set_respawn_point", respawn_point())
	_flag.texture = TEX_UP
	_flag.scale = Vector2(0.6, 1.4)
	var tween := create_tween()
	tween.tween_property(_flag, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.confetti(global_position + Vector2(16, -110), CONFETTI_AMOUNT)
	Fx.sparkle(global_position + Vector2(16, -100))
	Fx.pop_text(global_position + Vector2(0, -170), "Drapeau !")
	play_sfx(self, &"checkpoint")
	reached.emit(self)


## Plays a sound through the `Sfx` autoload when it exists (it is optional, so
## levels still run in tests and before the audio work lands).
static func play_sfx(from: Node, sound: StringName) -> void:
	if not from.is_inside_tree():
		return
	var sfx := from.get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)
