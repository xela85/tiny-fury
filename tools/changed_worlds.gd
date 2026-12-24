extends SceneTree
## Which worlds does a change touch? CI only replays those (a change in the
## common code touches them all). Reads one changed path per line in the file
## given after `--`, prints "worlds=all", "worlds=none" or "worlds=jungle,plage".
##   godot --headless --path . -s res://tools/changed_worlds.gd -- files.txt
## Nothing to declare for a new world: the links between files are read from
## the scenes and scripts (scripts/world_packs_data.gd). A file that cannot be
## placed counts as common code.

const Data := preload("res://scripts/world_packs_data.gd")

## Common to every world, whatever uses them.
const COMMON_ROOTS: Array[String] = [
	"res://scenes/ui/title.tscn",
	"res://scenes/ui/world_map.tscn",
	"res://scenes/player/player.tscn",
	"res://scripts/level/level.gd",
]
## Never change how a world plays or looks: notes, and the generators of art,
## sounds and levels (what they generate is in the repository too).
const NO_EFFECT: Array[String] = ["docs/", ".claude/", "tests/", "tools/build_", "tools/music/", "tools/sfx/", "tools/paint/"]


func _init() -> void:
	var list := OS.get_cmdline_user_args()[0]
	print("worlds=" + answer(FileAccess.get_file_as_string(list).split("\n", false)))
	quit()


static var _common := {}
static var _owners := {}
static var _closures := {}


## Which file is used by which world: ~2 s, read once.
static func _read_links(ids: Array) -> void:
	_common = Data.closure(COMMON_ROOTS, {}, false)
	_owners = Data.compute_owners()
	for w: String in ids:
		var scene: String = Data.world_scenes()[w]
		_closures[w] = Data.closure([scene] + Data.music_of(scene) + Data.EXTRA_ROOTS.get(w, []), _common)


## "all", "none" or the ids separated by commas.
static func answer(files: PackedStringArray) -> String:
	var ids: Array = Data.world_scenes().keys()
	if _closures.is_empty():
		_read_links(ids)
	var hit := {}
	for file in files:
		var worlds := _worlds_of(file.strip_edges(), ids, _common, _owners, _closures)
		if worlds.size() == ids.size():
			return "all"
		for w: String in worlds:
			hit[w] = true
	var out := ids.filter(func(w: String) -> bool: return hit.has(w))
	return ",".join(PackedStringArray(out)) if not out.is_empty() else "none"


static func _worlds_of(file: String, ids: Array, common: Dictionary, owners: Dictionary, closures: Dictionary) -> Array:
	for w: String in ids:
		# Its own tests, builder or art generator.
		if file.begins_with("tests/test_level_%s_" % w) or file.begins_with("tests/test_playthrough_%s_" % w) \
				or file.begins_with("tools/build_%s_" % w) or file.begins_with("tools/%s/" % w):
			return [w]
	# What every test runs on.
	if file.begins_with("tests/test_case.gd") or file.begins_with("tests/run_tests.gd"):
		return ids
	if file.ends_with(".md") or file.ends_with("_svg.py"):
		return []
	for start in NO_EFFECT:
		if file.begins_with(start):
			return []
	var path := "res://" + file.trim_suffix(".import").trim_suffix(".uid")
	if common.has(path):
		return ids
	for pin in Data.PINS:
		if path.begins_with(pin):
			return ids
	if owners.get(path, "") != "":
		return [owners[path]]
	var users := ids.filter(func(w: String) -> bool: return closures[w].has(path))
	return users if not users.is_empty() else ids
