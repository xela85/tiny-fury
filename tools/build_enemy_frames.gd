extends SceneTree
## Rebuilds the dinosaur enemies' SpriteFrames from their SVG frames:
##   assets/sprites/enemies/<enemy>/<enemy>_frames.tres
## Regenerate the SVGs first with tools/raptor_svg.py, tools/bodybuilder_svg.py,
## tools/sausage_dog_svg.py, tools/krakoukass_svg.py, tools/pterodactyl_svg.py
## tools/trex_svg.py, tools/ankylosaure_svg.py, tools/glacier_svg.py and tools/nuagosaure_svg.py, then:
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_enemy_frames.gd

const DIR := "res://assets/sprites/enemies/"

## enemy -> { animation -> [frame files, fps, loop] }
const ENEMIES := {
	"bodybuilder": {
		"walk": [["walk_1", "walk_2"], 5.0, true],
		"flex": [["flex"], 5.0, true],
		"squashed": [["squashed"], 5.0, false],
	},
	"sausage_dog": {
		"walk": [["walk_1", "walk_2"], 8.0, true],
		"bark": [["bark"], 5.0, true],
		"squashed": [["squashed"], 5.0, false],
	},
	"bodybuilder_boss": {
		"idle": [["idle"], 5.0, true],
		"walk": [["walk_1", "walk_2"], 5.0, true],
		"roar": [["roar"], 5.0, false],
		"dizzy": [["dizzy"], 5.0, true],
		"hug": [["hug"], 5.0, true],
	},
	"krakoukass": {
		"fly": [["fly_1", "fly_2"], 8.0, true],
		"cry": [["cry"], 5.0, true],
		"squashed": [["squashed"], 5.0, false],
	},
	"raptor": {
		"walk": [["walk_1", "walk_2"], 6.0, true],
		"squashed": [["squashed"], 5.0, false],
	},
	"pterodactyl": {
		"fly": [["fly_1", "fly_2"], 6.0, true],
		"squashed": [["squashed"], 5.0, false],
	},
	"ankylosaure": {
		"idle": [["idle"], 5.0, true],
		"walk": [["walk_1", "walk_2"], 4.0, true],
		"roar": [["roar"], 5.0, false],
		"dizzy": [["dizzy"], 5.0, true],
		"hug": [["hug"], 5.0, true],
	},
	"crab_king": {
		"idle": [["idle"], 5.0, true],
		"walk": [["walk_1", "walk_2"], 4.0, true],
		"roar": [["roar"], 5.0, false],
		"dizzy": [["dizzy"], 5.0, true],
		"hug": [["hug"], 5.0, true],
	},
	"glacier": {
		"idle": [["idle"], 5.0, true],
		"walk": [["walk_1", "walk_2"], 4.0, true],
		"roar": [["roar"], 5.0, false],
		"dizzy": [["dizzy"], 5.0, true],
		"hug": [["hug"], 5.0, true],
	},
	"nuagosaure": {
		"idle": [["idle"], 5.0, true],
		"walk": [["walk_1", "walk_2"], 4.0, true],
		"roar": [["roar"], 5.0, false],
		"dizzy": [["dizzy"], 5.0, true],
		"hug": [["hug"], 5.0, true],
	},
	"trex": {
		"idle": [["idle"], 5.0, true],
		"walk": [["walk_1", "walk_2"], 4.0, true],
		"roar": [["roar"], 5.0, false],
		"dizzy": [["dizzy"], 5.0, true],
		"hug": [["hug"], 5.0, true],
	},
}


func _init() -> void:
	var ok := true
	for enemy: String in ENEMIES:
		ok = _build(enemy, ENEMIES[enemy]) and ok
	quit(0 if ok else 1)


func _build(enemy: String, animations: Dictionary) -> bool:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim_name: String in animations:
		var spec: Array = animations[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, spec[1])
		frames.set_animation_loop(anim_name, spec[2])
		for file: String in spec[0]:
			var path := "%s%s/%s.svg" % [DIR, enemy, file]
			if ResourceLoader.exists("%s%s/%s.png" % [DIR, enemy, file]):
				path = "%s%s/%s.png" % [DIR, enemy, file]
			var tex: Texture2D = load(path)
			if tex == null:
				push_error("missing texture %s" % path)
				return false
			frames.add_frame(anim_name, tex)
	var out := "%s%s/%s_frames.tres" % [DIR, enemy, enemy]
	var err := ResourceSaver.save(frames, out)
	print("saved %s (%s)" % [out, error_string(err)])
	return err == OK
