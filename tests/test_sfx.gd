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


func test_music_loads_and_is_about_30_seconds() -> void:
	for track in SfxScript.MUSIC:
		var stream := SfxScript.load_stream(SfxScript.MUSIC_DIR, track)
		assert_true(stream != null, "missing music '%s'" % track)
		if stream != null:
			assert_almost_eq(stream.get_length(), 30.0, 1.0)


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


func test_is_hurt() -> void:
	assert_true(SfxScript.is_hurt(3, 2))
	assert_false(SfxScript.is_hurt(-1, 3), "first update is not a hit")
	assert_false(SfxScript.is_hurt(1, 3), "refill is not a hit")
	assert_false(SfxScript.is_hurt(3, 3))


func test_watch_player_plays_hurt_on_hit() -> void:
	var sfx := _make_sfx()
	var player: Player = Player.new()
	_tree.root.add_child(player)
	sfx.watch_player(player)
	player.health_changed.emit(3, 3)
	assert_false(_any_playing(sfx), "first health update should be silent")
	player.health_changed.emit(2, 3)
	assert_true(_any_playing(sfx), "a hit should play 'hurt'")
	player.free()
	sfx.free()


func test_signal_arg_count() -> void:
	var player: Player = Player.new()
	assert_eq(SfxScript.signal_arg_count(player, &"health_changed"), 2)
	assert_eq(SfxScript.signal_arg_count(player, &"respawned"), 0)
	player.free()


func _any_playing(sfx: Node) -> bool:
	for child in sfx.get_children():
		if child is AudioStreamPlayer and child.name != "Music" and (child as AudioStreamPlayer).playing:
			return true
	return false
