extends "res://tests/test_case.gd"
## The two powers are needed: spiked raptors only pop with the scream (X / J),
## boulder walls only break with the rage (B / K), a fury crystal refills the
## gauge, a pictogram bubble teaches each power (no text).

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Fury := preload("res://scripts/player/fury.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")
const SpikedRaptorScene := preload("res://scenes/enemies/spiked_raptor.tscn")
const RageGate := preload("res://scripts/level/rage_gate.gd")
const FuryGem := preload("res://scripts/level/fury_gem.gd")
const PowerPrompt := preload("res://scripts/fx/power_prompt.gd")
const PowerBot := preload("res://tools/power_bot.gd")
const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const TICKS := 120
const LEVELS: Array[String] = ["jungle_1_1", "volcan_2_1", "banquise_3_1", "plage_4_1", "nuages_5_1",
	"bonbons_6_1", "jardin_7_1", "lune_8_1", "musique_9_1", "poney_10_1", "cirque_11_1", "horloge_12_1", "menage_13_1"]

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


func _floor_world() -> Array:
	var level := Node2D.new()
	_tree.root.add_child(level)
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4000, 40)
	shape.shape = rect
	floor_body.add_child(shape)
	floor_body.position = Vector2(500, 420)
	level.add_child(floor_body)
	var player: CharacterBody2D = PlayerScene.instantiate()
	level.add_child(player)
	player.global_position = Vector2(500, 330)
	return [level, player]


func test_one_button_per_power() -> void:
	Actions.register_actions()
	assert_true(Actions.POWER != Actions.RAGE, "two actions")
	var has_x := false
	var has_b := false
	for ev in InputMap.action_get_events(Actions.POWER):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_X:
			has_x = true
		assert_false(ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_B, "scream is not on B")
	for ev in InputMap.action_get_events(Actions.RAGE):
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_B:
			has_b = true
		assert_false(ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_X, "rage is not on X")
	assert_true(has_x and has_b, "scream = X, rage = B")
	assert_eq(ButtonGlyph.key_for("X"), "J")
	assert_eq(ButtonGlyph.key_for("B"), "K")


func test_prompt_rules() -> void:
	assert_eq(PowerPrompt.button_for(PowerPrompt.SCREAM), "X")
	assert_eq(PowerPrompt.button_for(PowerPrompt.RAGE), "B")
	assert_true(PowerPrompt.should_show(false, 300.0, 20.0), "near and not learned")
	assert_false(PowerPrompt.should_show(true, 300.0, 20.0), "learned: never again")
	assert_false(PowerPrompt.should_show(false, 900.0, 0.0), "too far")


func test_stomp_does_not_pop_a_spiked_raptor_but_scream_does() -> void:
	Actions.register_actions()
	var world := _floor_world()
	var level: Node2D = world[0]
	var player: CharacterBody2D = world[1]
	var raptor := SpikedRaptorScene.instantiate()
	level.add_child(raptor)
	raptor.global_position = player.global_position + Vector2(150, 40)
	await _frames(2)
	assert_false(raptor._stomp_pops(), "stomp does not pop it")
	assert_true(PowerBot.is_spiked(raptor), "spiked")
	player.facing = 1
	Input.action_press(Actions.POWER)
	await _frames(2)
	Input.action_release(Actions.POWER)
	await _frames(int(0.3 * TICKS))
	assert_false(raptor.is_alive(), "the scream pops it")
	level.queue_free()
	await _tree.process_frame


func test_rage_breaks_a_gate_and_only_rage() -> void:
	Actions.register_actions()
	var world := _floor_world()
	var level: Node2D = world[0]
	var player: CharacterBody2D = world[1]
	var gate := StaticBody2D.new()
	gate.set_script(RageGate)
	level.add_child(gate)
	gate.global_position = Vector2(700, 400)
	await _frames(3)
	assert_true(RageGate.touches(gate.global_position, Vector2(650, 380)), "touching")
	assert_false(RageGate.touches(gate.global_position, Vector2(300, 380)), "far")
	Input.action_press(Actions.POWER)
	await _frames(2)
	Input.action_release(Actions.POWER)
	player.global_position = Vector2(660, 360)
	await _frames(3)
	assert_false(gate.broken, "a scream does not break it")
	player.add_fury(Fury.MAX)
	assert_true(player.start_super_fury(), "rage started")
	await _frames(3)
	assert_true(gate.broken, "the rage breaks it")
	assert_true(player.fury.super_left <= RageGate.RAGE_LEFT + 0.05, "the wall spends the rage")
	level.queue_free()
	await _tree.process_frame


func test_gem_fills_the_gauge() -> void:
	var world := _floor_world()
	var level: Node2D = world[0]
	var player: CharacterBody2D = world[1]
	var gem := Area2D.new()
	gem.set_script(FuryGem)
	level.add_child(gem)
	gem.global_position = player.global_position
	await _frames(4)
	assert_true(player.fury.is_full(), "gauge full after the crystal")
	level.queue_free()
	await _tree.process_frame


func test_every_world_has_spiked_raptors_and_gates_have_room() -> void:
	var with_gate := 0
	for id in LEVELS:
		var level: Node = load("res://scenes/levels/%s.tscn" % id).instantiate()
		var raptors := 0
		var spiked := 0
		for m in level.get_node("EnemyMarkers").get_children():
			if String(m.name).begins_with("Raptor"):
				raptors += 1
				if m.get_meta(&"spiked", false):
					spiked += 1
		if raptors >= 2:
			assert_true(spiked >= 1, "%s: a spiked raptor" % id)
		var ground: TileMapLayer = level.get_node("Ground")
		var markers := level.get_node_or_null("PowerMarkers")
		if markers != null:
			for m in markers.get_children():
				if not String(m.name).begins_with("RageGate"):
					continue
				with_gate += 1
				var cell := Vector2i(int(m.position.x / 64.0), int(m.position.y / 64.0))
				assert_true(ground.get_cell_source_id(cell) != -1, "%s: solid ground under the gate" % id)
				for r in range(1, 6):
					assert_eq(ground.get_cell_source_id(Vector2i(cell.x, cell.y - r)), -1,
							"%s: room above the gate (row -%d)" % [id, r])
		level.free()
	assert_true(with_gate >= 8, "gates in most worlds: %d" % with_gate)
