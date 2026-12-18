extends SceneTree
## Writes build/owners.tsv: "<res path>\t<world>" for every file a world pack
## holds (the rest stays in the first download). Used by tools/check_packs.sh.
const Data := preload("res://scripts/world_packs_data.gd")


func _init() -> void:
	var f := FileAccess.open("res://build/owners.tsv", FileAccess.WRITE)
	var owners := Data.compute_owners()
	for p: String in owners:
		if owners[p] != "":
			f.store_line("%s\t%s" % [p, owners[p]])
	f.close()
	quit()
