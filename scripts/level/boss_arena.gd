extends Node2D
## Boss arena at the end of a level (issue #14). Origin on the ground at the
## LEFT edge of the arena; the arena is `width` px wide (one screen).
## Child of a level (level.gd). When the heroine walks in:
## - an invisible wall closes behind her, the camera locks on the arena;
## - she now reappears inside the arena (no long walk back);
## - small enemies still in the arena run off (pop), the T-Rex roars.
## When the T-Rex is calm (3 hits): the doudou falls from the sky, he hugs
## it, confetti party, and the level's `Finish` flag (locked until then)
## drops in for her to touch.

const BossScene := preload("res://scenes/enemies/trex_boss.tscn")
const Boss := preload("res://scripts/enemies/trex_boss.gd")
const Doudou := preload("res://scripts/fx/doudou.gd")
const Fireworks := preload("res://scripts/fx/fireworks.gd")
const BossSpotlight := preload("res://scripts/fx/boss_spotlight.gd")

signal fight_started
## The doudou is back, the finish flag is open.
signal won

## Which boss lives here (default: the T-Rex; the volcano has its own).
@export var boss_scene: PackedScene = BossScene
@export var width := 1920.0
## The T-Rex starts this far from the left edge (px).
@export var boss_start := 1500.0
## The fight starts once she is this far inside (px), so the wall that
## closes behind her never lands on her.
@export var trigger_depth := 260.0
## Her respawn point inside the arena (px from the left edge).
@export var respawn_depth := 200.0
## He never runs closer than this to the arena edges (px), half his body.
const EDGE_MARGIN := 120.0
const CAMERA_PAN_TIME := 0.8
## Where the doudou ends up, relative to his feet (facing left).
const HUG_SPOT := Vector2(-20, -60)
const PARTY_DELAY := 0.6

var started := false
var is_won := false
var boss: Boss
var camera: Camera2D
var doudou: Doudou
var _wall: StaticBody2D
var spotlight: CanvasLayer


func _ready() -> void:
	boss = (boss_scene if boss_scene != null else BossScene).instantiate() as Boss
	boss.name = (boss.name if boss.name != &"" else &"Boss")
	boss.position = Vector2(boss_start, 0)
	add_child(boss)
	boss.calmed.connect(_on_boss_calmed)
	var finish := _finish()
	if finish != null and finish.has_method(&"lock"):
		finish.call(&"lock")


func _physics_process(_delta: float) -> void:
	if started:
		return
	var player := _player()
	if player != null and should_start(player.global_position.x - global_position.x, trigger_depth, width):
		start_fight()


## Pure: does the fight start with her `depth` px past the left edge?
static func should_start(depth: float, trigger: float, arena_width: float) -> bool:
	return depth >= trigger and depth <= arena_width


## Pure: camera centre showing an arena whose left edge is at `left_x`, with
## the bottom of the level (`bottom_y`) at the bottom of the screen.
static func camera_centre(left_x: float, arena_width: float, bottom_y: float, view: Vector2) -> Vector2:
	return Vector2(left_x + arena_width / 2.0, bottom_y - view.y / 2.0)


## Music of every boss fight.
const BOSS_MUSIC := "boss_loop"
## Bottom of the locked camera, in px below the arena floor (0 = the bottom
## of the level: arenas at ground level). For an arena up a tower (Clock).
@export var camera_bottom := 0.0
## Music of this fight; empty = silence (the Music world's boss is a duel
## of notes: they must be heard).
@export var fight_music := BOSS_MUSIC


func start_fight() -> void:
	if started:
		return
	started = true
	var player := _player()
	boss.setup(player, global_position.x + EDGE_MARGIN, global_position.x + width - EDGE_MARGIN)
	_close_wall()
	_lock_camera()
	if player != null and player.has_method(&"set_respawn_point"):
		player.call(&"set_respawn_point", global_position + Vector2(respawn_depth, -64))
	_shoo_small_enemies()
	_start_spotlight(player)
	boss.start_fight()
	if fight_music == "":
		_stop_music()
	else:
		_music(fight_music)
	fight_started.emit()


## Pure: only the Circus level has the stage-show spotlight on its boss.
static func spotlight_wanted(level_scene_path: String) -> bool:
	return level_scene_path.get_file().begins_with("cirque_")


## The stage goes dark, a cone of light follows the boss (and a small one the heroine).
func _start_spotlight(player: Node2D) -> void:
	# Only the Circus boss (Triclown) has its stage-show spotlight.
	var level := get_parent()
	if level == null or not spotlight_wanted(level.scene_file_path):
		return
	spotlight = BossSpotlight.new()
	spotlight.boss = boss
	spotlight.player = player
	add_child(spotlight)
	spotlight.light_up()


func _close_wall() -> void:
	_wall = StaticBody2D.new()
	_wall.name = "ArenaWall"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 3000)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(-16, -1500)
	_wall.add_child(collision)
	add_child(_wall)
	# A little "the door closes" puff on the left edge.
	Fx.sparkle(global_position + Vector2(0, -80), Color("#ffd93b"))


func _lock_camera() -> void:
	var view := get_viewport_rect().size
	var old := get_viewport().get_camera_2d()
	if old != null:
		view /= old.zoom
	var bottom := global_position.y + 300.0
	var level := get_parent()
	if camera_bottom > 0.0:
		bottom = global_position.y + camera_bottom
	elif level != null and level.get(&"bounds") is Rect2:
		bottom = (level.get(&"bounds") as Rect2).end.y
	camera = Camera2D.new()
	camera.name = "ArenaCamera"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.zoom = old.zoom if old != null else Vector2.ONE
	camera.global_position = old.get_screen_center_position() if old != null \
			else camera_centre(global_position.x, width, bottom, view)
	camera.make_current()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(camera, "global_position", camera_centre(global_position.x, width, bottom, view),
			CAMERA_PAN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Raptors or pterodactyls still inside the arena flee (pop) before the boss.
func _shoo_small_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy == boss or not enemy is Node2D or not enemy.has_method(&"pop"):
			continue
		var x := (enemy as Node2D).global_position.x - global_position.x
		if x >= -64.0 and x <= width + 64.0:
			enemy.call(&"pop", boss.global_position)


func _on_boss_calmed() -> void:
	if is_instance_valid(spotlight):
		spotlight.light_down()
	var tween := create_tween()
	tween.tween_interval(PARTY_DELAY)
	tween.tween_callback(_drop_doudou)


func _drop_doudou() -> void:
	doudou = Doudou.new()
	doudou.name = "Doudou"
	add_child(doudou)
	var spot := boss.global_position + Vector2(HUG_SPOT.x * -boss.brain.facing, HUG_SPOT.y)
	var sky := Vector2(spot.x, (camera.get_screen_center_position().y if camera != null else spot.y) - 600.0)
	Fx.pop_text(spot + Vector2(0, -260), "Mon doudou !", Color("#8ec5ff"))
	doudou.landed.connect(_on_doudou_landed)
	doudou.drop(sky, spot)


func _on_doudou_landed() -> void:
	doudou.queue_free()
	boss.hug()
	is_won = true
	Fx.shake(6.0, 0.3)
	for i in 4:
		Fx.confetti(boss.global_position + Vector2(-300 + 200 * i, -300), 90)
	Fx.pop_text(boss.global_position + Vector2(0, -280), "Merci !", Color("#ff6fd8"))
	# Feu d'artifice de victoire (+ petit ralenti) : le grand moment du niveau.
	Fireworks.launch(self, boss.global_position + Vector2(0, -100), 12, 800.0, 0.3, 560.0)
	Fx.slowmo(0.4, 0.9)
	var finish := _finish()
	if finish != null and finish.has_method(&"unlock"):
		finish.call(&"unlock")
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "victory")
	var level_music: Variant = get_parent().get(&"music") if get_parent() != null else null
	if level_music != null:
		_music(String(level_music))
	won.emit()


## Switches the music track (the fight has its own faster theme, issue #82).
func _music(track: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play_music"):
		sfx.call(&"play_music", track)


func _stop_music() -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"stop_music"):
		sfx.call(&"stop_music")


func _player() -> CharacterBody2D:
	var level := get_parent()
	if level == null:
		return null
	var p: Variant = level.get(&"player")
	return p as CharacterBody2D if is_instance_valid(p) else null


func _finish() -> Node:
	return get_parent().get_node_or_null(^"Finish") if get_parent() != null else null
