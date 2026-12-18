extends "res://tests/test_case.gd"
## Fx toolkit: pure shake/hitstop logic, and effect nodes freeing themselves.

const FxScript := preload("res://scripts/fx/fx.gd")
const Fireworks := preload("res://scripts/fx/fireworks.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _make_fx() -> Node:
	var fx: Node = FxScript.new()
	_tree.root.add_child(fx)
	return fx


func test_shake_amplitude_starts_at_strength() -> void:
	assert_almost_eq(FxScript.shake_amplitude(10.0, 0.5, 0.5), 10.0)


func test_shake_amplitude_decays_to_zero() -> void:
	assert_almost_eq(FxScript.shake_amplitude(10.0, 0.0, 0.5), 0.0)
	assert_almost_eq(FxScript.shake_amplitude(10.0, -1.0, 0.5), 0.0)
	assert_almost_eq(FxScript.shake_amplitude(10.0, 0.5, 0.0), 0.0)


func test_shake_amplitude_is_monotonic() -> void:
	var previous := INF
	for i in range(10, -1, -1):
		var amp := FxScript.shake_amplitude(20.0, i * 0.03, 0.3)
		assert_true(amp <= previous, "amplitude grew at step %d" % i)
		previous = amp
	assert_true(FxScript.shake_amplitude(20.0, 0.15, 0.3) < 10.0, "decay should ease out")


func test_shake_strength_is_clamped() -> void:
	assert_almost_eq(FxScript.clamp_shake_strength(1.0), FxScript.SHAKE_MIN)
	assert_almost_eq(FxScript.clamp_shake_strength(100.0), FxScript.SHAKE_MAX)
	assert_almost_eq(FxScript.clamp_shake_strength(12.0), 12.0)


func test_shake_runs_then_stops() -> void:
	var fx := _make_fx()
	fx.shake(8.0, 0.2)
	assert_true(fx.is_shaking(), "should be shaking")
	fx._update_shake(0.1)
	assert_true(fx.is_shaking(), "still shaking mid-way")
	fx._update_shake(0.2)
	fx._update_shake(0.0)
	assert_false(fx.is_shaking(), "shake should end")
	fx.free()


func test_hitstop_duration_is_clamped() -> void:
	assert_almost_eq(FxScript.clamp_hitstop(0.0), 0.04)
	assert_almost_eq(FxScript.clamp_hitstop(1.0), 0.12)


func test_hitstop_never_sets_a_zero_time_scale() -> void:
	# time_scale 0 -> delta 0 -> NaN platform velocity (nuage mobile) -> joueuse en NaN.
	var fx := _make_fx()
	Engine.time_scale = 1.0
	fx.hitstop(0.05)
	assert_true(Engine.time_scale > 0.0, "hitstop keeps a tiny positive scale")
	fx._update_hitstop(Time.get_ticks_usec() + 1_000_000)
	assert_almost_eq(Engine.time_scale, 1.0, 0.001, "restored:")


func test_hitstop_restores_time_scale_after_repeated_calls() -> void:
	var fx := _make_fx()
	Engine.time_scale = 1.0
	fx.hitstop(0.05)
	fx.hitstop(0.1)
	fx.hitstop(0.08)
	assert_almost_eq(Engine.time_scale, 0.0, 0.001, "frozen:")
	fx._update_hitstop(Time.get_ticks_usec() + 1_000_000)
	assert_almost_eq(Engine.time_scale, 1.0, 0.001, "restored:")
	assert_false(fx.is_hitstop_active())
	fx.free()
	Engine.time_scale = 1.0


func test_hitstop_restored_when_fx_leaves_tree() -> void:
	var fx := _make_fx()
	Engine.time_scale = 1.0
	fx.hitstop(0.1)
	fx.free()
	assert_almost_eq(Engine.time_scale, 1.0, 0.001, "restored on exit:")
	Engine.time_scale = 1.0


func test_confetti_frees_itself() -> void:
	var fx := _make_fx()
	var p: CPUParticles2D = fx.confetti(Vector2(100, 200), 1000)
	assert_true(p.is_inside_tree(), "confetti not in tree")
	assert_true(p.amount <= FxScript.CONFETTI_MAX, "too many particles")
	assert_true(p.global_position.is_equal_approx(Vector2(100, 200)), "wrong position")
	var tween: Tween = p.get_meta(&"fx_tween")
	tween.custom_step(FxScript.CONFETTI_LIFETIME + 1.0)
	assert_true(p.is_queued_for_deletion(), "confetti should free itself")
	fx.free()


func test_pop_text_frees_itself() -> void:
	var fx := _make_fx()
	var node: Node2D = fx.pop_text(Vector2(50, 50), "+5")
	var label := node.get_child(0) as Label
	assert_eq(label.text, "+5", "digits stay:")
	var start_y := node.position.y
	var tween: Tween = node.get_meta(&"fx_tween")
	tween.custom_step(FxScript.POP_TEXT_DURATION * 0.5)
	assert_true(node.position.y < start_y, "text should rise")
	tween.custom_step(FxScript.POP_TEXT_DURATION)
	assert_true(node.is_queued_for_deletion(), "pop text should free itself")
	fx.free()


func test_flash_sets_then_restores_material() -> void:
	var fx := _make_fx()
	var sprite := Node2D.new()
	_tree.root.add_child(sprite)
	fx.flash(sprite)
	var mat := sprite.material as ShaderMaterial
	assert_true(mat != null, "flash material not applied")
	if mat != null:
		assert_almost_eq(float(mat.get_shader_parameter(&"flash")), 1.0)
	var tween: Tween = sprite.get_meta(&"fx_flash_tween")
	tween.custom_step(FxScript.FLASH_DURATION + 0.05)
	assert_true(sprite.material == null, "original material should be restored")
	sprite.free()
	fx.free()


func test_no_words_in_the_game() -> void:
	assert_true(FxScript.is_wordless("+5"), "digits")
	assert_true(FxScript.is_wordless("!"), "sign")
	assert_false(FxScript.is_wordless("POP !"), "word")
	assert_false(FxScript.is_wordless("Été"), "accented word")
	var fx := _make_fx()
	var node: Node2D = fx.pop_text(Vector2(50, 50), "BOING !")
	assert_false(node.get_child(0) is Label, "a word becomes a picture")
	node.free()
	fx.free()


func test_slowmo_returns_to_normal() -> void:
	Fx.slowmo(0.4, 0.05)
	assert_eq(Engine.time_scale, 0.4)
	for i in 120:
		await _tree.process_frame
	assert_eq(Engine.time_scale, 1.0)
	Engine.time_scale = 1.0


func test_fireworks_launch() -> void:
	var fw: Node2D = Fireworks.launch(_tree.root, Vector2.ZERO, 2, 100.0, 0.05, 100.0)
	assert_true(is_instance_valid(fw))
	await _tree.process_frame
	fw.queue_free()


func test_shockwave_radius_grows() -> void:
	var sw := preload("res://scripts/fx/shockwave.gd")
	assert_almost_eq(sw.ring_radius(0.0), 0.0)
	assert_true(sw.ring_radius(0.5) < sw.ring_radius(1.0))
	assert_almost_eq(sw.ring_radius(2.0), sw.MAX_RADIUS)


func test_blast_warp_front_and_fade() -> void:
	var bw := preload("res://scripts/fx/blast_warp.gd")
	assert_almost_eq(bw.front_radius(0.0, 300.0), 0.0)
	assert_true(bw.front_radius(0.3, 300.0) < bw.front_radius(0.8, 300.0))
	assert_almost_eq(bw.front_radius(2.0, 300.0), 300.0)
	assert_almost_eq(bw.fade_at(0.0), 1.0)
	assert_almost_eq(bw.fade_at(1.0), 0.0)
