extends Control
## World map: the worlds side by side along a dotted road, on a long painted
## panorama where each world shows its own sky and hills (they melt into
## each other). Each world is a round "window" onto its level with its
## number and its stars. The map scrolls with the heroine: left/right moves
## her to the next world, A plays it, B goes back to the title, up/down picks
## a trail. Every level shows the stars collected there; the total and the
## next reward are shown on top and at the bottom. Nothing is ever locked as
## a punishment: a world opens when the previous one was finished (a cloud
## hides the ones still closed), finished ones can be replayed to find the
## missing stars. No words: numbers, stars and pictures only. Drawn in code.

signal level_chosen(index: int)
signal back_requested

const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")
const ShaderWarmup := preload("res://scripts/fx/shader_warmup.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")
const HEROINE_FRAMES := preload("res://assets/ai/heroine/heroine_ai_frames.tres")

const TITLE_SCENE := "res://scenes/ui/title.tscn"
const MUSIC := "jungle_loop"
const OUTLINE := Color("#2b1a4a")
const GOLD := Color("#ffd93b")
const NODE_RADIUS := 96.0
const RING_STARS := 8
## Map space: first world this far from the left edge, then one every SPACING px.
const MARGIN := 380.0
const SPACING := 470.0
## Height of the road (share of the screen) and its gentle wave (px).
const ROAD_Y := 0.47
const WAVE := 70.0
## Width of the cross-fade between two worlds' panoramas (px, each side).
const BLEND := 150.0
const SCROLL_SPEED := 6.0
const INPUT_GRACE := 0.3
const GO_DELAY := 0.8
const RESET_HOLD := 2.5
const RESET_RADIUS := 56.0
const PREVIEW_PATH := "res://assets/ui/map/%s_%d.webp"
## Painted art of each world (what its level shows): far sky and middle
## layer for the panorama, and the layer shown in its round window.
const ART := {
	"jungle": ["res://assets/ai/background/jungle_far.jpg", "res://assets/ai/background/jungle_mid.jpg", "res://assets/ai/background/jungle_near.png"],
	"volcan": ["res://assets/ai/background/volcan_far.jpg", "res://assets/ai/background/volcan_mid.png", "res://assets/ai/background/volcan_near.png"],
	"banquise": ["res://assets/ai/background/banquise_far.jpg", "res://assets/ai/background/banquise_mid.png", "res://assets/ai/background/banquise_near.png"],
	"plage": ["res://assets/ai/background/plage_far.jpg", "res://assets/ai/background/plage_mid.png", "res://assets/ai/background/plage_mid.png"],
	"jardin": ["res://assets/sprites/tiles/jardin/painted/bg_1_sky.png", "res://assets/sprites/tiles/jardin/painted/bg_2_hedges.png", "res://assets/sprites/tiles/jardin/painted/bg_3_flowers.png"],
	"bonbons": ["res://assets/sprites/tiles/bonbons/painted/bg_1_sky.png", "res://assets/sprites/tiles/bonbons/painted/bg_2_hills.png", "res://assets/sprites/tiles/bonbons/painted/bg_3_lollipops.png"],
	"lune": ["res://assets/sprites/tiles/lune/painted/bg_1_sky.png", "res://assets/sprites/tiles/lune/painted/bg_2_craters.png", "res://assets/sprites/tiles/lune/painted/bg_3_rocks.png"],
	"musique": ["res://assets/sprites/tiles/musique/painted/bg_1_sky.png", "res://assets/sprites/tiles/musique/painted/bg_2_pipes.png", "res://assets/sprites/tiles/musique/painted/bg_3_keys.png"],
	"poney": ["res://assets/sprites/tiles/poney/painted/bg_1_sky.png", "res://assets/sprites/tiles/poney/painted/bg_2_hills.png", "res://assets/sprites/tiles/poney/painted/bg_3_fence.png"],
	"cirque": ["res://assets/sprites/tiles/cirque/painted/bg_1_sky.png", "res://assets/sprites/tiles/cirque/painted/bg_2_tents.png", "res://assets/sprites/tiles/cirque/painted/bg_3_barrier.png"],
	"horloge": ["res://assets/sprites/tiles/horloge/painted/bg_1_wall.png", "res://assets/sprites/tiles/horloge/painted/bg_2_gears.png", "res://assets/sprites/tiles/horloge/painted/bg_3_beams.png"],
	"menage": ["res://assets/sprites/tiles/menage/painted/salon_wall.png", "res://assets/sprites/tiles/menage/painted/salon_near.png", "res://assets/sprites/tiles/menage/painted/map_front.png"],
	"nuages": ["res://assets/ai/background/nuages_far.jpg", "res://assets/ai/background/nuages_mid.png", "res://assets/ai/background/nuages_near.png"],
}

var selected := 0
var is_leaving := false
var input_grace := INPUT_GRACE
## Where the heroine stands, in map space (tweened between worlds).
var hero_map_pos := Vector2.ZERO
## Map-space x at the left edge of the screen.
var scroll := 0.0
var _age := 0.0
var reset_hold := 0.0
var _mouse_hold := false
var _music_for := -1
var _music_wait := 0.0
var _done := {}
var _total := 0
var _heroine: AnimatedSprite2D
var _move_tween: Tween
var _trail := ""
var _art: Array[Array] = []
## World whose pack she is waiting for (web), "" otherwise.
var _waiting := ""


func _ready() -> void:
	ShaderWarmup.start(self)
	_done = GameProgress.done_map()
	_total = GameProgress.total_stars()
	_trail = GameProgress.chosen_trail()
	selected = GameProgress.current_index(_done)
	if GameProgress.just_finished >= 0:
		selected = mini(GameProgress.just_finished + 1, GameProgress.LEVELS.size() - 1)
		if not GameProgress.is_unlocked(selected, _done):
			selected = GameProgress.just_finished
	for level in GameProgress.LEVELS:
		_art.append(_art_of(level["id"]))
	var packs := get_node_or_null(^"/root/WorldPacks")
	if packs != null:
		packs.world_ready.connect(_on_world_ready)
	_heroine = AnimatedSprite2D.new()
	_heroine.sprite_frames = HEROINE_FRAMES
	_heroine.scale = Vector2(0.3, 0.3)
	_heroine.offset = Vector2(0, -261.5)
	add_child(_heroine)
	_heroine.play(&"idle")
	var view := get_viewport_rect().size
	hero_map_pos = hero_position(selected)
	scroll = scroll_target(selected, view)
	_place_heroine()
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play_music"):
		sfx.call(&"play_music", MUSIC)
	if GameProgress.just_finished >= 0:
		_celebrate.call_deferred()
		var jf: Dictionary = GameProgress.LEVELS[GameProgress.just_finished]
		if is_complete(jf["id"], GameProgress.best_stars(jf["id"])) and sfx != null and sfx.has_method(&"play"):
			sfx.call(&"play", "star", 0.0)
		GameProgress.just_finished = -1


func _celebrate() -> void:
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"confetti"):
		fx.call(&"confetti", node_position(selected, get_viewport_rect().size) - Vector2(scroll, 0), 90)


func _process(delta: float) -> void:
	_age += delta
	_update_reset(delta)
	_prepare_music(delta)
	var target := scroll_target(selected, get_viewport_rect().size)
	scroll = lerpf(scroll, target, 1.0 - exp(-SCROLL_SPEED * delta))
	_place_heroine()
	queue_redraw()


## Once the heroine rests on a world for a second, its music is decoded ahead (web), so the
## level does not freeze while it starts.
func _prepare_music(delta: float) -> void:
	if _music_for == selected:
		return
	_music_wait += delta
	if _music_wait < 1.0:
		return
	_music_for = selected
	if is_waiting_for_pack(selected) or not GameProgress.is_unlocked(selected, _done):
		return
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"prepare_world_music"):
		sfx.call(&"prepare_world_music", GameProgress.LEVELS[selected]["id"])


func _place_heroine() -> void:
	_heroine.position = hero_map_pos - Vector2(scroll, 0) + Vector2(0, -absf(sin(_age * 3.0)) * 8.0)


## A little preview burst of the chosen trail on the heroine.
func _trail_fx() -> void:
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"sparkle"):
		fx.call(&"sparkle", _heroine.global_position)


static func reset_button_center(view: Vector2) -> Vector2:
	return Vector2(100, view.y - 100)


## Long press (R / pad Y / mouse held on the button) forgets all progress.
func _update_reset(delta: float) -> void:
	if is_leaving:
		return
	var holding := _mouse_hold or Input.is_action_pressed(Actions.RESET_PROGRESS)
	if not holding:
		reset_hold = maxf(reset_hold - delta * 3.0, 0.0)
		return
	reset_hold += delta
	if reset_hold >= RESET_HOLD:
		reset_hold = 0.0
		_mouse_hold = false
		do_reset()


func do_reset() -> void:
	GameProgress.reset_all()
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"sparkle"):
		fx.call(&"sparkle", _heroine.global_position)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "star", 0.0)
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


# --- Pure helpers ------------------------------------------------------------

## Pure: centre of world `index` in MAP space (x grows to the right; the
## screen shows [scroll, scroll + view.x]) on a screen of `view` pixels.
static func node_position(index: int, view: Vector2) -> Vector2:
	var y := view.y * ROAD_Y + WAVE * (1.0 if index % 2 == 0 else -1.0)
	return Vector2(MARGIN + SPACING * index, y)


## Pure: width of the whole map (px).
static func map_width() -> float:
	return MARGIN * 2.0 + SPACING * (GameProgress.LEVELS.size() - 1)


## Pure: scroll that centres world `index` on a `view` wide screen, never
## past the map ends.
static func scroll_target(index: int, view: Vector2) -> float:
	var x := node_position(index, view).x - view.x / 2.0
	return clampf(x, 0.0, maxf(0.0, map_width() - view.x))


## Pure: the selection after pressing left (-1) / right (+1): the neighbour
## level if it is open, else it stays.
static func move_selection(current: int, direction: int, done: Dictionary) -> int:
	var target := clampi(current + direction, 0, GameProgress.LEVELS.size() - 1)
	return target if GameProgress.is_unlocked(target, done) else current


## Pure: how many of the RING_STARS stars around a world are lit
## (0 % -> 0, 25 % -> 2, 50 % -> 4, 75 % -> 6, 100 % -> 8). Any collected
## star lights at least one; only a full world lights them all.
static func ring_filled(id: String, best: int) -> int:
	var index := GameProgress.level_index(id)
	var max_stars := int(GameProgress.LEVELS[index]["stars"]) if index >= 0 else 0
	if max_stars <= 0 or best <= 0:
		return 0
	if best >= max_stars:
		return RING_STARS
	return clampi(roundi(float(best) / max_stars * RING_STARS), 1, RING_STARS - 1)


## Pure: is the world fully collected (golden medallion)?
static func is_complete(id: String, best: int) -> bool:
	return ring_filled(id, best) == RING_STARS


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


## Pure: Catmull-Rom point between p1 and p2 (t 0..1).
static func spline(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)


## Where the heroine stands above world `index` (map space).
func hero_position(index: int) -> Vector2:
	return node_position(index, get_viewport_rect().size) + Vector2(0, -NODE_RADIUS + 12)


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var centre := reset_button_center(get_viewport_rect().size)
		_mouse_hold = event.pressed and event.position.distance_to(centre) <= RESET_RADIUS * 1.4
		if _mouse_hold:
			return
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
	_music_wait = 0.0
	_heroine.flip_h = direction < 0
	if _move_tween != null:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "hero_map_pos", hero_position(index), 0.35) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "jump", 0.0)


## The three painted layers of a world. Until its pack is downloaded (web) the
## map shows the half-size copies shipped with the map (tools/map_previews.py).
func _art_of(id: String) -> Array:
	var paths: Array = ART.get(id, ART["jungle"])
	var out := []
	for layer in 3:
		var path: String = paths[layer]
		if not ResourceLoader.exists(path):
			path = PREVIEW_PATH % [id, layer]
		out.append(load(path) as Texture2D)
	return out


func _on_world_ready(id: String) -> void:
	var i := GameProgress.level_index(id)
	if i >= 0 and i < _art.size():
		_art[i] = _art_of(id)
	if _waiting == id:
		_waiting = ""
		if GameProgress.LEVELS[selected]["id"] == id:
			_start_selected()


## Is the world under the heroine still on its way (web: its pack is downloading)?
func is_waiting_for_pack(index: int) -> bool:
	var packs := get_node_or_null(^"/root/WorldPacks")
	return packs != null and not packs.is_ready(GameProgress.LEVELS[index]["id"])


## Starts the selected level (after a short party). If its pack has not arrived
## yet (web), the heroine waits and a ring fills around the world.
func play_selected() -> void:
	if is_leaving or not GameProgress.is_unlocked(selected, _done):
		return
	if is_waiting_for_pack(selected):
		var id: String = GameProgress.LEVELS[selected]["id"]
		_waiting = id
		get_node(^"/root/WorldPacks").request(id, true)
		return
	_start_selected()


func _start_selected() -> void:
	if is_leaving:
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
	var font := ThemeDB.fallback_font
	_draw_panorama(view)
	_draw_road(view)
	for i in GameProgress.LEVELS.size():
		_draw_level(i, view, font)
	_draw_edge_arrows(view)
	_draw_total(view, font)
	_draw_trail_choice(view, font)
	_draw_rewards(view, font)
	_draw_reset_button(view)


## Each world's sky and hills fill its slice of the panorama; neighbours
## cross-fade over 2 x BLEND px.
func _draw_panorama(view: Vector2) -> void:
	var count := GameProgress.LEVELS.size()
	draw_rect(Rect2(Vector2.ZERO, view), Color("#9fd8ff"))
	for i in count:
		var c := node_position(i, view).x
		var x0 := 0.0 if i == 0 else c - SPACING / 2.0
		var x1 := map_width() if i == count - 1 else c + SPACING / 2.0
		if x1 + BLEND < scroll or x0 - BLEND > scroll + view.x:
			continue
		var tint := Color.WHITE if GameProgress.is_unlocked(i, _done) else Color(0.62, 0.62, 0.7)
		for layer in 2:
			_draw_slice(_art[i][layer], c, x0, x1, i > 0, i < count - 1, view, tint)


func _draw_slice(tex: Texture2D, centre: float, x0: float, x1: float, fade_left: bool, fade_right: bool, view: Vector2, tint: Color) -> void:
	if tex == null:
		return
	var scale := view.y / float(tex.get_height())
	var tex_w := tex.get_width() * scale
	var xs: Array[float] = [x0 - (BLEND if fade_left else 0.0), x0 + (BLEND if fade_left else 0.0),
			x1 - (BLEND if fade_right else 0.0), x1 + (BLEND if fade_right else 0.0)]
	var alphas: Array[float] = [0.0 if fade_left else 1.0, 1.0, 1.0, 0.0 if fade_right else 1.0]
	for k in 3:
		var a := xs[k]
		var b := xs[k + 1]
		if b <= a:
			continue
		var ua := 0.5 + (a - centre) / tex_w
		var ub := 0.5 + (b - centre) / tex_w
		var pts := PackedVector2Array([Vector2(a - scroll, 0), Vector2(b - scroll, 0), Vector2(b - scroll, view.y), Vector2(a - scroll, view.y)])
		var uvs := PackedVector2Array([Vector2(ua, 0), Vector2(ub, 0), Vector2(ub, 1), Vector2(ua, 1)])
		var ca := Color(tint, alphas[k])
		var cb := Color(tint, alphas[k + 1])
		draw_polygon(pts, PackedColorArray([ca, cb, cb, ca]), uvs, tex)


## The road: a dotted path through every world, golden where it was walked.
func _draw_road(view: Vector2) -> void:
	var count := GameProgress.LEVELS.size()
	var pts: Array[Vector2] = []
	for i in count:
		pts.append(node_position(i, view) - Vector2(scroll, 0))
	for i in count - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p3 := pts[mini(i + 2, count - 1)]
		var walked := bool(_done.get(GameProgress.LEVELS[i]["id"], false))
		var steps := 14
		for k in steps + 1:
			var p := spline(p0, pts[i], pts[i + 1], p3, float(k) / steps)
			if p.distance_to(pts[i]) < NODE_RADIUS + 10.0 or p.distance_to(pts[i + 1]) < NODE_RADIUS + 10.0:
				continue
			draw_circle(p, 14.0, OUTLINE)
			draw_circle(p, 10.0, GOLD if walked else Color("#fff4dc"))


func _draw_level(i: int, view: Vector2, font: Font) -> void:
	var level: Dictionary = GameProgress.LEVELS[i]
	var open := GameProgress.is_unlocked(i, _done)
	var done := bool(_done.get(level["id"], false))
	var c := node_position(i, view) - Vector2(scroll, 0)
	if c.x < -NODE_RADIUS * 2.0 or c.x > view.x + NODE_RADIUS * 2.0:
		return
	var r := NODE_RADIUS
	var color: Color = level["color"] if open else Color("#9a93ad")
	if i == selected:
		r += 6.0 + sin(_age * 6.0) * 4.0
		draw_circle(c, r + 26.0, Color(1, 1, 1, 0.45))
	draw_circle(c + Vector2(0, 10), r + 14.0, Color(0, 0, 0, 0.25))
	draw_circle(c, r + 14.0, OUTLINE)
	draw_circle(c, r + 8.0, GOLD if done else color)
	# The window onto the world: its sky and hills, zoomed out.
	var tint := Color.WHITE if open else Color(0.5, 0.5, 0.58)
	for layer in [0, 2]:
		_draw_window(_art[i][layer], c, r, tint)
	draw_circle(c - Vector2(r * 0.35, r * 0.4), r * 0.22, Color(1, 1, 1, 0.25))
	if not open:
		_draw_cloud(c + Vector2(0, 6), r * 0.75)
		_draw_padlock(c + Vector2(0, 14), r * 0.5)
	# Number badge.
	var badge := c + Vector2(-r * 0.78, -r * 0.78)
	draw_circle(badge, 34.0, OUTLINE)
	draw_circle(badge, 28.0, color)
	_text(font, str(i + 1), badge + Vector2(0, 16), 44, Color.WHITE, 6)
	if open:
		_draw_ring(c, r, GameProgress.best_stars(level["id"]), level["id"], i)
		if is_waiting_for_pack(i):
			_draw_loading(c, r, level["id"])


## A world still downloading (web): a ring that fills as the pack arrives and a
## wreath of dots turning around it; faster and brighter once she waits for it.
func _draw_loading(c: Vector2, r: float, id: String) -> void:
	var packs := get_node(^"/root/WorldPacks")
	var waiting := _waiting == id
	var ring_r := r + 30.0
	draw_arc(c, ring_r, 0.0, TAU, 64, OUTLINE, 22.0, true)
	draw_arc(c, ring_r, 0.0, TAU, 64, Color(1, 1, 1, 0.35), 12.0, true)
	var failure: int = packs.failure_of(id)
	if failure > 0:
		_draw_failure(c, r, failure, packs.detail_of(id))
	var got: float = packs.progress(id)
	if got > 0.0:
		draw_arc(c, ring_r, -PI / 2.0, -PI / 2.0 + TAU * got, 64, Color("#ffd93b"), 12.0, true)
	for k in 8:
		var a := _age * (4.0 if waiting else 1.6) + TAU * k / 8.0
		var p := c + Vector2(cos(a), sin(a)) * (ring_r + 28.0)
		draw_circle(p, (13.0 if waiting else 8.0) * (0.55 + 0.45 * sin(a * 2.0 + _age * 3.0)), Color(1, 0.96, 0.66, 0.95 if waiting else 0.7))


## The download of this world failed: a red cross and as many white dots as the failure code
## (1 network, 2 server status, 3 empty answer, 4 write, 5 mount, 6 start). No text.
func _draw_failure(c: Vector2, r: float, failure: int, detail := 0) -> void:
	var red := Color("#e8433c")
	var s := r * 0.45
	draw_line(c + Vector2(-s, -s), c + Vector2(s, s), OUTLINE, 22.0, true)
	draw_line(c + Vector2(-s, s), c + Vector2(s, -s), OUTLINE, 22.0, true)
	draw_line(c + Vector2(-s, -s), c + Vector2(s, s), red, 14.0, true)
	draw_line(c + Vector2(-s, s), c + Vector2(s, -s), red, 14.0, true)
	for k in failure:
		var p := c + Vector2((k - (failure - 1) * 0.5) * 34.0, r + 70.0)
		draw_circle(p, 15.0, OUTLINE)
		draw_circle(p, 10.0, Color.WHITE)
	# Second row, yellow: the detail (HTTPRequest result code, or 4 / 5 for a 4xx / 5xx answer).
	for k in detail:
		var p := c + Vector2((k - (detail - 1) * 0.5) * 34.0, r + 112.0)
		draw_circle(p, 15.0, OUTLINE)
		draw_circle(p, 10.0, GOLD)


## Ring of stars around a world: lit ones are gold, the rest are dim
## outlines. A complete world gets a sparkling golden medallion.
func _draw_ring(c: Vector2, r: float, best: int, id: String, index: int) -> void:
	var filled := ring_filled(id, best)
	var complete := filled == RING_STARS
	var ring_r := r + 50.0
	if complete:
		var pulse := 0.5 + 0.5 * sin(_age * 3.0)
		draw_arc(c, r + 22.0, 0.0, TAU, 64, Color(1, 0.85, 0.2, 0.55 + 0.3 * pulse), 10.0, true)
	for k in RING_STARS:
		var a := -PI / 2.0 + TAU * k / RING_STARS
		var p := c + Vector2(cos(a), sin(a)) * ring_r
		if k < filled:
			_draw_star(p, 26.0 if complete else 21.0)
		else:
			_draw_star_dim(p, 18.0)
	if complete:
		for k in 5:
			var phase := fposmod(_age * 0.9 + k * 0.2 + index * 0.13, 1.0)
			var a := TAU * (k * 0.37 + index * 0.1) + _age * 0.5
			var p := c + Vector2(cos(a), sin(a)) * (r + 8.0)
			var sz := 10.0 * sin(phase * PI)
			draw_line(p - Vector2(sz, 0), p + Vector2(sz, 0), Color.WHITE, 4.0)
			draw_line(p - Vector2(0, sz), p + Vector2(0, sz), Color.WHITE, 4.0)


func _draw_star_dim(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var radius := r if i % 2 == 0 else r * 0.45
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, Color(0.17, 0.1, 0.29, 0.75))
	pts.append(pts[0])
	draw_polyline(pts, Color(1, 1, 1, 0.45), 3.0)


func _draw_window(tex: Texture2D, c: Vector2, r: float, tint: Color) -> void:
	if tex == null:
		return
	# Show a slice of the bottom 70 % of the picture, as wide as tall.
	var aspect := float(tex.get_height()) / float(tex.get_width())
	var v0 := 0.25
	var v1 := 1.0
	var half_u := (v1 - v0) * aspect / 2.0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * r)
		uvs.append(Vector2(0.5 + d.x * half_u, (v0 + v1) / 2.0 + d.y * (v1 - v0) / 2.0))
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(tint)
	draw_polygon(pts, cols, uvs, tex)


## A padlock (no text): the world is closed until the previous one is finished.
func _draw_padlock(c: Vector2, s: float) -> void:
	var body := Rect2(c + Vector2(-s * 0.6, -s * 0.1), Vector2(s * 1.2, s * 0.95))
	draw_arc(c + Vector2(0, -s * 0.1), s * 0.42, PI, TAU, 20, OUTLINE, s * 0.2, true)
	draw_rect(body.grow(s * 0.08), OUTLINE)
	draw_rect(body, GOLD)
	draw_circle(c + Vector2(0, s * 0.3), s * 0.14, OUTLINE)
	draw_rect(Rect2(c + Vector2(-s * 0.05, s * 0.3), Vector2(s * 0.1, s * 0.3)), OUTLINE)


func _draw_cloud(c: Vector2, r: float) -> void:
	for p in [Vector2(-0.6, 0.15), Vector2(0.6, 0.15), Vector2(-0.25, -0.2), Vector2(0.3, -0.25), Vector2(0, 0.25)]:
		draw_circle(c + p * r, r * 0.55, Color(1, 1, 1, 0.85))


## Bouncing arrows at the screen edges when more worlds wait that way.
func _draw_reset_button(view: Vector2) -> void:
	var c := reset_button_center(view)
	var r := RESET_RADIUS
	draw_circle(c, r, Color(0.17, 0.1, 0.29, 0.8))
	draw_arc(c, r, 0.0, TAU, 48, GOLD if reset_hold <= 0.0 else Color(1, 1, 1, 0.5), 5.0, true)
	# Circular arrow.
	var ar := r * 0.5
	draw_arc(c, ar, -PI * 0.15, PI * 1.6, 32, Color.WHITE, 8.0, true)
	var tip := c + Vector2(cos(-PI * 0.15), sin(-PI * 0.15)) * ar
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-4, -22), tip + Vector2(26, 6), tip + Vector2(-20, 14)]), Color.WHITE)
	# Which key to hold: R on the keyboard, the yellow Y button on the pad.
	var hint := c + Vector2(0, -r - 44)
	var yellow := Color("#f2c200")
	if not ButtonGlyph.draw_key(self, "Y", hint, 24.0, yellow):
		draw_circle(hint, 30.0, OUTLINE)
		draw_circle(hint, 26.0, yellow)
		var font := ThemeDB.fallback_font
		draw_string(font, hint + Vector2(-11, 12), "Y", HORIZONTAL_ALIGNMENT_CENTER, 22, 36, Color.WHITE)
	if reset_hold > 0.0:
		var k := clampf(reset_hold / RESET_HOLD, 0.0, 1.0)
		draw_arc(c, r + 10, -PI / 2, -PI / 2 + TAU * k, 48, Color("#ff5a4a"), 10.0, true)


func _draw_edge_arrows(view: Vector2) -> void:
	var bob := sin(_age * 5.0) * 8.0
	var y := view.y * ROAD_Y + 170.0
	if scroll > 4.0:
		_arrow(Vector2(46 - bob, y), -1.0)
	if scroll < map_width() - view.x - 4.0:
		_arrow(Vector2(view.x - 46 + bob, y), 1.0)


func _arrow(tip: Vector2, dir: float) -> void:
	var pts := PackedVector2Array([tip, tip + Vector2(-46 * dir, -40), tip + Vector2(-46 * dir, 40)])
	draw_colored_polygon(pts, GOLD)
	pts.append(pts[0])
	draw_polyline(pts, OUTLINE, 6.0, true)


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
	var slot := 118.0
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
		"hearts", "rainbow", "stars", "bubbles":
			var colors: Array = GameProgress.TRAILS["trail_" + icon]
			for k in colors.size():
				draw_circle(c + Vector2(-24 + k * (48.0 / colors.size()), 14 - k * 7), 8.0, (colors[k] as Color) * tint)
		"wings":
			for sgn in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(sgn * 4, 2), c + Vector2(sgn * 18, -24), c + Vector2(sgn * 34, -10), c + Vector2(sgn * 28, 12)]), Color("#b9e4ff") * tint)
		"aura":
			for k in 5:
				_draw_star(c + Vector2(cos(k * 1.3) * 22, sin(k * 1.3) * 18), 7.0 if tint.a > 0.5 else 5.0)
		"boots":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -22), c + Vector2(6, -22), c + Vector2(8, 4), c + Vector2(26, 10), c + Vector2(26, 22), c + Vector2(-14, 22)]), Color("#7a4bd6") * tint)
			draw_circle(c + Vector2(30, -12), 5.0, Color("#ffd93b") * tint)
		"halo":
			draw_arc(c + Vector2(0, -10), 24.0, 0.0, TAU, 20, Color("#ffd93b") * tint, 5.0)
			draw_circle(c + Vector2(0, 12), 10.0, Color("#ff5fa2") * tint)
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
