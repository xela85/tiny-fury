extends "res://tests/test_case.gd"
## The web export drops script variables of packed array types (points, names...)
## saved in a level: it works in the editor and in the bot, and breaks online.
## Keep such data in child nodes or in the script instead.


func test_no_packed_array_in_the_scripts_of_a_level() -> void:
	for entry in GameProgress.LEVELS:
		var state: SceneState = (load(entry["scene"]) as PackedScene).get_state()
		for i in state.get_node_count():
			var script_props := {}
			for k in state.get_node_property_count(i):
				var value: Variant = state.get_node_property_value(i, k)
				if value is Script:
					for p in (value as Script).get_script_property_list():
						script_props[StringName(p["name"])] = true
			for k in state.get_node_property_count(i):
				var prop := state.get_node_property_name(i, k)
				if script_props.has(prop):
					assert_true(typeof(state.get_node_property_value(i, k)) < TYPE_ARRAY,
							"%s: %s.%s is an array, lost in the web export" % [entry["id"], state.get_node_name(i), prop])
