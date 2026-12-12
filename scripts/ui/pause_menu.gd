extends CanvasLayer
## Pause menu, opened with PAUSE (Start / Esc / P) during a level.
## Big buttons with icons: Reprendre, Recommencer, Menu. D-pad or stick moves
## the focus, A validates, B or Start resumes. Works while the tree is paused
## (process_mode ALWAYS). The level reacts to `restart_requested` and
## `menu_requested`; resuming is handled here.

signal opened
signal resumed
signal restart_requested
signal menu_requested

const Actions := preload("res://scripts/autoload/input_setup.gd")

## Music volume change while paused (dB): the music keeps playing, quietly.
const MUSIC_DUCK_DB := -12.0
const MUSIC_BUS := &"Music"
const OUTLINE := Color("#2b1a4a")
const BUTTON_COLOR := Color("#fff4d6")
const FOCUS_COLOR := Color("#ffd93b")

var is_open := false

var _music_db_before := 0.0
## Current stick direction (-1 up, 0 centred, 1 down): one focus step per push.
var _stick_dir := 0
var _pulse: Tween

@onready var _dim: ColorRect = $Dim
@onready var _panel: Control = $Center/Panel
@onready var _resume: Button = $Center/Panel/Rows/Resume
@onready var _restart: Button = $Center/Panel/Rows/Restart
@onready var _menu: Button = $Center/Panel/Rows/Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_panel.add_theme_stylebox_override(&"panel", _box(Color("#7b3fe4"), OUTLINE, 14, 48))
	for button in buttons():
		_style_button(button)
		button.focus_entered.connect(_on_focus_entered.bind(button))
		button.focus_exited.connect(_on_focus_exited.bind(button))
	_resume.pressed.connect(resume)
	_restart.pressed.connect(_on_restart_pressed)
	_menu.pressed.connect(_on_menu_pressed)
	# Wrap around: down on the last button goes back to the first one.
	var list := buttons()
	for i in list.size():
		var prev := list[wrapi(i - 1, 0, list.size())]
		var next := list[wrapi(i + 1, 0, list.size())]
		list[i].focus_neighbor_top = list[i].get_path_to(prev)
		list[i].focus_neighbor_bottom = list[i].get_path_to(next)
		list[i].focus_previous = list[i].focus_neighbor_top
		list[i].focus_next = list[i].focus_neighbor_bottom


func buttons() -> Array[Button]:
	return [_resume, _restart, _menu]


## The GUI moves the focus with the d-pad by itself, but not with the stick:
## one step each time the stick is pushed past the dead zone.
func _input(event: InputEvent) -> void:
	if not is_open or not event is InputEventJoypadMotion:
		return
	var motion := event as InputEventJoypadMotion
	if motion.axis != JOY_AXIS_LEFT_Y:
		return
	var dir := stick_direction(motion.axis_value, Actions.DEADZONE * 2.0)
	var previous := _stick_dir
	_stick_dir = dir
	if dir == 0 or dir == previous:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null:
		_resume.grab_focus()
	else:
		var path := focused.focus_neighbor_bottom if dir > 0 else focused.focus_neighbor_top
		var target := focused.get_node_or_null(path) as Control
		if target != null:
			target.grab_focus()
	get_viewport().set_input_as_handled()


## Pure: stick direction for an axis value: -1 (up), 0 (centred) or 1 (down).
static func stick_direction(axis_value: float, threshold: float) -> int:
	if axis_value >= threshold:
		return 1
	if axis_value <= -threshold:
		return -1
	return 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	var action := menu_action_for(is_open, event.is_action_pressed(Actions.PAUSE),
			event.is_action_pressed(Actions.UI_CANCEL))
	if action == &"open":
		open()
		get_viewport().set_input_as_handled()
	elif action == &"resume":
		resume()
		get_viewport().set_input_as_handled()


## Pure: what a PAUSE / cancel (B) press does. Closed: PAUSE opens. Open:
## PAUSE or B resumes. Returns &"open", &"resume" or &"" (nothing).
static func menu_action_for(open_now: bool, pause_pressed: bool, cancel_pressed: bool) -> StringName:
	if not open_now:
		return &"open" if pause_pressed else &""
	return &"resume" if pause_pressed or cancel_pressed else &""


## Pure: the music bus volume while paused.
static func ducked_volume_db(volume_db: float) -> float:
	return volume_db + MUSIC_DUCK_DB


func open() -> void:
	if is_open or not is_inside_tree():
		return
	is_open = true
	visible = true
	get_tree().paused = true
	_duck_music(true)
	_play_sound("checkpoint")
	_resume.grab_focus()
	# Pop in.
	_dim.modulate.a = 0.0
	_panel.pivot_offset = _panel.size / 2
	_panel.scale = Vector2(0.6, 0.6)
	var tween := create_tween().set_parallel()
	tween.tween_property(_dim, "modulate:a", 1.0, 0.15)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	opened.emit()


## Closes the menu and unpauses the game.
func resume() -> void:
	if not _close():
		return
	resumed.emit()


func _close() -> bool:
	if not is_open:
		return false
	is_open = false
	visible = false
	if _pulse != null:
		_pulse.kill()
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null:
		focused.release_focus()
	if is_inside_tree():
		get_tree().paused = false
	_duck_music(false)
	return true


func _on_restart_pressed() -> void:
	if _close():
		restart_requested.emit()


func _on_menu_pressed() -> void:
	if _close():
		menu_requested.emit()


func _exit_tree() -> void:
	# Never leave the game frozen or the music quiet behind us.
	if is_open:
		is_open = false
		get_tree().paused = false
		_duck_music(false)


func _duck_music(on: bool) -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus < 0:
		return
	if on:
		_music_db_before = AudioServer.get_bus_volume_db(bus)
		AudioServer.set_bus_volume_db(bus, ducked_volume_db(_music_db_before))
	else:
		AudioServer.set_bus_volume_db(bus, _music_db_before)


func _play_sound(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)


func _on_focus_entered(button: Button) -> void:
	if not is_open:
		return
	_play_sound("land")
	button.pivot_offset = button.size / 2
	if _pulse != null:
		_pulse.kill()
	button.scale = Vector2(1.15, 1.15)
	_pulse = create_tween()
	_pulse.tween_property(button, "scale", Vector2(1.06, 1.06), 0.15) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse.tween_callback(_start_wobble.bind(button))
	var icon := button.get_node_or_null(^"Row/Icon") as Control
	if icon != null:
		icon.rotation = 0.0
		var wiggle := create_tween()
		wiggle.tween_property(icon, "rotation", 0.25, 0.08)
		wiggle.tween_property(icon, "rotation", -0.2, 0.1)
		wiggle.tween_property(icon, "rotation", 0.0, 0.08)


func _start_wobble(button: Button) -> void:
	_pulse = create_tween().set_loops()
	_pulse.tween_property(button, "scale", Vector2(1.1, 1.1), 0.45).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(button, "scale", Vector2(1.04, 1.04), 0.45).set_trans(Tween.TRANS_SINE)


func _on_focus_exited(button: Button) -> void:
	button.scale = Vector2.ONE


func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override(&"normal", _box(BUTTON_COLOR, OUTLINE, 8, 32))
	button.add_theme_stylebox_override(&"hover", _box(BUTTON_COLOR, OUTLINE, 8, 32))
	button.add_theme_stylebox_override(&"pressed", _box(FOCUS_COLOR.darkened(0.15), OUTLINE, 12, 32))
	button.add_theme_stylebox_override(&"focus", _box(Color(0, 0, 0, 0), Color.WHITE, 12, 38, true))
	var label := button.get_node_or_null(^"Row/Label") as Label
	if label != null:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 64)
		label.add_theme_color_override(&"font_color", OUTLINE)
	button.focus_entered.connect(func() -> void:
		button.add_theme_stylebox_override(&"normal", _box(FOCUS_COLOR, OUTLINE, 10, 32)))
	button.focus_exited.connect(func() -> void:
		button.add_theme_stylebox_override(&"normal", _box(BUTTON_COLOR, OUTLINE, 8, 32)))


static func _box(bg: Color, border: Color, border_width: int, radius: int,
		draw_center_off := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.draw_center = not draw_center_off
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(24)
	if draw_center_off:
		box.set_expand_margin_all(6)
	else:
		box.shadow_color = Color(0, 0, 0, 0.3)
		box.shadow_size = 6
		box.shadow_offset = Vector2(0, 8)
	return box
