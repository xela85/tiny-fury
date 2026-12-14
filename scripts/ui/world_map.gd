extends Control
## World map: the 5 levels as bubbles along a winding path. Left/right moves
## the heroine to a level, A plays it, B goes back to the title. Every level
## shows the stars collected there; the total and the next reward are shown
## on top and at the bottom. Nothing is ever locked as a punishment: a level
## opens when the previous one was finished, and finished ones can be replayed
## to find the missing stars. Everything is drawn in code.

signal level_chosen(index: int)
signal back_requested

const Actions := preload("res://scripts/autoload/input_setup.gd")
const HEROINE_FRAMES := preload("res://assets/sprites/heroine/heroine_frames.tres")
const SKY := preload("res://assets/sprites/tiles/jungle/painted/bg_1_sky.png")
const HILLS := preload("res://assets/sprites/tiles/jungle/painted/bg_2_hills.png")

const TITLE_SCENE := "res://scenes/ui/title.tscn"
const MUSIC := "jungle_loop"
const OUTLINE := Color("#2b1a4a")
const GOLD := Color("#ffd93b")
const NODE_RADIUS := 78.0
const INPUT_GRACE := 0.3
const GO_DELAY := 0.8

var selected := 0
var is_leaving := false
var input_grace := INPUT_GRACE
var _age := 0.0
var _done := {}
var _total := 0
var _heroine: AnimatedSprite2D
var _move_tween: Tween
var _trail := ""


func _ready() -> void:
	_done = GameProgress.done_map()
	_total = GameProgress.total_stars()
	_trail = GameProgress.chosen_trail()
	selected = GameProgress.current_index(_done)
	if GameProgress.just_finished >= 0:
		selected = mini(GameProgress.just_finished + 1, GameProgress.LEVELS.size() - 1)
		if not GameProgress.is_unlocked(selected, _done):
			selected = GameProgress.just_finished
	_heroine = AnimatedSprite2D.new()
	_heroine.sprite_frames = HEROINE_FRAMES
	_heroine.scale = Vector2(1.3, 1.3)
	_heroine.position = hero_position(selected)
	add_child(_heroine)
	_heroine.play(&"idle")
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play_music"):
		sfx.call(&"play_music", MUSIC)
	if GameProgress.just_finished >= 0:
		_celebrate.call_deferred()
		GameProgress.just_finished = -1


func _celebrate() -> void:
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"confetti"):
		fx.call(&"confetti", node_position(selected, get_viewport_rect().size), 90)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


## A little preview burst of the chosen trail on the heroine.
func _trail_fx() -> void:
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"sparkle"):
		fx.call(&"sparkle", _heroine.global_position)


# --- Pure helpers ------------------------------------------------------------

## Pure: centre of level bubble `index` on a map of `view` pixels (a lazy wave).
static func node_position(index: int, view: Vector2) -> Vector2:
	var count := GameProgress.LEVELS.size()
	var t := (index + 0.5) / float(count)
	var y := view.y * (0.5 + (0.12 if index % 2 == 0 else -0.1))
	return Vector2(view.x * (0.04 + 0.92 * t), y)


## Pure: the selection after pressing left (-1) / right (+1): the neighbour
## level if it is open, else it stays.
static func move_selection(current: int, direction: int, done: Dictionary) -> int:
	var target := clampi(current + direction, 0, GameProgress.LEVELS.size() - 1)
	return target if GameProgress.is_unlocked(target, done) else current


## Pure: "12 / 30" counter text of a level.
static func stars_text(id: String, best: int) -> String:
	var index := GameProgress.level_index(id)
	var max_stars := int(GameProgress.LEVELS[index]["stars"]) if index >= 0 else 0
	return "%d / %d" % [mini(best, max_stars) if max_stars > 0 else best, max_stars]


## Pure: is `event` a press that plays the selected level?
static func is_accept_event(event: InputEvent) -> bool:
	if event == null or event.is_echo():
		return false
	for action in [Actions.JUMP, Actions.UI_ACCEPT]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	return false


## Pure: is `event` one step in a direction? Raw stick motion never counts
## (it fires on every tiny move and bounces): the stick arrives as clean ui_*
## steps from InputSetup's StickNav.
static func is_step_event(event: InputEvent, ui_action: StringName, move_action: StringName) -> bool:
	if event == null or event.is_echo() or event is InputEventJoypadMotion:
		return false
	return event.is_action_pressed(ui_action) or event.is_action_pressed(move_action)


func hero_position(index: int) -> Vector2:
	return node_position(index, get_viewport_rect().size) + Vector2(0, -NODE_RADIUS - 30)


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _age < input_grace or is_leaving:
		return
	if is_step_event(event, Actions.UI_LEFT, Actions.MOVE_LEFT):
		select(move_selection(selected, -1, _done))
	elif is_step_event(event, Actions.UI_RIGHT, Actions.MOVE_RIGHT):
		select(move_selection(selected, 1, _done))
	elif is_step_event(event, Actions.UI_UP, Actions.UI_UP) \
			or is_step_event(event, Actions.UI_DOWN, Actions.UI_DOWN):
		var step := 1 if event.is_action_pressed(Actions.UI_DOWN) else -1
		_trail = GameProgress.cycle_trail(_trail, _total, step)
		GameProgress.set_chosen_trail(_trail)
		_trail_fx()
	elif is_accept_event(event):
		get_viewport().set_input_as_handled()
		play_selected()
	elif event.is_action_pressed(Actions.UI_CANCEL) or event.is_action_pressed(Actions.PAUSE):
		get_viewport().set_input_as_handled()
		leave()


## Moves the heroine to level `index` with a little hop.
func select(index: int) -> void:
	if index == selected:
		return
	var direction := signf(float(index - selected))
	selected = index
	_heroine.flip_h = direction < 0
	if _move_tween != null:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(_heroine, "position", hero_position(index), 0.35) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "jump", 0.0)


## Starts the selected level (after a short party).
func play_selected() -> void:
	if is_leaving or not GameProgress.is_unlocked(selected, _done):
		return
	is_leaving = true
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"confetti"):
		fx.call(&"confetti", _heroine.global_position, 60)
	_heroine.play(&"jump")
	level_chosen.emit(selected)
	if get_tree().current_scene == self:
		var go := create_tween()
		go.tween_interval(GO_DELAY)
		go.tween_callback(func() -> void:
			get_tree().change_scene_to_file(GameProgress.LEVELS[selected]["scene"]))


func leave() -> void:
	if is_leaving:
		return
	is_leaving = true
	back_requested.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(TITLE_SCENE)


# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	var view := get_viewport_rect().size
	draw_texture_rect(SKY, Rect2(Vector2.ZERO, view), false)
	draw_texture(HILLS, Vector2(0, view.y - HILLS.get_height()))
	var font := ThemeDB.fallback_font
	# The path.
	var path := PackedVector2Array()
	for i in GameProgress.LEVELS.size():
		path.append(node_position(i, view))
	draw_polyline(path, OUTLINE, 38.0, true)
	draw_polyline(path, Color("#f6e3a8"), 26.0, true)
	for i in GameProgress.LEVELS.size():
		_draw_level(i, view, font)
	_draw_total(view, font)
	_draw_trail_choice(view, font)
	_draw_rewards(view, font)


func _draw_level(i: int, view: Vector2, font: Font) -> void:
	var level: Dictionary = GameProgress.LEVELS[i]
	var open := GameProgress.is_unlocked(i, _done)
	var c := node_position(i, view)
	var r := NODE_RADIUS
	if i == selected:
		r += 8.0 + sin(_age * 6.0) * 5.0
		draw_circle(c, r + 18.0, Color(1, 1, 1, 0.5))
	var color: Color = level["color"] if open else Color("#9a93ad")
	draw_circle(c, r + 8.0, OUTLINE)
	draw_circle(c, r, color)
	draw_circle(c - Vector2(r * 0.3, r * 0.35), r * 0.28, Color(1, 1, 1, 0.35))
	var number := str(i + 1) if open else "?"
	_text(font, number, c + Vector2(0, 28), 84, Color.WHITE, 8)
	if open:
		var best := GameProgress.best_stars(level["id"])
		_draw_star(c + Vector2(-70, r + 112), 26.0)
		_text(font, stars_text(level["id"], best), c + Vector2(26, r + 128), 40, GOLD, 8)
	if bool(_done.get(level["id"], false)):
		_draw_star(c + Vector2(r * 0.8, -r * 0.8), 34.0)


func _draw_total(view: Vector2, font: Font) -> void:
	var box := Rect2(view.x / 2 - 190, 28, 380, 100)
	draw_rect(box, Color(0.17, 0.1, 0.29, 0.85))
	draw_rect(box, GOLD, false, 6.0)
	_draw_star(box.position + Vector2(70, 50), 38.0)
	_text(font, str(_total), box.position + Vector2(240, 82), 72, GOLD, 10)


func _draw_trail_choice(view: Vector2, font: Font) -> void:
	if GameProgress.trails_for(_total).is_empty():
		return
	_text(font, "↑↓", Vector2(view.x - 330, 80), 36, Color.WHITE, 8)
	if _trail != "":
		var colors: Array = GameProgress.TRAILS[_trail]
		for i in colors.size():
			draw_circle(Vector2(view.x - 450 + i * 40, 130), 14.0, colors[i])


func _draw_rewards(view: Vector2, font: Font) -> void:
	var count := GameProgress.REWARDS.size()
	var slot := 132.0
	var x0 := view.x / 2 - slot * count / 2.0
	var y := view.y - 92.0
	var panel := Rect2(x0 - 20, y - 74, slot * count + 40, 150)
	draw_rect(panel, Color(0.17, 0.1, 0.29, 0.8))
	draw_rect(panel, GOLD, false, 5.0)
	for i in count:
		var reward: Dictionary = GameProgress.REWARDS[i]
		var won := _total >= int(reward["stars"])
		var c := Vector2(x0 + slot * (i + 0.5), y - 12)
		draw_circle(c, 40.0, Color("#fff3c4") if won else Color(0.35, 0.3, 0.45))
		draw_arc(c, 40.0, 0.0, TAU, 24, OUTLINE, 5.0)
		_draw_reward_icon(String(reward["icon"]), c, won)
		var label := "✓" if won else "%d ★" % int(reward["stars"])
		_text(font, label, c + Vector2(0, 76), 34, GOLD if not won else Color("#7dff9a"), 7)
	var next := GameProgress.next_reward(_total)
	if not next.is_empty():
		var msg := "+%d ★" % GameProgress.stars_to_next(_total)
		_text(font, msg, Vector2(view.x / 2, y - 92), 40, Color.WHITE, 9)


func _draw_reward_icon(icon: String, c: Vector2, won: bool) -> void:
	var tint := Color.WHITE if won else Color(1, 1, 1, 0.35)
	match icon:
		"hat":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 18), c + Vector2(0, -26), c + Vector2(20, 18)]), Color("#ff5fa2") * tint)
		"cape":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -22), c + Vector2(22, -10), c + Vector2(26, 24), c + Vector2(-20, 24), c + Vector2(-14, 0)]), Color("#e8264f") * tint)
		"scream":
			for k in 3:
				draw_arc(c + Vector2(-14, 0), 12.0 + k * 9.0, -0.7, 0.7, 10, Color("#ff6fd8") * tint, 5.0)
		"fury":
			draw_colored_polygon(PackedVector2Array([c + Vector2(4, -26), c + Vector2(-14, 4), c + Vector2(-1, 4), c + Vector2(-6, 26), c + Vector2(16, -6), c + Vector2(2, -6)]), Color("#ffe14d") * tint)
		"hearts", "rainbow", "stars":
			var colors: Array = GameProgress.TRAILS["trail_" + icon]
			for k in colors.size():
				draw_circle(c + Vector2(-24 + k * (48.0 / colors.size()), 14 - k * 7), 8.0, (colors[k] as Color) * tint)
		"crown":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 16), c + Vector2(-24, -14), c + Vector2(-10, 0), c + Vector2(0, -22), c + Vector2(10, 0), c + Vector2(24, -14), c + Vector2(22, 16)]), Color("#ffc928") * tint)


func _draw_star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var radius := r if i % 2 == 0 else r * 0.45
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, GOLD)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color("#e08a00"), 4.0)


## Centered outlined text whose baseline is at `pos`.
func _text(font: Font, text: String, pos: Vector2, size: int, color: Color, outline: int) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := pos - Vector2(width / 2.0, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, OUTLINE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
