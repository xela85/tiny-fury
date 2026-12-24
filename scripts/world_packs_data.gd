class_name WorldPacksData
extends RefCounted
## Which world needs which file (pure, no autoload): used by the web export
## (tools/export_plugin) to cut one pack per world, and by tools/world_deps.gd.

const BASE_ROOTS: Array[String] = [
	"res://scenes/ui/title.tscn",
	"res://scenes/ui/world_map.tscn",
	"res://scenes/main.tscn",
	"res://scenes/player/player.tscn",
]

## Scripts whose literal res:// paths must stay in the first download.
const BASE_SCANNED: Array[String] = [
	"res://scripts/ui/world_map.gd",
	"res://scripts/ui/title.gd",
]


## One entry per level (GameProgress.LEVELS), read without loading the game.
static func world_scenes() -> Dictionary:
	var out := {}
	var gp: Script = load("res://scripts/progress.gd")
	for lv: Dictionary in gp.get("LEVELS"):
		out[lv["id"]] = lv["scene"]
	return out


static func pack_name(world: String) -> String:
	return "world_%s.pck" % world


static var _class_cache := {}
static var _regexes := {}


## Direct dependencies of one file, as plain res:// paths. `scan` also reads
## the literal `res://...` strings of a script (load("res://...")).
static func deps_of(path: String, scan := false) -> Array[String]:
	var out: Array[String] = []
	for d in ResourceLoader.get_dependencies(path):
		var p := String(d).get_slice("::", String(d).get_slice_count("::") - 1)
		if p.begins_with("uid://"):
			var id := ResourceUID.text_to_id(p)
			if ResourceUID.has_id(id):
				p = ResourceUID.get_id_path(id)
		if p.begins_with("res://"):
			out.append(p)
	if path.ends_with(".gd") and (scan or _classes().has("@all")):
		var src := FileAccess.get_file_as_string(path)
		# Scripts named by `class_name` need no path: resolve them too.
		var classes := _classes()
		for m in _regex("\\b[A-Z][A-Za-z0-9]+\\b").search_all(src):
			var cp: String = classes.get(m.get_string(), "")
			if cp != "" and cp != path:
				out.append(cp)
		if scan:
			for m in _regex("res://[A-Za-z0-9_/.\\-]+\\.[a-z0-9]+").search_all(src):
				var q := m.get_string()
				if FileAccess.file_exists(q):
					out.append(q)
	return out


## Everything reachable from `roots`. Scripts in `no_scan` are not read for
## literal paths (shared scripts list the assets of every world).
static func closure(roots: Array, no_scan := {}, scan := true) -> Dictionary:
	var seen := {}
	var todo: Array = roots.duplicate()
	while not todo.is_empty():
		var p: String = todo.pop_back()
		if seen.has(p) or not FileAccess.file_exists(p):
			continue
		seen[p] = true
		for d in deps_of(p, scan and not no_scan.has(p)):
			todo.append(d)
	return seen


## Music tracks a level plays (the `music` export of its scene, plus the
## backwards copy of the Horloge) read from the scene text.
static func music_of(scene: String) -> Array[String]:
	var out: Array[String] = []
	var text := FileAccess.get_file_as_string(scene)
	var re := RegEx.create_from_string("music = &\"([a-z_]+)\"")
	for m in re.search_all(text):
		var n := m.get_string(1)
		for f in [n, n + "_rev"]:
			var p := "res://assets/audio/music/%s.ogg" % f
			if FileAccess.file_exists(p):
				out.append(p)
	return out


## Loaded by name from shared code in every world (found by tools/check_packs.sh):
## they stay in the first download.
const PINS: Array[String] = [
	"res://assets/ai/bodybuilder/",
	"res://assets/ai/krakoukass/",
	"res://assets/ai/bat/",
	"res://assets/audio/sfx/",
	"res://assets/audio/music/boss_loop.ogg",
	"res://scripts/level/horloge/",
]

## assets/sprites/tiles/<folder> -> world, where the folder is not named like it.
const TILE_DIRS := {
	"jungle": "jungle", "volcano": "volcan", "ice": "banquise", "beach": "plage",
	"jardin": "jardin", "bonbons": "bonbons", "lune": "lune", "musique": "musique",
	"poney": "poney", "cirque": "cirque", "horloge": "horloge", "menage": "menage", "nuages": "nuages",
}

## Extra files a world needs besides its level scene.
const EXTRA_ROOTS := {
	"nuages": ["res://scenes/ui/ending.tscn"],  # the last world ends on the closing scene
}


## path -> world id owning it; files absent from the result (or "") belong to
## the first download. The first world is part of it, so are files shared by
## several worlds or that analysis cannot place (safe default).
static func compute_owners() -> Dictionary:
	var scenes := world_scenes()
	var first: String = scenes.keys()[0]
	var base := closure(BASE_ROOTS, {}, false)
	var base_plain := base.duplicate()
	# The map shows the first world's art by path (the others use previews).
	for sp in BASE_SCANNED:
		for d in deps_of(sp, true):
			if not d.ends_with(".gd") and (d.contains("/" + first + "_") or d.contains("/" + first + "/")):
				base.merge(closure([d], {}, false))
	var per_world := {}
	for w: String in scenes:
		var roots: Array = [scenes[w]]
		roots.append_array(EXTRA_ROOTS.get(w, []))
		roots.append_array(music_of(scenes[w]))
		per_world[w] = closure(roots, base_plain)
	base.merge(per_world[first])
	per_world.erase(first)
	var owners := {}
	for w: String in per_world:
		for p: String in per_world[w]:
			if base.has(p):
				continue
			owners[p] = "" if owners.has(p) else w  # "" = shared by several worlds
	# Art and music loaded by name (`load("res://assets/ai/%s/...")`) are not
	# reachable by path: give such a folder or track to the one world whose own
	# files name it.
	var texts := {}
	for w: String in per_world:
		texts[w] = FileAccess.get_file_as_string(scenes[w])
	for p: String in owners:
		var w: String = owners[p]
		if w != "":
			texts[w] += p + "\n"
			if p.ends_with(".gd") or p.ends_with(".tscn") or p.ends_with(".tres"):
				texts[w] += FileAccess.get_file_as_string(p)
	var named: Array[String] = []
	for root in ["res://assets/ai/", "res://assets/sprites/enemies/"]:
		for d in DirAccess.get_directories_at(root):
			named.append(root + d)
	for f in DirAccess.get_files_at("res://assets/ai/props/"):
		if f.ends_with(".png"):
			named.append("res://assets/ai/props/" + f)
	for f in DirAccess.get_files_at("res://assets/audio/music/"):
		if f.ends_with(".ogg"):
			named.append("res://assets/audio/music/" + f)
	for item in named:
		if base.has(item):
			continue
		var token := item.get_file().get_basename()
		var hits: Array[String] = []
		for w: String in texts:
			if (texts[w] as String).contains(token):
				hits.append(w)
		if hits.size() != 1:
			continue
		for p in (_files_under(item) if DirAccess.dir_exists_absolute(item) else [item]):
			if not base.has(p) and (not owners.has(p) or owners[p] == hits[0]):
				owners[p] = hits[0]
	# A world's own tile folder (art nothing names any more goes with its world).
	for dir: String in TILE_DIRS:
		var w: String = TILE_DIRS[dir]
		if w == first:
			continue
		for p in _files_under("res://assets/sprites/tiles/" + dir):
			if not base.has(p) and not owners.has(p):
				owners[p] = w
	# Backgrounds are named after their world (volcan_far.jpg, ...).
	for f in DirAccess.get_files_at("res://assets/ai/background/"):
		var w := f.get_slice("_", 0)
		var p := "res://assets/ai/background/" + f
		if w != first and scenes.has(w) and not base.has(p) and not owners.has(p) and not f.ends_with(".import"):
			owners[p] = w
	for p: String in owners.keys():
		for pin in PINS:
			if p.begins_with(pin):
				owners.erase(p)
				break
	return owners


static func _files_under(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".import") and not f.ends_with(".uid"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files_under(dir + "/" + d))
	return out


static func _classes() -> Dictionary:
	if _class_cache.is_empty():
		for c: Dictionary in ProjectSettings.get_global_class_list():
			_class_cache[c["class"]] = c["path"]
		_class_cache["@all"] = ""
	return _class_cache


static func _regex(pattern: String) -> RegEx:
	if not _regexes.has(pattern):
		_regexes[pattern] = RegEx.create_from_string(pattern)
	return _regexes[pattern]
