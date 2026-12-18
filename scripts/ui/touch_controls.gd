extends Control
## On-screen buttons for tablets and phones (no text: arrows, icons, colours).
## Hidden until the first finger touch; hidden again as soon as a key or a pad is used.
## Multi-touch: every finger drives the button under it, and can slide from one to another.
## Layout and hit-testing are pure static functions so they can be tested.

const MARGIN := 70.0
const BIG := 100.0
const MEDIUM := 78.0
const SMALL := 54.0

## True while the on-screen buttons are showing (prompts then draw touch buttons, not key caps).
static var active := false

## What each button presses. In a level: the gameplay actions. In a menu (title, map, pause):
## the menu ones only (sending both would step twice on the map). Nothing is sent that the
## screen does not need: up/down only exist in menus, rage only when the gauge is full, rewind
## only in the Clock world.
const LEVEL_ACTIONS := {
	&"left": [&"move_left"], &"right": [&"move_right"], &"jump": [&"jump"], &"power": [&"power"],
	&"rage": [&"rage"], &"rewind": [&"rewind"], &"pause": [&"pause"],
}
const MENU_ACTIONS := {
	&"left": [&"ui_left"], &"right": [&"ui_right"], &"up": [&"ui_up"], &"down": [&"ui_down"],
	&"jump": [&"ui_accept"], &"pause": [&"pause"],
}
const ALL_BUTTONS: Array = [&"left", &"right", &"up", &"down", &"jump", &"power", &"rage", &"rewind", &"pause"]
var _fingers := {} # finger index -> button id
var _down := {} # button id -> number of fingers on it
var _sent := {} # button id -> actions really pressed
var _shown: Array = [] # button ids on screen now


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	get_viewport().size_changed.connect(queue_redraw)


## Pure: the buttons worth showing. `menu` = title / map / pause, `clock` = the Clock world,
## `rage_ready` = the fury gauge is full (or the super fury is running).
static func buttons_for(menu: bool, clock: bool, rage_ready: bool) -> Array:
	if menu:
		return [&"left", &"right", &"up", &"down", &"jump", &"pause"]
	var out: Array = [&"left", &"right", &"jump", &"power", &"pause"]
	if rage_ready:
		out.append(&"rage")
	if clock:
		out.append(&"rewind")
	return out


## Pure: centre and radius of every button for a screen of `size`.
static func layout(size: Vector2) -> Dictionary:
	var base := Vector2(MARGIN + BIG * 1.9, size.y - MARGIN - BIG * 2.4)
	var d := BIG * 1.35
	var jump := Vector2(size.x - MARGIN - BIG, size.y - MARGIN - BIG)
	return {
		&"left": [base + Vector2(-d, 0), BIG],
		&"right": [base + Vector2(d, 0), BIG],
		&"up": [base + Vector2(0, -d * 1.1), MEDIUM],
		&"down": [base + Vector2(0, d * 1.1), MEDIUM],
		&"jump": [jump, BIG],
		&"power": [jump + Vector2(-BIG * 2.1, BIG * 0.3), MEDIUM],
		&"rage": [jump + Vector2(-BIG * 0.5, -BIG * 1.9), MEDIUM],
		&"rewind": [jump + Vector2(-BIG * 2.4, -BIG * 1.1), SMALL],
		&"pause": [Vector2(size.x - MARGIN - SMALL, MARGIN + SMALL), SMALL],
	}


## Pure: what a finger at pos presses. Up, down and the right-hand buttons are circles; left and
## right are two big zones over the whole d-pad (any height), split at its centre, so a thumb that
## drifts up or down still walks.
static func hit(size: Vector2, pos: Vector2, ids: Array = ALL_BUTTONS) -> StringName:
	var all := layout(size)
	var buttons := {}
	for k in ids:
		buttons[k] = all[k]
	var id := button_at(buttons, pos)
	if id != &"" and id != &"left" and id != &"right":
		return id
	if not buttons.has(&"left"):
		return &""
	var centre_x: float = ((all[&"left"][0] as Vector2).x + (all[&"right"][0] as Vector2).x) / 2.0
	var reach: float = (all[&"right"][0] as Vector2).x - centre_x + float(all[&"right"][1]) * 1.6
	var top: float = (all[&"left"][0] as Vector2).y - float(all[&"left"][1]) * 1.6
	if absf(pos.x - centre_x) <= reach and pos.y >= top:
		return &"left" if pos.x < centre_x else &"right"
	return &""


## Pure: the button under `pos` (a little forgiving), or &"" for none.
static func button_at(buttons: Dictionary, pos: Vector2) -> StringName:
	var best := &""
	var best_gap := INF
	for id in buttons:
		var c: Vector2 = buttons[id][0]
		var gap := pos.distance_to(c) - float(buttons[id][1]) * 1.2
		if gap <= 0.0 and gap < best_gap:
			best = id
			best_gap = gap
	return best


func _notification(what: int) -> void:
	# Focus lost, app switched, browser tab hidden: no touch-up will ever arrive, so let go of everything.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT, NOTIFICATION_EXIT_TREE]:
		_release_all()


func _input(event: InputEvent) -> void:
	# A pad stick drifting or a phone's virtual joypad must not hide the buttons mid-touch.
	if (event is InputEventKey or _is_pad(event)) and (visible and _fingers.is_empty() or event is InputEventKey):
		if visible:
			_release_all()
			_show(false)
		return
	if event is InputEventScreenTouch:
		# A cancelled touch (long press, system gesture) counts as a lift.
		if event.canceled:
			_set_finger(event.index, &"")
			return
		if not visible:
			_show(true)
		if event.pressed:
			_request_fullscreen()
		_set_finger(event.index, _id_at(event.position) if event.pressed else &"")
	elif event is InputEventScreenDrag and visible:
		_set_finger(event.index, _id_at(event.position))


func _show(on: bool) -> void:
	visible = on
	active = on
	_shown = buttons_for(_menu_context(), _clock_level(), _rage_ready()) if on else []
	queue_redraw()
	# Prompts (jump, power...) redraw as touch buttons, or as key caps / pad buttons again.
	var setup := get_node_or_null(^"/root/InputSetup")
	if setup != null:
		setup.emit_signal(&"device_changed")


func _process(_delta: float) -> void:
	if not visible:
		return
	var ids := buttons_for(_menu_context(), _clock_level(), _rage_ready())
	if ids != _shown:
		_shown = ids
		for finger in _fingers.keys():
			if not ids.has(_fingers[finger]):
				_set_finger(finger, &"")
		queue_redraw()


func _clock_level() -> bool:
	var scene := get_tree().current_scene if is_inside_tree() else null
	return scene != null and scene.scene_file_path.contains("horloge")


func _rage_ready() -> bool:
	if not is_inside_tree():
		return false
	var player := get_tree().get_first_node_in_group(&"player")
	var fury = player.get(&"fury") if player != null else null
	return fury != null and (fury.is_full() or fury.is_super())


## Fullscreen in landscape on the first touches (browsers need a user gesture; the PC build ignores it).
func _request_fullscreen() -> void:
	if not OS.has_feature("web"):
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	JavaScriptBridge.eval("try{screen.orientation.lock('landscape').catch(function(){})}catch(e){}", true)


static func _is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.is_pressed()


static func _send(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _id_at(screen_pos: Vector2) -> StringName:
	# Touch positions are already in viewport coordinates, which is where this CanvasLayer draws:
	# the camera (canvas transform of the world) must NOT be applied, or the buttons would drift
	# away from the finger whenever the level scrolls.
	return hit(get_viewport_rect().size, screen_pos, _shown)


func _set_finger(finger: int, id: StringName) -> void:
	var old: StringName = _fingers.get(finger, &"")
	if old == id:
		return
	if old != &"":
		_change(old, -1)
	if id == &"":
		_fingers.erase(finger)
	else:
		_fingers[finger] = id
		_change(id, 1)
	queue_redraw()


func _change(id: StringName, delta: int) -> void:
	var before: int = _down.get(id, 0)
	var after := maxi(before + delta, 0)
	_down[id] = after
	if (before == 0) != (after == 0):
		_apply(id, after > 0)


## Presses or releases the actions of a button (menu ones in menus, gameplay ones in levels).
func _apply(id: StringName, on: bool) -> void:
	if on:
		var table := MENU_ACTIONS if _menu_context() else LEVEL_ACTIONS
		var actions: Array = table.get(id, [])
		_sent[id] = actions
		for action in actions:
			_send(action, true)
	else:
		for action in _sent.get(id, []):
			_send(action, false)
		_sent.erase(id)

func _menu_context() -> bool:
	if not is_inside_tree():
		return true
	var tree := get_tree()
	if tree.paused:
		return true
	var scene := tree.current_scene
	return scene == null or not scene.scene_file_path.contains("/levels/")


func _release_all() -> void:
	for finger in _fingers.keys():
		_set_finger(finger, &"")


func _draw() -> void:
	var buttons := layout(get_viewport_rect().size)
	for id in _shown:
		var c: Vector2 = buttons[id][0]
		var r: float = buttons[id][1]
		var on: bool = _down.get(id, 0) > 0
		draw_circle(c, r, Color(1, 1, 1, 0.34 if on else 0.16))
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.55 if on else 0.32), 4.0, true)
		draw_icon(self, id, c, r * 0.5, Color(1, 1, 1, 0.9 if on else 0.6))


## Pad-button name used by the prompts (A, X, B, LB, down) -> touch button id.
static func id_for_prompt(button: String) -> StringName:
	match button:
		"A":
			return &"jump"
		"X":
			return &"power"
		"B":
			return &"rage"
		"LB":
			return &"rewind"
		"down":
			return &"down"
	return &""


## A button prompt as a round touch button (same icons as the real buttons). False if there is none.
static func draw_prompt(ci: CanvasItem, button: String, c: Vector2, r: float, fill: Color, alpha := 1.0) -> bool:
	var id := id_for_prompt(button)
	if id == &"":
		return false
	ci.draw_circle(c, r * 1.15, Color(0.17, 0.1, 0.29, 0.85 * alpha))
	ci.draw_circle(c, r, Color(fill, alpha))
	ci.draw_arc(c, r, 0.0, TAU, 32, Color(1, 1, 1, 0.9 * alpha), maxf(2.0, r * 0.12), true)
	draw_icon(ci, id, c, r * 0.5, Color(1, 1, 1, alpha))
	return true


static func draw_icon(ci: CanvasItem, id: StringName, c: Vector2, s: float, col: Color) -> void:
	match id:
		&"left", &"right", &"up", &"down":
			var dir := {&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"up": Vector2.UP, &"down": Vector2.DOWN}[id] as Vector2
			_triangle(ci, c, dir, s, col)
		&"jump":
			var green := Color(0.55, 1.0, 0.55, col.a + 0.2)
			_triangle(ci, c + Vector2(0, s * 0.35), Vector2.UP, s, green)
			_triangle(ci, c - Vector2(0, s * 0.45), Vector2.UP, s, green)
		&"power":
			var yellow := Color(1.0, 0.9, 0.35, col.a + 0.2)
			ci.draw_circle(c + Vector2(-s * 0.6, 0), s * 0.22, yellow)
			for k in 3:
				ci.draw_arc(c + Vector2(-s * 0.6, 0), s * (0.6 + 0.4 * k), -0.7, 0.7, 12, yellow, 5.0, true)
		&"rage":
			var red := Color(1.0, 0.45, 0.3, col.a + 0.2)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + k * TAU / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * s * (1.0 if k % 2 == 0 else 0.45))
			ci.draw_colored_polygon(pts, red)
		&"rewind":
			_triangle(ci, c + Vector2(-s * 0.4, 0), Vector2.LEFT, s * 0.8, col)
			_triangle(ci, c + Vector2(s * 0.4, 0), Vector2.LEFT, s * 0.8, col)
		&"pause":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.8), Vector2(s * 0.5, s * 1.6)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.2, -s * 0.8), Vector2(s * 0.5, s * 1.6)), col)


static func _triangle(ci: CanvasItem, c: Vector2, dir: Vector2, s: float, col: Color) -> void:
	var side := dir.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([c + dir * s * 0.8, c - dir * s * 0.5 + side * s * 0.7,
		c - dir * s * 0.5 - side * s * 0.7]), col)