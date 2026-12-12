extends Area2D
## Static "spiky bush" hazard: touching it costs the heroine one heart
## (knockback + invincibility handled by the player). Placeholder drawn in code.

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
	var w := SIZE.x / 2
	var h := SIZE.y
	# Thorns
	var spikes := PackedVector2Array()
	var count := 7
	for i in count + 1:
		var x := -w + SIZE.x * i / count
		spikes.append(Vector2(x, -h * 0.55))
		if i < count:
			spikes.append(Vector2(x + SIZE.x / count / 2, -h - 6))
	spikes.append(Vector2(w, 0))
	spikes.append(Vector2(-w, 0))
	# Dark cartoon outline (same ink as the jungle tiles) so it reads as a
	# hazard against the green background, then the shapes on top.
	var outline := spikes.duplicate()
	outline.append(spikes[0])
	draw_colored_polygon(spikes, Color("#e3ef7a"))
	draw_polyline(outline, INK, 4.0, true)
	draw_circle(Vector2(-18, -14), 18.0 + 3.0, INK)
	draw_circle(Vector2(18, -14), 18.0 + 3.0, INK)
	draw_circle(Vector2(0, -22), 20.0 + 3.0, INK)
	# Round leafy body
	draw_circle(Vector2(-18, -14), 18.0, Color("#3fa34d"))
	draw_circle(Vector2(18, -14), 18.0, Color("#3fa34d"))
	draw_circle(Vector2(0, -22), 20.0, Color("#4cbb5a"))
	# Grumpy cartoon eyes
	draw_circle(Vector2(-8, -24), 3.0, Color.BLACK)
	draw_circle(Vector2(8, -24), 3.0, Color.BLACK)
	draw_line(Vector2(-14, -32), Vector2(-4, -29), Color.BLACK, 2.0)
	draw_line(Vector2(14, -32), Vector2(4, -29), Color.BLACK, 2.0)
