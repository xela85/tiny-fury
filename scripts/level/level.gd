extends Node2D
## Base script for every level scene (e.g. scenes/levels/jungle_1_1.tscn).
##
## Expected children (all optional except Ground and PlayerSpawn):
## - `Ground` (TileMapLayer): the level tiles. Its used rect gives the camera
##   limits, the invisible side walls and the fall limit.
## - `PlayerSpawn` (Marker2D): where the heroine's FEET stand at the start.
## - `Checkpoints/*` (checkpoint.gd) and `Finish` (finish_flag.gd).
## - `EnemyMarkers/*` (Marker2D): enemy spawn spots, see `enemy_markers()`;
##   one enemy is spawned per marker (see `_spawn_enemies()`).
## The heroine, her camera and the HUD are created here at runtime.

## The finish flag was reached (party started). Hook for menus / next level.
signal finished

const CameraAnchor := preload("res://scripts/level/camera_anchor.gd")
const HueShift := preload("res://scripts/fx/hue_shift.gdshader")
const Jelly := preload("res://scripts/fx/jelly.gdshader")
const BgSway := preload("res://scripts/fx/bg_sway.gdshader")
const GroundDressing := preload("res://scripts/fx/ground_dressing.gd")
const AmbientLights := preload("res://scripts/fx/ambient_lights.gd")
const Player := preload("res://scripts/player/player.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")
const HudScene := preload("res://scenes/ui/hud.tscn")
const Hud := preload("res://scripts/ui/hud.gd")
const CheckpointScript := preload("res://scripts/level/checkpoint.gd")
const RaptorScene := preload("res://scenes/enemies/raptor.tscn")
const SpikedRaptorScene := preload("res://scenes/enemies/spiked_raptor.tscn")
const RageGateScript := preload("res://scripts/level/rage_gate.gd")
const FuryGemScript := preload("res://scripts/level/fury_gem.gd")
const PterodactylScene := preload("res://scenes/enemies/pterodactyl.tscn")
const CrabScene := preload("res://scenes/enemies/crab.tscn")
const BodybuilderScene := preload("res://scenes/enemies/bodybuilder.tscn")
const SausageDogScene := preload("res://scenes/enemies/sausage_dog.tscn")
const KrakoukassScene := preload("res://scenes/enemies/krakoukass.tscn")
const PauseMenuScene := preload("res://scenes/ui/pause_menu.tscn")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
## Where "Menu" in the pause menu goes (a path, not a preload: the title
## screen itself leads back here).
const TITLE_SCENE := "res://scenes/ui/title.tscn"
## Where the finish flag and the pause menu lead (the world map).
const MAP_SCENE := "res://scenes/ui/world_map.tscn"

## Music played through the optional `Sfx` autoload.
@export var music := &"jungle_loop"
## World zoom. 1.0 shows 30 x 17 tiles at 1080p; the heroine is ~140 px tall.
@export var camera_zoom := Vector2.ONE
## Falling this far below the bottom of the tiles counts as falling out.
@export var fall_margin := 160.0
## Id of this level in GameProgress.LEVELS ("" = not part of the map).
@export var level_id := ""
## Scene loaded after the finish flag (empty = the level just restarts).
@export_file("*.tscn") var next_level := ""
## Seconds of party at the finish flag before the level restarts.
@export var restart_delay := 3.0
## Hue rotation (turns) for the raptors of this level: 0 = jungle green,
## ~0.72 = lava orange in the volcano. Uses hue_shift.gdshader.
@export var raptor_hue_shift := 0.0
## Candy world: raptors and pterodactyls are made of gummy jelly
## (scripts/fx/jelly.gdshader, hue `raptor_hue_shift`).
@export var jelly_enemies := false
## How much the wind bends the background layers (bg_sway.gdshader): 0 = still
## (no air on the moon), 1 = a breeze, more = windy.
@export var background_sway := 1.0
## Pony world: she rides her pony for the whole level (Player.mount_pony).
@export var pony := false
## Clock world: hold LB / RB (L) to rewind time (scripts/level/horloge/time_rewind.gd).
@export var rewind := false

var player: Player
var camera: Camera2D
var hud: Hud
var pause_menu: PauseMenu
## The time-rewind controller (null unless `rewind`).
var time_rewind: TimeRewind
## Sky (px) the camera may show above the highest tiles: a jump + a beanstalk.
const CAMERA_HEADROOM := 832.0
## Level bounds in pixels (from the Ground tiles).
var bounds := Rect2()
## Below this y the heroine has fallen out and reappears at the last flag.
var fall_limit_y := 0.0
var is_finished := false

@onready var ground: TileMapLayer = $Ground


## Pure: bend (px) of background layer `index` out of `count` (far layers
## move less than near ones).
static func sway_amount(index: int, count: int, strength: float) -> float:
	if count <= 0 or strength <= 0.0:
		return 0.0
	return strength * 5.0 * float(index + 1) / float(count)


func _sway_background() -> void:
	var bg := get_node_or_null(^"Background")
	if bg == null or background_sway <= 0.0:
		return
	var layers := bg.get_children().filter(func(n: Node) -> bool: return n is Parallax2D)
	for i in layers.size():
		for sprite in (layers[i] as Node).get_children():
			if sprite is Sprite2D and (sprite as Sprite2D).material == null:
				var mat := ShaderMaterial.new()
				mat.shader = BgSway
				mat.set_shader_parameter(&"amount", sway_amount(i, layers.size(), background_sway))
				# Melt the picture's top into the sky behind it (Sky layer or the
				# clear colour): the camera may go higher than the picture.
				mat.set_shader_parameter(&"top_fade", 160.0)
				(sprite as Sprite2D).material = mat


func _ready() -> void:
	bounds = tiles_bounds(ground)
	fall_limit_y = bounds.end.y + fall_margin
	_add_side_walls()
	_spawn_player()
	if pony:
		player.mount_pony()
	if rewind:
		time_rewind = TimeRewind.new()
		time_rewind.name = "TimeRewind"
		add_child(time_rewind)
		time_rewind.bind(player)
		var arena := get_node_or_null(^"BossArena")
		if arena != null and arena.has_signal(&"fight_started"):
			arena.connect(&"fight_started", time_rewind.clear_history)
	_spawn_enemies()
	_spawn_power_props()
	_setup_camera()
	_sway_background()
	GroundDressing.dress(self)
	AmbientLights.add_to(self)
	var filter := get_node_or_null(^"/root/Watercolor")
	if filter != null and filter.has_method(&"set_world"):
		filter.call(&"set_world", AmbientLights.world_of(scene_file_path))
	hud = HudScene.instantiate() as Hud
	hud.name = "HUD"
	add_child(hud)
	hud.bind_player(player)
	if level_id != "":
		player.reward_other = GameProgress.total_without(level_id)
		player.reward_best = GameProgress.best_stars(level_id)
		player.apply_rewards(false)
	pause_menu = PauseMenuScene.instantiate() as PauseMenu
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.restart_requested.connect(restart)
	pause_menu.menu_requested.connect(go_to_title)
	var finish := get_node_or_null(^"Finish")
	if finish != null and finish.has_signal(&"reached"):
		finish.connect(&"reached", _on_finish_reached)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		if sfx.has_method(&"play_music"):
			sfx.call(&"play_music", music)
		if sfx.has_method(&"watch_player"):
			sfx.call(&"watch_player", player)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(player) and player.global_position.y > fall_limit_y:
		player.fall_out()


## Pure-ish: the pixel rectangle covered by a TileMapLayer's tiles.
static func tiles_bounds(layer: TileMapLayer) -> Rect2:
	var used := layer.get_used_rect()
	var tile := Vector2(layer.tile_set.tile_size)
	var top_left := layer.to_global(Vector2(used.position) * tile)
	return Rect2(top_left, Vector2(used.size) * tile)


## Pure: camera limits (left, top, right, bottom) for a level of `level_rect`
## seen through a viewport of `view_size` world pixels. Short levels get their
## top limit raised so the bottom of the level stays at the bottom of the screen.
## The top keeps CAMERA_HEADROOM of sky above the highest tiles, so the heroine
## never leaves the screen on a high ledge or a beanstalk (Jardin).
static func camera_limits(level_rect: Rect2, view_size: Vector2) -> Rect2i:
	var top := minf(level_rect.position.y - CAMERA_HEADROOM, level_rect.end.y - view_size.y)
	var right := maxf(level_rect.end.x, level_rect.position.x + view_size.x)
	return Rect2i(Vector2i(int(level_rect.position.x), int(top)),
			Vector2i(int(right - level_rect.position.x), int(level_rect.end.y - top)))


## Pure: body centre for feet standing at `feet` (marker / flag positions).
static func body_position_for_feet(feet: Vector2) -> Vector2:
	return CheckpointScript.respawn_point_for(feet)


## Enemy spawn markers: children of `EnemyMarkers` whose name starts with
## `prefix` ("Raptor", "Pterodactyl"...). Sorted left to right.
func enemy_markers(prefix := "") -> Array[Marker2D]:
	var markers: Array[Marker2D] = []
	var root := get_node_or_null(^"EnemyMarkers")
	if root == null:
		return markers
	for child in root.get_children():
		if child is Marker2D and String(child.name).begins_with(prefix):
			markers.append(child)
	markers.sort_custom(func(a: Marker2D, b: Marker2D) -> bool:
		return a.global_position.x < b.global_position.x)
	return markers


func spawn_point() -> Vector2:
	var marker := get_node_or_null(^"PlayerSpawn") as Node2D
	var feet := marker.global_position if marker != null else Vector2(bounds.position.x + 128, 0)
	return body_position_for_feet(feet)


func _spawn_player() -> void:
	player = PlayerScene.instantiate() as Player
	player.name = "Player"
	player.position = spawn_point()
	add_child(player)
	player.set_respawn_point(player.position)
	player.respawned.connect(_on_player_respawned)


## Fewer dinosaurs: outside the jungle and the volcano, the "Raptor*" and
## "Pterodactyl*" markers are animals of the world (same behaviour), by
## level_id: [walker, flyer] (assets/ai/<name>).
const CRITTERS := {
	"banquise": ["penguin", "owl"],
	"bonbons": ["gummy", "bee"],
	"jardin": ["ladybug", ""],
	"lune": ["alien", "bat"],
	"musique": ["frog", "songbird"],
	"poney": ["goose", ""],
	"cirque": ["monkey", ""],
	"horloge": ["alarm_clock", ""],
	"menage": ["dust_sheep", "moth"],
	"nuages": ["sheep", ""],
}


## Pure: the animal that replaces an enemy of `scene` in `level` ("" = none).
## Spiked raptors stay: their helmet teaches the scream.
static func critter_for(level: String, scene: PackedScene) -> String:
	var pair: Array = CRITTERS.get(level, ["", ""])
	if scene == RaptorScene:
		return pair[0]
	if scene == PterodactylScene:
		return pair[1]
	return ""


## Swaps the picture of `enemy` before it enters the tree (its skeleton is
## built from the frames). Walkers stand on the picture's bottom.
static func _dress(enemy: Node, critter: String, flying: bool) -> void:
	var sprite := enemy.get_node(^"Visual/AnimatedSprite2D") as AnimatedSprite2D
	sprite.sprite_frames = load("res://assets/ai/%s/%s_ai_frames.tres" % [critter, critter])
	sprite.animation = &"fly" if flying else &"walk"
	sprite.autoplay = String(sprite.animation)
	if not flying:
		sprite.offset = Vector2(0, -sprite.sprite_frames.get_frame_texture(&"walk", 0).get_height() / 2.0)


## One enemy per marker: "Raptor*", "Crab*", "Bodybuilder*" and "SausageDog*"
## markers (at their feet), "Pterodactyl*" and "Krakoukass*" markers (centre of
## the flight), under an `Enemies` node.
func _spawn_enemies() -> void:
	var markers := enemy_markers()
	if markers.is_empty():
		return
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	add_child(enemies)
	for marker in markers:
		var scene: PackedScene = null
		if String(marker.name).begins_with("Raptor"):
			scene = SpikedRaptorScene if marker.get_meta(&"spiked", false) else RaptorScene
		elif String(marker.name).begins_with("Pterodactyl"):
			scene = PterodactylScene
		elif String(marker.name).begins_with("Crab"):
			scene = CrabScene
		elif String(marker.name).begins_with("Bodybuilder"):
			scene = BodybuilderScene
		elif String(marker.name).begins_with("SausageDog"):
			scene = SausageDogScene
		elif String(marker.name).begins_with("Krakoukass"):
			scene = KrakoukassScene
		if scene == null:
			continue
		var enemy := scene.instantiate() as Node2D
		enemy.name = marker.name
		enemy.position = enemies.to_local(marker.global_position)
		if "cycle_offset" in enemy:
			# Neighbouring bodybuilders don't flex in sync.
			enemy.set(&"cycle_offset", fposmod(marker.global_position.x / 211.0, 3.6))
		var critter := critter_for(level_id, scene)
		if scene == RaptorScene and marker.has_meta(&"critter"):
			critter = marker.get_meta(&"critter")
		if critter == "windup_mouse":
			enemy.set(&"scurry", true) # runs in bursts, like a wind-up toy
		if critter in ["alarm_clock", "windup_mouse"]:
			# Smaller pictures than the others: drawn bigger, to read well.
			(enemy.get_node(^"Visual/AnimatedSprite2D") as Node2D).scale = Vector2(0.4, 0.4)
		if critter != "":
			_dress(enemy, critter, scene == PterodactylScene)
		enemies.add_child(enemy)
		if critter != "" or scene == SpikedRaptorScene:
			continue # painted in its own colours
		if jelly_enemies and (scene == RaptorScene or scene == PterodactylScene):
			_jelly(enemy, raptor_hue_shift if scene != PterodactylScene else raptor_hue_shift + 0.3)
		elif scene == RaptorScene and raptor_hue_shift != 0.0:
			_tint(enemy, raptor_hue_shift)


## Power props from the `PowerMarkers` children: "RageGate*" (a boulder wall
## that only the rage breaks) and "FuryGem*" (a crystal that fills the gauge).
func _spawn_power_props() -> void:
	var markers := get_node_or_null(^"PowerMarkers")
	if markers == null:
		return
	var props := Node2D.new()
	props.name = "PowerProps"
	add_child(props)
	for marker in markers.get_children():
		var prop: Node2D = null
		if String(marker.name).begins_with("RageGate"):
			prop = StaticBody2D.new()
			prop.set_script(RageGateScript)
		elif String(marker.name).begins_with("FuryGem"):
			prop = Area2D.new()
			prop.set_script(FuryGemScript)
		if prop == null:
			continue
		prop.name = marker.name
		props.add_child(prop)
		prop.global_position = (marker as Node2D).global_position


## Recolours every sprite of `enemy` (hit flashes restore this material).
static func _tint(enemy: Node, shift: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = HueShift
	mat.set_shader_parameter(&"shift", shift)
	for sprite in enemy.find_children("*", "AnimatedSprite2D", true, false):
		(sprite as CanvasItem).material = mat


## Gummy jelly look (candy world).
static func _jelly(enemy: Node, shift: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Jelly
	mat.set_shader_parameter(&"shift", shift)
	for sprite in enemy.find_children("*", "AnimatedSprite2D", true, false):
		(sprite as CanvasItem).material = mat


func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.zoom = camera_zoom
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	# With physics interpolation (project.godot) the camera follows the heroine's
	# interpolated position on physics ticks: smooth scrolling at any refresh rate.
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	# Look a little ahead. A position (not `offset`) so the limits still apply.
	camera.position = Vector2(160, -40)
	camera.drag_horizontal_enabled = false
	var view := get_viewport_rect().size / camera_zoom
	var limits := camera_limits(bounds, view)
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y
	camera.limit_smoothed = true
	player.add_child(camera)
	camera.reset_smoothing.call_deferred()
	var anchor := CameraAnchor.new()
	anchor.name = "CameraAnchor"
	add_child(anchor)


## Invisible walls at both ends so she never walks out of the level.
func _add_side_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "SideWalls"
	var height := bounds.size.y + 4000.0
	for x in [bounds.position.x - 16.0, bounds.end.x + 16.0]:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(32, height)
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = Vector2(x, bounds.end.y - height / 2.0)
		walls.add_child(collision)
	add_child(walls)


func _on_player_respawned() -> void:
	if camera != null:
		camera.reset_smoothing()


func _on_finish_reached(_who: Node2D) -> void:
	if is_finished:
		return
	is_finished = true
	player.controls_enabled = false
	GameProgress.bank_level(level_id, player.stars, true)
	GameProgress.just_finished = GameProgress.level_index(level_id)
	finished.emit()
	var tween := create_tween()
	tween.tween_interval(restart_delay)
	tween.tween_callback(go_next)


## After the party: the next level if there is one, else a restart.
func go_next() -> void:
	var current := get_tree().current_scene
	var last := GameProgress.level_index(level_id) == GameProgress.LEVELS.size() - 1
	if level_id != "" and not last and current != null and current == self:
		get_tree().change_scene_to_file(MAP_SCENE)
	elif next_level != "" and current != null and current == self:
		get_tree().change_scene_to_file(next_level)
	else:
		restart()


## Back to the world map (from the pause menu). A level that is not the
## current scene (tests) stays where it is.
func go_to_title() -> void:
	GameProgress.bank_level(level_id, player.stars, false)
	get_tree().paused = false
	var current := get_tree().current_scene
	if current != null and current == self:
		get_tree().change_scene_to_file(MAP_SCENE)


## Back to the start. The main scene is simply reloaded; a level that is not
## the current scene (tests) only puts the heroine back at the spawn.
func restart() -> void:
	var current := get_tree().current_scene
	if current != null and current == self:
		get_tree().reload_current_scene()
		return
	get_tree().paused = false
	is_finished = false
	player.controls_enabled = true
	player.set_respawn_point(spawn_point())
	player.respawn()


func _exit_tree() -> void:
	# Menus get the default light again.
	var filter := get_node_or_null(^"/root/Watercolor")
	if filter != null and filter.has_method(&"set_world"):
		filter.call(&"set_world", "")
