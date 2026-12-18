extends SceneTree
## Debug: what each web pack holds, and what stays in the first download.
## `godot --headless --path . -s res://tools/world_deps.gd`
const Data := preload("res://scripts/world_packs_data.gd")


func _init() -> void:
	var owners := Data.compute_owners()
	var per := {}
	var base_dirs := {}
	for p in _all("res://assets"):
		if p.get_extension() in ["import", "uid", "md"]:
			continue
		var n := FileAccess.get_file_as_bytes(p).size()
		var w: String = owners.get(p, "")
		per[w] = int(per.get(w, 0)) + n
		if w == "":
			var d := p.get_base_dir()
			base_dirs[d] = int(base_dirs.get(d, 0)) + n
	for w: String in per:
		print("%-10s %6.1f MB (source files)" % [w if w != "" else "(base)", per[w] / 1048576.0])
	var dirs := base_dirs.keys()
	dirs.sort_custom(func(a: String, b: String) -> bool: return base_dirs[a] > base_dirs[b])
	print("-- biggest folders staying in the first download:")
	for d: String in dirs.slice(0, 25):
		print("%6.2f MB %s" % [base_dirs[d] / 1048576.0, d])
	quit()


func _all(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_all(dir + "/" + d))
	return out
