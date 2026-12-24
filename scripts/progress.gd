class_name GameProgress
extends RefCounted
## Saved progress of the game: stars banked per level, levels reached and the
## rewards those stars unlock. Pure static functions + a tiny ConfigFile save
## (user://progress.cfg). Nothing is ever lost or locked behind a punishment:
## stars only add up, levels can be replayed to find the missing ones.

## The world map order. `scene` is loaded from the map, `stars` is the number
## of stars hidden in the level (for the "x / y" counter on the map).
const LEVELS: Array[Dictionary] = [
	{"id": "jungle", "name": "Jungle", "scene": "res://scenes/levels/jungle_1_1.tscn", "stars": 58, "color": Color("#4cc35a")},
	{"id": "volcan", "name": "Volcan", "scene": "res://scenes/levels/volcan_2_1.tscn", "stars": 58, "color": Color("#ff7a2f")},
	{"id": "banquise", "name": "Banquise", "scene": "res://scenes/levels/banquise_3_1.tscn", "stars": 70, "color": Color("#7fd6ff")},
	{"id": "plage", "name": "Plage", "scene": "res://scenes/levels/plage_4_1.tscn", "stars": 63, "color": Color("#ffd36b")},
	{"id": "jardin", "name": "Jardin", "scene": "res://scenes/levels/jardin_7_1.tscn", "stars": 69, "color": Color("#7fd65a")},
	{"id": "bonbons", "name": "Bonbons", "scene": "res://scenes/levels/bonbons_6_1.tscn", "stars": 66, "color": Color("#ff7ad9")},
	{"id": "lune", "name": "Lune", "scene": "res://scenes/levels/lune_8_1.tscn", "stars": 67, "color": Color("#b48cff")},
	{"id": "musique", "name": "Musique", "scene": "res://scenes/levels/musique_9_1.tscn", "stars": 92, "color": Color("#ff8fc8")},
	{"id": "poney", "name": "Poney", "scene": "res://scenes/levels/poney_10_1.tscn", "stars": 81, "color": Color("#ffb36b")},
	{"id": "cirque", "name": "Cirque", "scene": "res://scenes/levels/cirque_11_1.tscn", "stars": 60, "color": Color("#e8394a")},
	{"id": "horloge", "name": "Horloge", "scene": "res://scenes/levels/horloge_12_1.tscn", "stars": 59, "color": Color("#d9a94a")},
	{"id": "menage", "name": "Ménage", "scene": "res://scenes/levels/menage_13_1.tscn", "stars": 94, "color": Color("#6fcfd8")},
	{"id": "nuages", "name": "Nuages", "scene": "res://scenes/levels/nuages_5_1.tscn", "stars": 74, "color": Color("#c9b8ff")},
]

## What the total of stars unlocks. `kind` is read by the heroine.
const REWARDS: Array[Dictionary] = [
	{"id": "hat", "stars": 15, "name": "Chapeau étoilé", "icon": "hat"},
	{"id": "cape", "stars": 35, "name": "Cape de super-héroïne", "icon": "cape"},
	{"id": "trail_hearts", "stars": 60, "name": "Traînée de cœurs", "icon": "hearts"},
	{"id": "scream", "stars": 100, "name": "Hurlement géant", "icon": "scream"},
	{"id": "wings", "stars": 150, "name": "Ailes de fée", "icon": "wings"},
	{"id": "trail_rainbow", "stars": 205, "name": "Traînée arc-en-ciel", "icon": "rainbow"},
	{"id": "fury", "stars": 265, "name": "Colère express", "icon": "fury"},
	{"id": "aura", "stars": 330, "name": "Aura scintillante", "icon": "aura"},
	{"id": "trail_stars", "stars": 400, "name": "Traînée d'étoiles", "icon": "stars"},
	{"id": "boots", "stars": 470, "name": "Bottes à étincelles", "icon": "boots"},
	{"id": "halo", "stars": 540, "name": "Halo de cœurs", "icon": "halo"},
	{"id": "crown", "stars": 700, "name": "Couronne en or", "icon": "crown"},
	{"id": "trail_bubbles", "stars": 780, "name": "Traînée de bulles", "icon": "bubbles"},
]

## Trails she can leave behind her (chosen on the map). id -> colours.
const TRAILS := {
	"trail_hearts": [Color("#ff5fa2"), Color("#ff9ec8")],
	"trail_rainbow": [Color("#ff3b5c"), Color("#ffd93b"), Color("#4cc35a"), Color("#3bb0ff"), Color("#b05cff")],
	"trail_stars": [Color("#ffd93b"), Color("#fff3a0")],
	"trail_bubbles": [Color("#bff4ff"), Color("#ffffff"), Color("#ffc4ec")],
}

## The giant scream reaches this much further.
const SCREAM_RANGE_MULTIPLIER := 1.5
## The fury gauge fills this much faster with "Colère express".
const FURY_GAIN_MULTIPLIER := 1.5

## Tests switch `persist` off (or point `save_path` to a temp file).
static var persist := true
static var save_path := "user://progress.cfg"
## Level just finished, so the map can celebrate (index, -1 = none).
static var just_finished := -1
## Rewards already announced in this game session (map pop-ups).
static var _cache := {}


# --- Pure rules ---------------------------------------------------------------

## Pure: rewards (dictionaries of REWARDS) unlocked with `total` stars.
static func rewards_for(total: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for reward in REWARDS:
		if total >= int(reward["stars"]):
			out.append(reward)
	return out


static func has_reward(total: int, id: String) -> bool:
	for reward in rewards_for(total):
		if reward["id"] == id:
			return true
	return false


## Pure: the next reward still to win (empty when all are won).
static func next_reward(total: int) -> Dictionary:
	for reward in REWARDS:
		if total < int(reward["stars"]):
			return reward
	return {}


## Pure: stars missing to the next reward (0 when all are won).
static func stars_to_next(total: int) -> int:
	var next := next_reward(total)
	return 0 if next.is_empty() else int(next["stars"]) - total


## Pure: index in LEVELS of a level id (-1 if unknown).
static func level_index(id: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i]["id"] == id:
			return i
	return -1


## Pure: is level `index` open? The first one always is; each next level opens
## when the one before was finished. `done` maps level id -> bool.
static func is_unlocked(index: int, done: Dictionary) -> bool:
	if index <= 0:
		return true
	if index >= LEVELS.size():
		return false
	# A level already finished stays open (a world inserted later in the map
	# never locks what the child has already played).
	if bool(done.get(LEVELS[index]["id"], false)):
		return true
	return bool(done.get(LEVELS[index - 1]["id"], false))


## Pure: index of the level the map should start on: the first unfinished one.
static func current_index(done: Dictionary) -> int:
	for i in LEVELS.size():
		if not bool(done.get(LEVELS[i]["id"], false)):
			return i
	return LEVELS.size() - 1


# --- Save file ----------------------------------------------------------------

static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	if persist:
		cfg.load(save_path)
	else:
		for key in _cache:
			var parts: PackedStringArray = String(key).split("/")
			cfg.set_value(parts[0], parts[1], _cache[key])
	return cfg


static func _save(cfg: ConfigFile) -> void:
	if persist:
		cfg.save(save_path)
		return
	_cache.clear()
	for section in cfg.get_sections():
		for key in cfg.get_section_keys(section):
			_cache["%s/%s" % [section, key]] = cfg.get_value(section, key)


## Forgets everything (tests; "new game").
static func reset_all() -> void:
	_cache.clear()
	just_finished = -1
	if persist:
		DirAccess.remove_absolute(save_path)


static func best_stars(id: String) -> int:
	return int(_load().get_value("stars", id, 0))


static func is_done(id: String) -> bool:
	return bool(_load().get_value("done", id, false))


static func done_map() -> Dictionary:
	var out := {}
	var cfg := _load()
	for level in LEVELS:
		out[level["id"]] = bool(cfg.get_value("done", level["id"], false))
	return out


## Stars banked over all levels.
static func total_stars() -> int:
	var total := 0
	var cfg := _load()
	for level in LEVELS:
		total += int(cfg.get_value("stars", level["id"], 0))
	return total


## Stars banked in every level except `id` (the level being played).
static func total_without(id: String) -> int:
	return total_stars() - best_stars(id)


## Keeps the best star count of a level (never lowers it). `finished` marks
## the level done. Returns the stars newly gained in the total.
static func bank_level(id: String, stars: int, finished: bool) -> int:
	if id == "":
		return 0
	var cfg := _load()
	var before := int(cfg.get_value("stars", id, 0))
	var best := maxi(before, stars)
	cfg.set_value("stars", id, best)
	if finished:
		cfg.set_value("done", id, true)
	_save(cfg)
	return best - before


## The total at which the player last saw the map (to announce new rewards).
static func seen_total() -> int:
	return int(_load().get_value("map", "seen_total", 0))


static func set_seen_total(total: int) -> void:
	var cfg := _load()
	cfg.set_value("map", "seen_total", total)
	_save(cfg)


## Pure: trail ids won with `total` stars, in reward order.
static func trails_for(total: int) -> Array[String]:
	var out: Array[String] = []
	for reward in rewards_for(total):
		if TRAILS.has(reward["id"]):
			out.append(String(reward["id"]))
	return out


## Pure: next choice when cycling through "" (none) + the won trails.
static func cycle_trail(current: String, total: int, step: int) -> String:
	var options: Array[String] = [""]
	options.append_array(trails_for(total))
	var i := options.find(current)
	return options[posmod(maxi(i, 0) + step, options.size())]


## The trail she wears ("" = none); forgotten if no longer won.
static func chosen_trail() -> String:
	var id := String(_load().get_value("map", "trail", ""))
	return id if id in trails_for(total_stars()) else ""


static func set_chosen_trail(id: String) -> void:
	var cfg := _load()
	cfg.set_value("map", "trail", id)
	_save(cfg)
