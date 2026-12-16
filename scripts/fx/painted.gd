extends Node2D
## A painted character made in code, for enemies that have no scene sprite:
## AnimatedSprite2D (assets/ai/<name>) + sprite_juice.gd, which adds the
## cutout skeleton (enemy_rig.gd). Origin at the picture's feet; faces LEFT.

const Juice := preload("res://scripts/fx/sprite_juice.gd")

var sprite: AnimatedSprite2D


## `k` = size of one picture pixel in the game.
static func make(character: String, k: float) -> Node2D:
	var node: Node2D = (load("res://scripts/fx/painted.gd") as GDScript).new()
	node.call(&"build", character, k)
	return node


func build(character: String, k: float) -> void:
	name = "Painted"
	sprite = AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = load("res://assets/ai/%s/%s_ai_frames.tres" % [character, character])
	sprite.scale = Vector2(k, k)
	var height := sprite.sprite_frames.get_frame_texture(&"idle", 0).get_height()
	sprite.offset = Vector2(0, -height / 2.0)
	sprite.animation = &"idle"
	sprite.autoplay = "idle"
	add_child(sprite)
	var juice := Node2D.new()
	juice.set_script(Juice)
	juice.name = "Juice"
	add_child(juice)


## Plays an animation (idle, walk, roar, dizzy, hug or a painted mood).
func show_anim(anim: StringName, face_right := false) -> void:
	sprite.flip_h = face_right
	if sprite.animation != anim:
		sprite.play(anim)
