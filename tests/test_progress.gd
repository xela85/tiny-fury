extends "res://tests/test_case.gd"
## Star progression: banking, unlocks, rewards, world map.

const Map := preload("res://scripts/ui/world_map.gd")
const Scream := preload("res://scripts/player/scream.gd")
const FuryScript := preload("res://scripts/player/fury.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_rewards_thresholds() -> void:
	assert_eq(GameProgress.rewards_for(0).size(), 0, "none at 0:")
	assert_eq(GameProgress.rewards_for(15).size(), 1, "hat at 15:")
	assert_eq(GameProgress.rewards_for(700).size(), GameProgress.REWARDS.size(), "all:")
	assert_eq(GameProgress.stars_to_next(10), 5, "5 to the hat:")
	assert_eq(GameProgress.stars_to_next(999), 0, "nothing left:")
	var last := 0
	for reward in GameProgress.REWARDS:
		assert_true(int(reward["stars"]) > last, "sorted thresholds")
		last = int(reward["stars"])


func test_rewards_spread_over_whole_game() -> void:
	var all := 0
	for level in GameProgress.LEVELS:
		all += int(level["stars"])
	assert_true(int(GameProgress.REWARDS[-1]["stars"]) >= all * 0.85, "last reward near the end")
	assert_true(GameProgress.REWARDS.size() >= 12, "about 12 steps")
	var ids := {}
	for reward in GameProgress.REWARDS:
		assert_true(not ids.has(reward["id"]), "unique id")
		ids[reward["id"]] = true


func test_reachable_with_all_stars() -> void:
	var all := 0
	for level in GameProgress.LEVELS:
		all += int(level["stars"])
	assert_true(all >= int(GameProgress.REWARDS[-1]["stars"]), "last reward reachable")


func test_bank_keeps_best_and_unlocks() -> void:
	GameProgress.reset_all()
	assert_eq(GameProgress.total_stars(), 0, "empty:")
	assert_true(GameProgress.is_unlocked(0, GameProgress.done_map()), "first open")
	assert_false(GameProgress.is_unlocked(1, GameProgress.done_map()), "second closed")
	assert_eq(GameProgress.bank_level("jungle", 12, true), 12, "gain:")
	assert_eq(GameProgress.bank_level("jungle", 5, true), 0, "never lowers:")
	assert_eq(GameProgress.bank_level("jungle", 20, true), 8, "gain 8:")
	assert_eq(GameProgress.total_stars(), 20, "total:")
	assert_eq(GameProgress.total_without("jungle"), 0, "without jungle:")
	assert_true(GameProgress.is_unlocked(1, GameProgress.done_map()), "volcano open")
	assert_eq(GameProgress.current_index(GameProgress.done_map()), 1, "map starts on volcano:")
	GameProgress.bank_level("volcan", 3, false)
	assert_false(GameProgress.is_unlocked(2, GameProgress.done_map()), "unfinished does not open")
	GameProgress.reset_all()


func test_map_selection() -> void:
	var done := {"jungle": true}
	assert_eq(Map.move_selection(0, 1, done), 1, "to volcano")
	assert_eq(Map.move_selection(1, 1, done), 1, "banquise still closed")
	assert_eq(Map.move_selection(0, -1, done), 0, "left edge")
	var m := int(GameProgress.LEVELS[0]["stars"])
	assert_eq(Map.ring_filled("jungle", 0), 0, "0 %")
	assert_eq(Map.ring_filled("jungle", 1), 1, "any star lights one")
	assert_eq(Map.ring_filled("jungle", m / 4), 2, "25 %")
	assert_eq(Map.ring_filled("jungle", m / 2), 4, "50 %")
	assert_eq(Map.ring_filled("jungle", m * 3 / 4), 6, "75 %")
	assert_eq(Map.ring_filled("jungle", m - 1), 7, "almost full is not full")
	assert_eq(Map.ring_filled("jungle", m), 8, "100 %")
	assert_true(Map.is_complete("jungle", m + 5), "complete")
	assert_false(Map.is_complete("jungle", m - 1), "not complete")
	var view := Vector2(1920, 1080)
	assert_true(Map.node_position(0, view).x < Map.node_position(4, view).x, "left to right")


func test_power_rewards() -> void:
	var scream := Scream.new()
	var base := scream.reach()
	scream.range_mult = 1.5
	assert_true(scream.reach() == base * 1.5 or base == 0.0, "scream reaches further")
	var fury := FuryScript.new()
	fury.gain_mult = 1.5
	assert_eq(fury.add(20), 30, "bolt gives more:")


func test_player_wears_rewards() -> void:
	GameProgress.reset_all()
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	_tree.root.add_child(player)
	await _tree.process_frame
	player.add_star(35)
	assert_true(player.hat != null and player.cape != null, "hat and cape")
	assert_eq(player.scream.range_mult, 1.0, "no giant scream yet:")
	player.add_star(65)
	assert_eq(player.scream.range_mult, GameProgress.SCREAM_RANGE_MULTIPLIER, "giant scream:")
	player.add_star(560) # 660 in all: the crown
	assert_true(player.wings != null and player.has_node("Aura") and player.has_node("BootSparks"), "wings, aura, boots")
	assert_true(player.hat is HeroCrown, "crown replaces hat")
	player.queue_free()
	await _tree.process_frame
	# Replaying a level never counts its stars twice.
	var again: Node = load("res://scenes/player/player.tscn").instantiate()
	_tree.root.add_child(again)
	await _tree.process_frame
	again.reward_other = 0
	again.reward_best = 14
	again.add_star(14)
	assert_eq(again.reward_total(), 14, "no double count:")
	again.queue_free()
	await _tree.process_frame
	GameProgress.reset_all()


func test_map_scene_runs() -> void:
	GameProgress.reset_all()
	var map: Node = load("res://scenes/ui/world_map.tscn").instantiate()
	_tree.root.add_child(map)
	await _tree.process_frame
	await _tree.process_frame
	assert_eq(map.selected, 0, "starts on jungle:")
	map.input_grace = 0.0
	var chosen := []
	map.level_chosen.connect(func(i: int) -> void: chosen.append(i))
	map.play_selected()
	assert_eq(chosen, [0], "level 0 chosen:")
	map.queue_free()
	await _tree.process_frame


func test_trails() -> void:
	GameProgress.reset_all()
	assert_eq(GameProgress.trails_for(59).size(), 0, "none below 60:")
	assert_eq(GameProgress.trails_for(205).size(), 2, "two at 205:")
	assert_eq(GameProgress.cycle_trail("", 205, 1), "trail_hearts", "first:")
	assert_eq(GameProgress.cycle_trail("trail_rainbow", 205, 1), "", "wraps to none:")
	assert_eq(GameProgress.cycle_trail("", 205, -1), "trail_rainbow", "back:")
	GameProgress.bank_level("jungle", 60, true)
	GameProgress.set_chosen_trail("trail_hearts")
	assert_eq(GameProgress.chosen_trail(), "trail_hearts", "saved:")
	GameProgress.set_chosen_trail("trail_stars")
	assert_eq(GameProgress.chosen_trail(), "", "not won yet:")
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	GameProgress.set_chosen_trail("trail_hearts")
	_tree.root.add_child(player)
	await _tree.process_frame
	assert_true(player.get_node_or_null("Trail") != null, "trail worn")
	player.queue_free()
	await _tree.process_frame
	GameProgress.reset_all()


func test_reset_button_forgets_progress() -> void:
	GameProgress.persist = false
	GameProgress.bank_level("jungle", 20, true)
	assert_true(GameProgress.total_stars() > 0)
	var map: Node = load("res://scenes/ui/world_map.tscn").instantiate()
	_tree.root.add_child(map)
	map.do_reset()
	assert_eq(GameProgress.total_stars(), 0)
	map.queue_free()
