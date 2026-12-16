extends "res://tests/test_case.gd"
## Musique 9-1 (Pays de la Musique): the level is an instrument. Singing
## xylophone keys, bouncy drums, notes dancing on the beat. Fair layout,
## secrets, place on the map just before the cloud finale.

const Beat := preload("res://scripts/level/music/beat.gd")
const Xylophone := preload("res://scripts/level/music/xylophone.gd")
const Drum := preload("res://scripts/level/music/drum.gd")
const BeatPlatform := preload("res://scripts/level/music/beat_platform.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/musique_9_1.tscn"
const TILE := 64.0
const MAX_GAP_TILES := 3
const MAX_STEP_TILES := 3
const MAX_FLAG_SPACING := 25

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _top_row(ground: TileMapLayer, col: int) -> int:
	var used := ground.get_used_rect()
	for y in range(used.position.y, used.end.y):
		if ground.get_cell_source_id(Vector2i(col, y)) != -1:
			return y
	return -1


## Is column `col` bridged by a key or a dancing note?
func _bridged(level: Node, col: int) -> bool:
	var x0 := col * TILE
	var x1 := (col + 1) * TILE
	for node in level.get_node("Music").get_children():
		var left := 0.0
		var right := 0.0
		if node.get_script() == Xylophone:
			left = (node as Node2D).position.x
			right = left + (int(node.get(&"count")) - 1) * float(node.get(&"spacing")) + Xylophone.KEY_SIZE.x
		elif node.get_script() == BeatPlatform:
			left = (node as Node2D).position.x - BeatPlatform.WIDTH / 2.0
			right = left + BeatPlatform.WIDTH
		else:
			continue
		if left <= x0 + 8.0 and right >= x1 - 8.0:
			return true
	return false


## A wall too high to jump has a drum right against it, or keys up to it.
func _helped(level: Node, wall_x: float) -> bool:
	for node in level.get_node("Music").get_children():
		if node.get_script() == Drum:
			var right := (node as Node2D).position.x + Drum.WIDTH / 2.0
			if absf(right - wall_x) <= 16.0:
				return true
		elif node.get_script() == Xylophone:
			var last := (node as Node2D).position.x + (int(node.get(&"count")) - 1) * float(node.get(&"spacing")) + Xylophone.KEY_SIZE.x
			if absf(last - wall_x) <= 16.0 and float(node.get(&"rise")) > 0.0:
				return true
	return false


func test_on_the_map_before_the_pony_world() -> void:
	var i := GameProgress.level_index("musique")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "lune", "after the Moon:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "poney", "the Pony world comes next:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "musique")
	assert_eq(level.get(&"music"), &"musique_loop", "own music:")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the Pony world:")
	level.free()
	var moon: Node = load("res://scenes/levels/lune_8_1.tscn").instantiate()
	assert_eq(moon.get(&"next_level"), SCENE, "the Moon leads here:")
	moon.free()


func test_pits_and_walls_are_fair() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var gap := 0
	for x in range(used.position.x, used.end.x):
		if _top_row(ground, x) != -1:
			gap = 0
			continue
		if _bridged(level, x):
			continue
		gap += 1
		assert_true(gap <= MAX_GAP_TILES, "pit too wide (no keys) at column %d" % x)
	for x in range(used.position.x + 1, used.end.x):
		var a := _top_row(ground, x - 1)
		var b := _top_row(ground, x)
		if a == -1 or b == -1 or a - b <= MAX_STEP_TILES:
			continue
		assert_true(_helped(level, x * TILE), "wall at column %d needs a drum or keys" % x)
	level.free()


func test_flags_are_close_together() -> void:
	var level: Node = load(SCENE).instantiate()
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= MAX_FLAG_SPACING * TILE, "flags %d and %d too far apart" % [i - 1, i])
	level.free()


func test_three_big_secret_stars_and_map_count() -> void:
	var level: Node = load(SCENE).instantiate()
	var big := 0
	var total := 0
	for p in level.get_node("Pickups").get_children():
		if p.get("value") != null:
			total += int(p.get("value"))
			if int(p.get("value")) > 1:
				big += 1
	assert_eq(big, 3, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("musique")]["stars"], "map star count matches:")
	level.free()


func test_music_rules() -> void:
	assert_almost_eq(Beat.pitch(0), 1.0, 0.001, "the sample's own note")
	assert_almost_eq(Beat.pitch(5), 2.0, 0.001, "one octave up")
	assert_almost_eq(Beat.pitch(-5), 0.5, 0.001, "one octave down")
	assert_true(Beat.pitch(3) > Beat.pitch(2), "the scale goes up")
	assert_almost_eq(Beat.pulse(0.0), 1.0, 0.001, "hop on the beat")
	assert_true(Beat.pulse(Beat.beat_length() * 0.9) < 0.01, "calm before the next beat")
	assert_true(Beat.stands_on(Vector2(50, 100), true, 0, 100, 104), "standing on it")
	assert_false(Beat.stands_on(Vector2(50, 100), false, 0, 100, 100), "in the air")
	assert_false(Beat.stands_on(Vector2(150, 100), true, 0, 100, 100), "beside it")
	assert_almost_eq(Beat.follow(1.0, 0.1, -1.0), 1.1, 0.001, "runs alone without the music")
	assert_almost_eq(Beat.follow(1.0, 0.1, 5.0), 5.0, 0.001, "snaps to the music")
	# Keys: up a staircase the scale goes up; down it, it goes down.
	assert_eq(Xylophone.degree_of(0, 5, 40.0, 0), 0)
	assert_eq(Xylophone.degree_of(4, 5, 40.0, 0), 4)
	assert_eq(Xylophone.degree_of(0, 5, -64.0, 0), 4, "going down, the first key is the highest note")
	# Dancing notes never rise above the ground they start level with.
	for i in 20:
		assert_true(BeatPlatform.hop_offset(i * 0.07, i % 2 == 0) <= 18.0 + 0.001, "small hop")
	assert_true(Drum.bounce_height(Player.GRAVITY) > 7.0 * TILE, "a drum throws her very high")


## In the real level: landing on the first keys plays their notes, and
## walking the whole bridge completes it.
func test_singing_bridge() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	var xylo: Node2D = level.get_node("Music/Xylophone1")
	var notes: Array[int] = []
	xylo.connect(&"note_played", func(_i: int, degree: int) -> void: notes.append(degree))
	var done := [false]
	xylo.connect(&"completed", func() -> void: done[0] = true)
	player.global_position = xylo.global_position + Vector2(52, -80)
	player.reset_physics_interpolation()
	Input.action_press(&"move_right")
	for i in 240:
		await _tree.physics_frame
		if done[0]:
			break
	Input.action_release(&"move_right")
	assert_true(notes.size() >= 6, "every key sang (%d notes)" % notes.size())
	if notes.size() >= 2:
		assert_true(notes[1] > notes[0], "the scale goes up left to right")
	assert_true(done[0], "the whole bridge was played")
	level.queue_free()
	await _tree.process_frame


## In the real level: the drum before the first wall throws her over it,
## even if she lets go of the jump button at once.
func test_drum_throws_her_over_the_wall() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	var drum: Node2D = level.get_node("Music/Drum2")
	player.global_position = drum.global_position + Vector2(0, -Drum.HEIGHT - 140.0)
	player.reset_physics_interpolation()
	var start_y := drum.global_position.y
	var top := start_y
	# She holds jump while landing and lets go as soon as she flies up.
	Input.action_press(&"jump")
	for i in 120:
		await _tree.physics_frame
		if player.velocity.y < -1000.0:
			break
	Input.action_release(&"jump")
	for i in 150:
		await _tree.physics_frame
		top = minf(top, player.global_position.y)
	assert_true(start_y - top > 6.0 * TILE, "bounced %.0f px high" % (start_y - top))
	level.queue_free()
	await _tree.process_frame


## Asked by the player: dancing hamsters and animals playing music.
func test_dancing_hamsters_and_animal_musicians() -> void:
	const Animal := preload("res://scripts/level/music/music_animal.gd")
	var level: Node = load(SCENE).instantiate()
	var kinds := {}
	for a in level.get_node("Animals").get_children():
		if a is Enemy:
			continue
		kinds[String(a.get(&"kind"))] = int(kinds.get(String(a.get(&"kind")), 0)) + 1
	var hamsters := 0
	for a in level.get_node("Animals").get_children():
		if a is Enemy:
			hamsters += 1
	assert_true(hamsters >= 10, "a lot of dancing hamsters, now enemies")
	for k in ["frog", "bird", "bunny"]:
		assert_true(kinds.has(k), "a %s playing music" % k)
	assert_true(Animal.hop(0.0, 1.0) > Animal.hop(0.0, 0.0), "they dance more when she comes")
	level.free()


## Asked by the player: shaders in the Music world too. Ribbons of sound in
## the sky (behind the gameplay, no screen read) and backgrounds that glow
## on the beat.
func test_music_shaders() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	for i in 3:
		await _tree.process_frame
	var ambience: Node2D = level.get_node("MusicAmbience")
	assert_true(ambience.get_index() > level.get_node("Background").get_index(), "in front of the painted sky")
	assert_true(ambience.get_index() < level.get_node("Props").get_index(), "behind the decor and the heroine")
	var waves: ColorRect = ambience.get(&"waves")
	var mat := waves.material as ShaderMaterial
	assert_eq(mat.shader.resource_path, "res://scripts/fx/sound_waves.gdshader")
	assert_false(mat.shader.code.contains("hint_screen_texture"), "no screen read in front of the sky")
	var bg_mat := (level.get_node("Background").get_child(0).get_child(0) as CanvasItem).material as ShaderMaterial
	assert_true(bg_mat != null and bg_mat.get_shader_parameter(&"pulse") != null, "backgrounds pulse on the beat")
	level.queue_free()
	await _tree.process_frame


## Hamsters are real (gentle) enemies: in the group, pop when stomped, turn at ledges.
func test_hamster_enemy_contract() -> void:
	const Ham := preload("res://scripts/enemies/hamster_enemy.gd")
	assert_eq(Ham.next_direction(1, 0.0, 0.0, false, false), -1, "turns at a ledge")
	assert_eq(Ham.next_direction(1, 100.0, 0.0, false, true), -1, "turns when too far from home")
	assert_eq(Ham.next_direction(-1, 100.0, 0.0, false, true), -1, "walks back home")
	var h := Ham.new()
	_tree.root.add_child(h)
	await _tree.process_frame
	assert_true(h.is_in_group(&"enemies") and h.is_alive(), "alive enemy")
	h.pop()
	assert_true(not h.is_alive(), "popped")
