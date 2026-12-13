extends Area2D
## Secret room: a fake wall (a TileMapLayer drawn in front, without collision)
## hides a little room. When the heroine walks in, the fake wall fades away
## with sparkles and a happy sound, and stays see-through. Origin at the
## top-left of the zone.

signal revealed

## The node that hides the room (usually a `Foreground` TileMapLayer).
@export var cover_path: NodePath
## Zone (px) that reveals the room, from the origin.
@export var size := Vector2(256, 256)
## Opacity of the fake wall once found (a hint of it stays visible).
const REVEALED_ALPHA := 0.15
const FADE_TIME := 0.4

var found := false


func _ready() -> void:
	monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = size / 2.0
	add_child(collision)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if found or not body.is_in_group(&"player"):
		return
	found = true
	var cover := get_node_or_null(cover_path) as CanvasItem
	if cover != null:
		create_tween().tween_property(cover, "modulate:a", REVEALED_ALPHA, FADE_TIME)
	Fx.sparkle(global_position + size / 2.0, Color("#fff27a"), 30)
	Fx.pop_text(global_position + Vector2(size.x / 2.0, 0), "!", Color("#7cf7ff"))
	Sfx.play("checkpoint")
	revealed.emit()
