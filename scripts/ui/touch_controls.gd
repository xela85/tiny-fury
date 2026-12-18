extends Control
## On-screen buttons for tablets and phones (no text: arrows, icons, colours).
## Hidden until the first finger touch; hidden again as soon as a key or a pad is used.
## Multi-touch: every finger drives the button under it, and can slide from one to another.
## Layout and hit-testing are pure static functions so they can be tested.

const MARGIN := 70.0
const BIG := 100.0
const MEDIUM := 78.0
const SMALL := 54.0

## Button ids, in drawing order. Each one presses its actions together.
const ACTIONS := {
	&"left": [&"move_left", &"ui_left"],
	&"right": [&"move_right", &"ui_right"],
	&"up": [&"move_up", &"ui_up"],
	&"down": [&"move_down", &"ui_down"],
	&"jump": [&"jump", &"ui_accept"],
	&"power": [&"power"],
	&"rage": [&"rage"],
	&"rewind": [&"rewind"],
	&"pause": [&"pause"],
}

var _fingers := {} # finger index -> button id
var _down := {} # button id -> number of fingers on it
## Web: fingers are read from the browser's own list of touches every frame (vent.touches),
## not followed one by one. Firefox multitouch can lose a touch-end; a full list heals itself.
var _js := false
## Add ?touchdebug=1 to the page address: a dot is drawn where each finger is read (no text).
var _debug := false
var _points := PackedVector2Array()
var _ms := 16.7 # smoothed frame time, drawn as a bar in debug mode

const JS_INSTALL := """
(function(){
if(window.__tf_on){return 1;}
window.__tf_on=true;window.__tf=[];
function upd(e){var c=document.querySelector('canvas');if(!c){return;}
var r=c.getBoundingClientRect();var a=[];
for(var i=0;i<e.touches.length;i++){var t=e.touches[i];a.push([(t.clientX-r.left)/r.width,(t.clientY-r.top)/r.height]);}
window.__tf=a;}
['touchstart','touchmove','touchend','touchcancel'].forEach(function(n){window.addEventListener(n,upd,{capture:true,passive:true});});
function clr(){window.__tf=[];}
window.addEventListener('blur',clr);document.addEventListener('visibilitychange',clr);
return 1;})()
"""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	get_viewport().size_changed.connect(queue_redraw)
	if OS.has_feature("web"):
		_js = JavaScriptBridge.eval(JS_INSTALL, true) != null
		_debug = JavaScriptBridge.eval("location.search.indexOf('touchdebug')>=0", true) == true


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
static func hit(size: Vector2, pos: Vector2) -> StringName:
	var buttons := layout(size)
	var id := button_at(buttons, pos)
	if id != &"" and id != &"left" and id != &"right":
		return id
	var centre_x: float = ((buttons[&"left"][0] as Vector2).x + (buttons[&"right"][0] as Vector2).x) / 2.0
	var reach: float = (buttons[&"right"][0] as Vector2).x - centre_x + float(buttons[&"right"][1]) * 1.6
	var top: float = (buttons[&"left"][0] as Vector2).y - float(buttons[&"left"][1]) * 1.6
	if absf(pos.x - centre_x) <= reach and pos.y >= top:
		return &"left" if pos.x < centre_x else &"right"
	return &""


## Pure: the set of buttons (id -> true) touched by points (screen positions).
static func pressed_set(size: Vector2, points: PackedVector2Array) -> Dictionary:
	var out := {}
	for p in points:
		var id := hit(size, p)
		if id != &"":
			out[id] = true
	return out


## Presses exactly the buttons under points and releases all the others.
func sync_points(points: PackedVector2Array, size := Vector2.ZERO) -> void:
	var screen := size
	if screen == Vector2.ZERO:
		screen = get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080)
	var want := pressed_set(screen, points)
	for id in ACTIONS:
		var on: bool = want.has(id)
		if (_down.get(id, 0) > 0) != on:
			_down[id] = 1 if on else 0
			_apply(id, on)
			queue_redraw()


func _process(delta: float) -> void:
	_ms = lerpf(_ms, delta * 1000.0, 0.1)
	if not (_js and visible):
		return
	var raw = JavaScriptBridge.eval("JSON.stringify(window.__tf||[])", true)
	var points := PackedVector2Array()
	if raw is String:
		var size := get_viewport_rect().size
		for p in JSON.parse_string(raw):
			points.append(Vector2(float(p[0]) * size.x, float(p[1]) * size.y))
	_points = points
	sync_points(points)
	if _debug:
		queue_redraw()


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
			visible = false
			_set_mobile_mode(false)
		return
	if event is InputEventScreenTouch:
		# A cancelled touch (long press, system gesture) counts as a lift.
		if event.canceled:
			if not _js:
				_set_finger(event.index, &"")
			return
		if not visible:
			visible = true
			queue_redraw()
			_set_mobile_mode(true)
		elif event.pressed:
			_request_fullscreen()
		if not _js:
			_set_finger(event.index, _id_at(event.position) if event.pressed else &"")
	elif event is InputEventScreenDrag and visible and not _js:
		_set_finger(event.index, _id_at(event.position))


## Phones and tablets only (web build on Android / iOS): the heavy full-screen watercolor
## filter is switched off (it halves the frame rate on a phone GPU), and the page is
## asked to go fullscreen in landscape. PC rendering is never touched.
func _set_mobile_mode(on: bool) -> void:
	if not (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		return
	var filter := get_node_or_null(^"/root/Watercolor")
	if filter != null and filter.has_method(&"set_enabled"):
		filter.call(&"set_enabled", not on)
	if on:
		_request_fullscreen()


## Must run inside a touch event (browsers refuse fullscreen without a user gesture).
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
	# Touch positions are in window pixels; buttons live in canvas (viewport) space.
	var pos := get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	return hit(get_viewport_rect().size, pos)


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


## Presses or releases the actions of a button. The ui_* ones (menu focus and validation) are
## only sent in menus: in a level they would move the focus onto HUD controls and make the
## next jump or direction press a button by accident.
var _sent := {} # button id -> actions really pressed

func _apply(id: StringName, on: bool) -> void:
	if on:
		var actions: Array = []
		for action in ACTIONS[id]:
			if _is_menu_action(action) and not _menu_context():
				continue
			actions.append(action)
		_sent[id] = actions
		for action in actions:
			_send(action, true)
	else:
		for action in _sent.get(id, ACTIONS[id]):
			_send(action, false)
		_sent.erase(id)


static func _is_menu_action(action: StringName) -> bool:
	return String(action).begins_with("ui_")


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
	sync_points(PackedVector2Array())


func _draw() -> void:
	if _debug:
		# Frame-time bar: 10 px per ms, green under 20 ms, red above (lag = long red bar).
		draw_rect(Rect2(20, 20, _ms * 10.0, 16), Color(0.2, 0.9, 0.3) if _ms < 20.0 else Color(1, 0.2, 0.2))
		for p in _points:
			draw_circle(p, 26.0, Color(1, 0.1, 0.1, 0.8))
			draw_arc(p, 40.0, 0.0, TAU, 24, Color(1, 1, 1, 0.9), 4.0)
	var buttons := layout(get_viewport_rect().size)
	for id in buttons:
		var c: Vector2 = buttons[id][0]
		var r: float = buttons[id][1]
		var on: bool = _down.get(id, 0) > 0
		draw_circle(c, r, Color(1, 1, 1, 0.34 if on else 0.16))
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.55 if on else 0.32), 4.0, true)
		_icon(id, c, r * 0.5, Color(1, 1, 1, 0.9 if on else 0.6))


func _icon(id: StringName, c: Vector2, s: float, col: Color) -> void:
	match id:
		&"left", &"right", &"up", &"down":
			var dir := {&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"up": Vector2.UP, &"down": Vector2.DOWN}[id] as Vector2
			_triangle(c, dir, s, col)
		&"jump":
			var green := Color(0.55, 1.0, 0.55, col.a + 0.2)
			_triangle(c + Vector2(0, s * 0.35), Vector2.UP, s, green)
			_triangle(c - Vector2(0, s * 0.45), Vector2.UP, s, green)
		&"power":
			var yellow := Color(1.0, 0.9, 0.35, col.a + 0.2)
			draw_circle(c + Vector2(-s * 0.6, 0), s * 0.22, yellow)
			for k in 3:
				draw_arc(c + Vector2(-s * 0.6, 0), s * (0.6 + 0.4 * k), -0.7, 0.7, 12, yellow, 5.0, true)
		&"rage":
			var red := Color(1.0, 0.45, 0.3, col.a + 0.2)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + k * TAU / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * s * (1.0 if k % 2 == 0 else 0.45))
			draw_colored_polygon(pts, red)
		&"rewind":
			_triangle(c + Vector2(-s * 0.4, 0), Vector2.LEFT, s * 0.8, col)
			_triangle(c + Vector2(s * 0.4, 0), Vector2.LEFT, s * 0.8, col)
		&"pause":
			draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.8), Vector2(s * 0.5, s * 1.6)), col)
			draw_rect(Rect2(c + Vector2(s * 0.2, -s * 0.8), Vector2(s * 0.5, s * 1.6)), col)


func _triangle(c: Vector2, dir: Vector2, s: float, col: Color) -> void:
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + dir * s * 0.8, c - dir * s * 0.5 + side * s * 0.7,
		c - dir * s * 0.5 - side * s * 0.7]), col)
