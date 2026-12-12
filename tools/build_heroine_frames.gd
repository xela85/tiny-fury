extends SceneTree
## Rebuilds assets/sprites/heroine/heroine_frames.tres from the SVG frames.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_heroine_frames.gd

const DIR := "res://assets/sprites/heroine/"
const OUT := DIR + "heroine_frames.tres"

## name -> [frame files, fps, loop]
const ANIMATIONS := {
	"idle": [["idle_1", "idle_2"], 3.0, true],
	"run": [["run_1", "run_2", "run_3", "run_4"], 10.0, true],
	"jump": [["jump"], 5.0, true],
	"fall": [["fall"], 5.0, true],
	"hurt": [["hurt"], 5.0, false],
	"power": [["power"], 5.0, true],
}


func _init() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim_name: String in ANIMATIONS:
		var spec: Array = ANIMATIONS[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, spec[1])
		frames.set_animation_loop(anim_name, spec[2])
		for file: String in spec[0]:
			var tex: Texture2D = load(DIR + file + ".svg")
			if tex == null:
				push_error("missing texture %s" % file)
				quit(1)
				return
			frames.add_frame(anim_name, tex)
	var err := ResourceSaver.save(frames, OUT)
	print("saved %s (%s)" % [OUT, error_string(err)])
	quit(0 if err == OK else 1)
