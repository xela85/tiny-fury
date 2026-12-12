extends "res://tests/test_case.gd"
## Sfx autoload: every generated sound loads, playback never crashes
## (dummy audio driver in headless mode), music loops, hooks on player signals.

const SfxScript := preload("res://scripts/audio/sfx.gd")
const Player := preload("res://scripts/player/player.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _make_sfx() -> Node:
	var sfx: Node = SfxScript.new()
	_tree.root.add_child(sfx)
	return sfx


func test_every_sound_loads() -> void:
	for sound_name in SfxScript.SOUNDS:
		var stream := SfxScript.load_stream(SfxScript.SFX_DIR, sound_name)
		assert_true(stream != null, "missing sound '%s'" % sound_name)
		if stream != null:
			var length := stream.get_length()
			assert_true(length > 0.05 and length < 2.0, "'%s' should be short, is %.2fs" % [sound_name, length])


func test_music_loads_and_is_a_long_theme() -> void:
	for track in SfxScript.MUSIC:
		var stream := SfxScript.load_stream(SfxScript.MUSIC_DIR, track)
		assert_true(stream != null, "missing music '%s'" % track)
		if stream != null:
			assert_true(stream.get_length() > 90.0 and stream.get_length() < 240.0, "theme length %.0fs" % stream.get_length())


func test_bus_layout_has_music_and_sfx() -> void:
	assert_true(AudioServer.get_bus_index(&"Music") > 0, "Music bus missing")
	assert_true(AudioServer.get_bus_index(&"SFX") > 0, "SFX bus missing")


func test_play_every_sound_does_not_crash() -> void:
	var sfx := _make_sfx()
	for sound_name in SfxScript.SOUNDS:
		var p: AudioStreamPlayer = sfx.play(sound_name)
		assert_true(p != null, "play('%s') returned null" % sound_name)
		if p != null:
			assert_eq(p.bus, &"SFX")
			assert_true(p.pitch_scale >= 0.92 and p.pitch_scale <= 1.08, "pitch out of range")
	# More sounds than the pool: oldest players are reused, no crash.
	for i in 20:
		sfx.play("pop")
	await _tree.process_frame
	sfx.free()


func test_unknown_sound_is_ignored() -> void:
	var sfx := _make_sfx()
	assert_eq(sfx.play("does_not_exist"), null)
	sfx.free()


func test_play_music_loops() -> void:
	var sfx := _make_sfx()
	sfx.play_music("jungle_loop")
	var music: AudioStreamPlayer = sfx.get_node("Music")
	assert_true(music.stream is AudioStreamOggVorbis or music.stream is AudioStreamWAV, "music stream type")
	if music.stream is AudioStreamOggVorbis:
		assert_true((music.stream as AudioStreamOggVorbis).loop, "music should loop")
	assert_eq(music.bus, &"Music")
	sfx.stop_music()
	assert_false(sfx.is_music_playing())
	sfx.free()


func test_jittered_pitch() -> void:
	assert_almost_eq(SfxScript.jittered_pitch(0.0, 0.08), 1.0)
	assert_almost_eq(SfxScript.jittered_pitch(1.0, 0.08), 1.08)
	assert_almost_eq(SfxScript.jittered_pitch(-1.0, 0.08), 0.92)
	assert_almost_eq(SfxScript.jittered_pitch(1.0, 0.0), 1.0)
	assert_almost_eq(SfxScript.jittered_pitch(1.0, 5.0), 1.5, 0.001, "jitter is clamped")


func test_went_up() -> void:
	assert_true(SfxScript.went_up(0, 1))
	assert_false(SfxScript.went_up(-1, 0), "first update is silent")
	assert_false(SfxScript.went_up(3, 0), "reset is silent")
	assert_false(SfxScript.went_up(2, 2))


func test_history_is_a_ring_buffer() -> void:
	var sfx := _make_sfx()
	assert_eq(sfx.last_played(), "")
	for i in SfxScript.HISTORY_SIZE + 5:
		sfx.play("pop")
	sfx.play("jump")
	assert_eq(sfx.history.size(), SfxScript.HISTORY_SIZE)
	assert_eq(sfx.last_played(), "jump")
	sfx.play("does_not_exist")
	assert_eq(sfx.last_played(), "jump", "unknown sounds are not recorded")
	sfx.free()


func test_sounds_are_preloaded() -> void:
	var sfx := _make_sfx()
	for sound_name in SfxScript.SOUNDS:
		assert_true(sfx._streams.has(sound_name), "'%s' not preloaded" % sound_name)
	sfx.free()


## Each player signal plays exactly its sound (and only once).
func test_watch_player_hooks() -> void:
	var sfx := _make_sfx()
	var player: Player = Player.new()
	sfx.watch_player(player)
	var cases: Array = [
		[&"jumped", [], "jump"],
		[&"landed", [600.0], "land"],
		[&"hurt", [], "hurt"],
		[&"fury_full", [], "fury_full"],
		[&"fury_not_ready", [], "not_ready"],
		[&"screamed", [], "scream"],
		[&"super_fury_started", [], "lightning"],
		[&"enemy_popped", [Vector2.ZERO], "pop"],
		[&"respawned", [], "respawn"],
	]
	for c: Array in cases:
		sfx.clear_history()
		player.callv(&"emit_signal", [c[0]] + c[1])
		assert_eq(sfx.history.size(), 1, "%s should play once: %s" % [c[0], sfx.history])
		assert_eq(sfx.last_played(), c[2], "%s ->" % c[0])
	sfx.clear_history()
	player.health_changed.emit(3, 3)
	player.health_changed.emit(2, 3)
	assert_eq(sfx.history.size(), 0, "hearts alone play nothing: 'hurt' comes from the hurt signal")
	player.free()
	sfx.free()


func test_star_sound_only_when_count_goes_up() -> void:
	var sfx := _make_sfx()
	var player: Player = Player.new()
	sfx.watch_player(player)
	player.stars_changed.emit(0)
	assert_eq(sfx.history.size(), 0, "spawn stars_changed(0) is silent")
	player.stars_changed.emit(1)
	assert_eq(sfx.last_played(), "star")
	sfx.clear_history()
	player.stars_changed.emit(1)
	player.stars_changed.emit(0)
	assert_eq(sfx.history.size(), 0, "no chime without a gain")
	player.free()
	sfx.free()


## Real pickups in the level: star chime and bolt lightning, via the autoload.
func test_pickups_play_star_and_lightning() -> void:
	var main: Node = load("res://scenes/levels/test_level.tscn").instantiate()
	_tree.root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player")
	var sfx: Node = _tree.root.get_node("Sfx")
	for i in 5:
		await _tree.physics_frame
	sfx.clear_history()
	var star: Node2D = main.get_node("Star0")
	player.global_position = Vector2(star.global_position.x, 540)
	for i in 4:
		await _tree.physics_frame
	assert_true(sfx.history.has("star"), "star pickup chime: %s" % [sfx.history])
	sfx.clear_history()
	var bolt: Node2D = main.get_node("Bolt0")
	player.global_position = Vector2(bolt.global_position.x, 540)
	for i in 4:
		await _tree.physics_frame
	assert_true(sfx.history.has("lightning"), "bolt lightning: %s" % [sfx.history])
	assert_false(sfx.history.has("star"), "bolt is not a star: %s" % [sfx.history])
	sfx.stop_all()
	main.queue_free()
	await _tree.process_frame


func test_signal_arg_count() -> void:
	var player: Player = Player.new()
	assert_eq(SfxScript.signal_arg_count(player, &"health_changed"), 2)
	assert_eq(SfxScript.signal_arg_count(player, &"respawned"), 0)
	player.free()



func test_volcano_has_its_own_music() -> void:
	var level: Node = load("res://scenes/levels/volcan_2_1.tscn").instantiate()
	assert_eq(level.get(&"music"), &"volcano_loop")
	level.free()
