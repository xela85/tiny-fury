extends Area2D
## Static "spiky bush" hazard: touching it costs the heroine one heart
## (knockback + invincibility handled by the player). Painted sprite (tools/paint/pickups_hazards.py).

const TEXTURE := preload("res://assets/sprites/tiles/jungle/painted/spiky_bush.png")
const SIZE := Vector2(72, 44)
const INK := Color("#2b1a12")


func _ready() -> void:
	var shape := RectangleShape2D.new()
	# Slightly smaller than the drawing: forgiving hitbox.
	shape.size = SIZE * Vector2(0.8, 0.75)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -shape.size.y / 2)
	add_child(collision)
	monitorable = false


## Checked every frame (not only on body_entered) so a heroine still standing
## in the bush gets hurt again once her invincibility ends.
func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body.has_method(&"take_hit"):
			body.call(&"take_hit", global_position)


func _draw() -> void:
	# Painted bush with big pink thorns, standing on y = 0, plus grumpy eyes.
	var size := TEXTURE.get_size()
	draw_texture(TEXTURE, Vector2(-size.x / 2.0, -size.y))
	for side in [-1.0, 1.0]:
		draw_circle(Vector2(side * 10, -30), 6.0, Color.WHITE)
		draw_circle(Vector2(side * 9, -29), 3.0, INK)
		draw_line(Vector2(side * 18, -40), Vector2(side * 4, -36), INK, 3.0, true)
