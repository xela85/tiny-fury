@tool
extends EditorExportPlugin
## A preset whose custom features hold `pack_<world>` exports only the files
## that world alone needs; every other preset (the base one) leaves them out.
## Which world needs which file: scripts/world_packs_data.gd.

const Data := preload("res://scripts/world_packs_data.gd")

var _owners := {}
var _target := ""


func _get_name() -> String:
	return "WorldPacks"


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_target = ""
	for f in features:
		if f.begins_with("pack_"):
			_target = f.substr(5)
	_owners = Data.compute_owners()


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	# Everything is loaded at startup: the base export keeps every file (only a pack_<world> preset cuts).
	if _target == "":
		return
	var world: String = _owners.get(path, "")
	if world != _target:
		skip()
