extends SceneTree
## Takes in-game screenshots for visual QA (needs a real renderer, not --headless):
##   xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 \
##       -s res://tools/screenshot.gd -- [options]
## Options (all optional):
##   --scene=res://scenes/main.tscn   scene to load
##   --frames=30,240,480              frames (process frames) at which to capture
##   --right                          hold "move_right" the whole time
##   --jump                           tap "jump" regularly (every JUMP_EVERY frames)
##   --prefix=main                    PNG file name prefix
##   --start-x=11800                  teleport the heroine to this x (px) first, e.g. to see a boss arena
##   --start-y=-600                   also teleport to this y (px), e.g. to see the volcano chimney
##   --no-watercolor                  capture without the watercolor filter
##   --jpg                            save JPEG (quality 85) instead of PNG, for small files
##   --width=960                      scale the image down to this width (keeps aspect ratio)
##   --name=title                     exact file name (without extension); only with one frame
##   --shot="name|res://scene.tscn|240|right|jump"
##                                    repeatable: several scenes in ONE Godot launch (much faster
##                                    than one launch per scene); one frame each, saved as <name>.
##                                    "right" / "jump" are optional. --jpg, --width apply to all.
##                                    "at=2420,-2700" teleports the heroine there first (boss arenas).
## Images are written to build/screenshots/<prefix>_<frame>.png (or .jpg).

const Actions := preload("res://scripts/autoload/input_setup.gd")
const WatercolorScript := preload("res://scripts/fx/watercolor.gd")

var _start_x := 0.0
var _start_y := 0.0
const OUT_DIR := "res://build/screenshots"
const JUMP_EVERY := 45
const JUMP_HOLD := 15

var _scene_path := "res://scenes/main.tscn"
var _frames: Array[int] = [30]
var _hold_right := false
var _jump := false
var _prefix := ""
var _watercolor := true
var _jpg := false
var _width := 0
var _name := ""
## Shots given with --shot (gallery mode): {name, scene, frame, right, jump}.
var _shots: Array[Dictionary] = []


func _initialize() -> void:
	_parse_args(OS.get_cmdline_user_args())
	_run.call_deferred()


func _parse_args(args: PackedStringArray) -> void:
	for arg in args:
		if arg.begins_with("--scene="):
			_scene_path = arg.trim_prefix("--scene=")
		elif arg.begins_with("--frames="):
			_frames.clear()
			for f in arg.trim_prefix("--frames=").split(",", false):
				_frames.append(int(f))
			_frames.sort()
		elif arg.begins_with("--start-x="):
			_start_x = float(arg.get_slice("=", 1))
		elif arg.begins_with("--start-y="):
			_start_y = float(arg.get_slice("=", 1))
		elif arg == "--right":
			_hold_right = true
		elif arg == "--jump":
			_jump = true
		elif arg == "--no-watercolor":
			_watercolor = false
		elif arg == "--jpg":
			_jpg = true
		elif arg.begins_with("--width="):
			_width = int(arg.get_slice("=", 1))
		elif arg.begins_with("--name="):
			_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--shot="):
			var parts := arg.trim_prefix("--shot=").split("|", false)
			if parts.size() < 3:
				push_warning("screenshot.gd: bad --shot %s" % arg)
				continue
			_shots.append({
				"name": parts[0], "scene": parts[1], "frame": int(parts[2]),
				"right": parts.has("right"), "jump": parts.has("jump"),
			})
			for part in parts:
				if part.begins_with("at="):
					var at := part.trim_prefix("at=").split(",")
					_shots.back()["at"] = Vector2(float(at[0]), float(at[1]))
		elif arg.begins_with("--prefix="):
			_prefix = arg.trim_prefix("--prefix=")
		else:
			push_warning("screenshot.gd: unknown argument %s" % arg)
	if _prefix.is_empty():
		_prefix = _scene_path.get_file().get_basename()


func _run() -> void:
	# Autoloads are not guaranteed to run with -s: register input actions here.
	Actions.register_actions()
	_setup_watercolor()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	if _shots.is_empty():
		_shots.append({
			"name": _name, "scene": _scene_path, "frames": _frames,
			"right": _hold_right, "jump": _jump,
		})
	var ok := true
	for shot in _shots:
		var frames: Array[int] = []
		if shot.has("frames"):
			frames = shot["frames"]
		else:
			frames = [int(shot["frame"])]
		_hold_right = shot["right"]
		_jump = shot["jump"]
		_name = shot["name"]
		var at: Vector2 = shot.get("at", Vector2(_start_x, _start_y))
		_start_x = at.x
		_start_y = at.y
		if not await _take(shot["scene"], frames):
			ok = false
	quit(0 if ok else 1)


## Loads one scene, plays it for the given frames and saves them. Returns true if all were saved.
func _take(scene_path: String, frames: Array[int]) -> bool:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		printerr("screenshot.gd: cannot load scene %s" % scene_path)
		return false
	var level := packed.instantiate()
	root.add_child(level)
	if _start_x > 0.0:
		await process_frame
		var hero: Variant = level.get(&"player")
		if hero is Node2D:
			(hero as Node2D).global_position.x = _start_x
			if _start_y != 0.0:
				(hero as Node2D).global_position.y = _start_y

	var last: int = frames.back() if not frames.is_empty() else 0
	var saved := 0
	for frame in range(1, last + 1):
		_drive_input(frame)
		await process_frame
		if frame in frames:
			await RenderingServer.frame_post_draw
			if _save(frame):
				saved += 1
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.JUMP)
	# Free the scene before the next shot (also any scene it changed to).
	level.queue_free()
	if current_scene != null and current_scene != level:
		current_scene.queue_free()
	await process_frame
	await process_frame
	return saved == frames.size()


func _setup_watercolor() -> void:
	# Like other autoloads, "Watercolor" may be missing with -s: add it so shots match the game.
	var filter := root.get_node_or_null("Watercolor") as CanvasLayer
	if filter == null and _watercolor:
		filter = WatercolorScript.new()
		filter.name = "Watercolor"
		root.add_child(filter)
	if filter != null:
		filter.visible = _watercolor


func _drive_input(frame: int) -> void:
	if _hold_right:
		Input.action_press(Actions.MOVE_RIGHT)
	if _jump:
		var phase := frame % JUMP_EVERY
		if phase == 1:
			Input.action_press(Actions.JUMP)
		elif phase == 1 + JUMP_HOLD:
			Input.action_release(Actions.JUMP)


func _save(frame: int) -> bool:
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("screenshot.gd: empty image at frame %d (running --headless?)" % frame)
		return false
	if _width > 0 and image.get_width() > _width:
		var h := roundi(float(image.get_height()) * _width / image.get_width())
		image.resize(_width, h, Image.INTERPOLATE_LANCZOS)
	var base := _name if not _name.is_empty() else "%s_%04d" % [_prefix, frame]
	var path := "%s/%s.%s" % [OUT_DIR, base, "jpg" if _jpg else "png"]
	var abs_path := ProjectSettings.globalize_path(path)
	var err := image.save_jpg(abs_path, 0.85) if _jpg else image.save_png(abs_path)
	if err != OK:
		printerr("screenshot.gd: failed to save %s (%s)" % [path, error_string(err)])
		return false
	print("saved %s" % ProjectSettings.globalize_path(path))
	return true
