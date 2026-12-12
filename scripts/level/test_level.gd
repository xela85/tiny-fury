extends Node2D
## Test level built in code: a floor and a few platforms to try movement.
## Real levels will be authored as scenes (TileMapLayer) in step 3.

const Player := preload("res://scripts/player/player.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")
const SpikyBush := preload("res://scripts/hazards/spiky_bush.gd")

const SPAWN := Vector2(120, 480)
const PLATFORMS: Array[Rect2] = [
	Rect2(-400, 600, 4000, 300),
	Rect2(500, 460, 260, 32),
	Rect2(850, 340, 260, 32),
	Rect2(1250, 460, 260, 32),
	Rect2(1700, 380, 400, 32),
	Rect2(-440, -200, 40, 1100),
	Rect2(3600, -200, 40, 1100),
]

## Left of the spawn so the autoplay run (going right) never touches it.
const BUSH_POSITION := Vector2(-180, 600)

## Below this the heroine has fallen out of the level and respawns.
@export var fall_limit_y := 1400.0

var player: Player


func _ready() -> void:
	for rect in PLATFORMS:
		add_child(_make_platform(rect))
	player = PlayerScene.instantiate() as Player
	player.name = "Player"
	player.position = SPAWN
	add_child(player)
	player.set_respawn_point(SPAWN)
	var bush := SpikyBush.new()
	bush.name = "SpikyBush"
	bush.position = BUSH_POSITION
	add_child(bush)
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	player.add_child(cam)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(player) and player.global_position.y > fall_limit_y:
		player.fall_out()


func _make_platform(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	var half := rect.size / 2
	var grass := Polygon2D.new()
	grass.color = Color("#5cbf3a")
	grass.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, -half.y + 14), Vector2(-half.x, -half.y + 14),
	])
	var dirt := Polygon2D.new()
	dirt.color = Color("#8a5a35")
	dirt.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y + 14), Vector2(half.x, -half.y + 14),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
	body.add_child(dirt)
	body.add_child(grass)
	return body
