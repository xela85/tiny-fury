extends Node2D
## The snow run of the sled race (banquise boss, glacier_boss.gd). The camera
## does not move: the snow rushes past under the two racers, with bumps and
## ramps. Origin on the ground at the arena's left edge.
## - The snow is a height function, `height_at(x)`: the Yéti, his blocks and
##   the snowmen follow it, so what they touch is always what is drawn.
## - She stands on a flat invisible floor that rises and sinks to the height
##   of the snow under her feet (a slope sliding under a CharacterBody2D would
##   drag her along).
## - A ramp throws her up and gives a burst of speed: `ramp_taken`.
## She wears red skis all along. `stop()` ends the race: the snow settles,
## then the plain ground is back.

## She went over the lip of a ramp.
signal ramp_taken

enum Kind { BUMP, RAMP }

const WIDTH := 1920.0
## Snow speed (px/s), and how much faster it goes after a ramp.
const SPEED := 760.0
const BOOST := 0.8
const BOOST_TIME := 1.1
## New bumps and ramps appear this far from the left edge (off screen).
const SPAWN_X := WIDTH + 340.0
## Long soft waves, always there: the run is never flat.
const WAVE := 9.0
const WAVE_LENGTH := 840.0
const BUMP_HEIGHT := 46.0
const BUMP_HALF := 150.0
const RAMP_HEIGHT := 120.0
const RAMP_LENGTH := 330.0
const RAMP_DROP := 26.0
const RAMP_LAUNCH := -1050.0
## During the race she stays on the left part of the screen (px): the Yéti
## and what comes next need the rest.
const RACE_LIMIT := 860.0
const LIMIT_PUSH := 700.0
const SETTLE_TIME := 0.6
const FADE_TIME := 0.4
const DEPTH := 330.0
const STEP := 16.0
const PINES := 5
const STREAKS := 14
const FEET := 60.0
const LUGE := Color("#e0453a")
const LUGE_DARK := Color("#7a1f1a")
const SNOW := Color("#fbfeff")
const SNOW_SHADE := Color("#cfe6f7")
const ICE_TOP := Color("#8fc3ea")
const ICE_DEEP := Color("#3d6fb8")
const OUTLINE := Color("#4a78ad")
const FLAG := preload("res://assets/ai/glacier/race/flag.png")
const PINE := preload("res://assets/ai/glacier/race/pine.png")

## Bumps and ramps: {kind, s}; `s` = where on the run, x on screen = s - scroll.
## The s of a ramp is its lip.
var features: Array[Dictionary] = []
var scroll := 0.0
## True while she must stay behind the Yéti.
var racing := true
## 1 = normal speed; the Yéti slows the run when he is caught.
var pace := 1.0
var stopping := false
var _speed := 0.0
var _boost := 0.0
var _settle := 0.0
var _prev_scroll := 0.0
var _t := 0.0
var _player: CharacterBody2D
var _floor: AnimatableBody2D
var _front: Node2D
var _hidden: Array[CanvasItem] = []
var _old_leave := CharacterBody2D.PLATFORM_ON_LEAVE_ADD_VELOCITY
var _tilt := 0.0
var _player_prev := Vector2.ZERO


func _ready() -> void:
	# Before the racers: they read this frame's snow.
	process_physics_priority = -10
	_player = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	_front = Node2D.new()
	_front.name = "Front"
	_front.z_index = 2
	_front.draw.connect(_draw_front)
	add_child(_front)
	_make_floor()
	_set_skis(true)
	_hide_still_decor()


func _exit_tree() -> void:
	_set_skis(false)


# --- The snow (pure) ----------------------------------------------------------

## Pure: height (px, up) of one bump, `dx` px after its middle.
static func bump_height(dx: float) -> float:
	if absf(dx) >= BUMP_HALF:
		return 0.0
	return BUMP_HEIGHT * (0.5 + 0.5 * cos(PI * dx / BUMP_HALF))


## Pure: height of a ramp `dx` px after its lip: a long climb, then nothing.
static func ramp_height(dx: float) -> float:
	if dx <= -RAMP_LENGTH or dx >= RAMP_DROP:
		return 0.0
	if dx <= 0.0:
		var u := 1.0 + dx / RAMP_LENGTH
		return RAMP_HEIGHT * u * u * (1.6 - 0.6 * u)
	return RAMP_HEIGHT * (1.0 - dx / RAMP_DROP)


## Pure: height of the long waves at `s` px along the run.
static func wave_height(s: float) -> float:
	return WAVE * (1.0 + sin(TAU * s / WAVE_LENGTH))


## Pure: x of a scrolling item `i` of `count` after `dist` px (wraps).
static func scroll_x(i: int, count: int, dist: float, width: float) -> float:
	return fposmod(width * float(i) / count - dist, width)


## Height of the snow (px above the plain ground) at `x` px from the left edge.
func height_at(x: float) -> float:
	return _height(x, scroll)


func _height(x: float, at_scroll: float) -> float:
	var s := x + at_scroll
	var h := 0.0
	for f in features:
		var dx: float = s - float(f["s"])
		h = maxf(h, bump_height(dx) if f["kind"] == Kind.BUMP else ramp_height(dx))
	return (h + wave_height(s)) * _settle


## Slope of the snow at `x` (rad, on screen: negative = climbing to the right).
func slope_at(x: float) -> float:
	return -atan2(height_at(x + 45.0) - height_at(x - 45.0), 90.0)


# --- The race -----------------------------------------------------------------

func add_bump() -> void:
	features.append({"kind": Kind.BUMP, "s": scroll + SPAWN_X, "done": false})


func add_ramp() -> void:
	features.append({"kind": Kind.RAMP, "s": scroll + SPAWN_X, "done": false})


## Nothing more to come (what is still off screen is removed).
func clear_ahead() -> void:
	features = features.filter(func(f: Dictionary) -> bool:
		return float(f["s"]) - scroll < WIDTH + (RAMP_LENGTH if f["kind"] == Kind.RAMP else -BUMP_HALF) - RAMP_LENGTH)


func boost() -> void:
	_boost = BOOST_TIME


## The race is over: everything slows down and the snow settles.
func stop() -> void:
	stopping = true
	racing = false


func _physics_process(delta: float) -> void:
	_prev_scroll = scroll
	_boost = maxf(_boost - delta, 0.0)
	var goal := 0.0 if stopping else SPEED * pace * (1.0 + BOOST * _boost / BOOST_TIME)
	_speed = move_toward(_speed, goal, delta * SPEED * 2.0)
	scroll += _speed * delta
	_settle = move_toward(_settle, 0.0 if stopping else 1.0, delta / SETTLE_TIME)
	features = features.filter(func(f: Dictionary) -> bool: return float(f["s"]) - scroll > -BUMP_HALF * 2.0)
	if is_instance_valid(_player):
		_carry_player(delta)
		_player_prev = _player.global_position
	if stopping and _settle <= 0.0 and _speed <= 0.0:
		modulate.a -= delta / FADE_TIME
		if modulate.a <= 0.0:
			queue_free()


func _carry_player(delta: float) -> void:
	var x := _player.global_position.x - global_position.x
	if racing and x > RACE_LIMIT:
		x = maxf(RACE_LIMIT, x - LIMIT_PUSH * delta)
		_player.global_position.x = global_position.x + x
	if racing:
		_player.set(&"facing", 1) # her scream always goes to the Yéti
	_floor.position.y = -height_at(x)
	for f in features:
		if f["kind"] != Kind.RAMP or f["done"] or float(f["s"]) - scroll > x:
			continue
		f["done"] = true
		if stopping or _is_respawning():
			continue
		if _player.is_on_floor():
			_player.call(&"launch", RAMP_LAUNCH)
		boost()
		ramp_taken.emit()
	# She leans with the slope (skis and all), and forward in the air.
	var lean := slope_at(x) if _player.is_on_floor() else clampf(_player.velocity.y / 4000.0, -0.22, 0.22)
	_tilt = lerpf(_tilt, lean * _settle, minf(1.0, delta * 14.0))
	(_player.get_node(^"Visual") as Node2D).rotation = _tilt


func _is_respawning() -> bool:
	return _player.has_method(&"is_respawning") and _player.call(&"is_respawning")


func _make_floor() -> void:
	_floor = AnimatableBody2D.new()
	_floor.name = "SnowFloor"
	_floor.sync_to_physics = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH + 400.0, 160.0)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(WIDTH / 2.0, 80.0)
	_floor.add_child(collision)
	add_child(_floor)


func _set_skis(on: bool) -> void:
	if not is_instance_valid(_player) or not &"skiing" in _player:
		return
	_player.set(&"skiing", on)
	if on:
		# The rising snow must not add its speed to her jumps.
		_old_leave = _player.platform_on_leave
		_player.platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING
	else:
		_player.platform_on_leave = _old_leave
		(_player.get_node(^"Visual") as Node2D).rotation = 0.0
		for item in _hidden:
			if is_instance_valid(item):
				item.visible = true


## The pines and crystals planted in the arena would stand still in a rushing
## landscape: hidden during the race.
func _hide_still_decor() -> void:
	var level := get_parent().get_parent()
	if level == null:
		return
	var left := global_position.x
	for path: NodePath in [^"Decor", ^"GroundDressing"]:
		var group := level.get_node_or_null(path)
		if group == null:
			continue
		for item in group.get_children():
			var span := Rect2()
			if item is Sprite2D:
				span = (item as Sprite2D).get_global_transform() * (item as Sprite2D).get_rect()
			elif item is MeshInstance2D:
				var box := (item as MeshInstance2D).mesh.get_aabb()
				span = Rect2(box.position.x, box.position.y, box.size.x, box.size.y)
			else:
				continue
			if span.end.x > left and span.position.x < left + WIDTH:
				(item as CanvasItem).visible = false
				_hidden.append(item as CanvasItem)


# --- Drawing ------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if racing and is_instance_valid(_player) and _player.get(&"facing") == -1:
		# Going left is braking: she still looks ahead.
		_player.set(&"facing", 1)
		_player.call(&"_update_sprite")
	# The mountains go by too, slower and slower with the distance.
	var level := get_parent().get_parent()
	var background := level.get_node_or_null(^"Background") if level != null else null
	if background != null:
		for layer in background.get_children():
			if layer is Parallax2D:
				var p := layer as Parallax2D
				p.scroll_offset.x -= _speed * delta * p.scroll_scale.x * 0.5
	queue_redraw()
	_front.queue_redraw()


## Scroll between two physics frames, like the interpolated characters.
func _drawn_scroll() -> float:
	return lerpf(_prev_scroll, scroll, Engine.get_physics_interpolation_fraction())


func _draw() -> void:
	var at := _drawn_scroll()
	for i in PINES:
		var x := scroll_x(i, PINES, at * 0.72, WIDTH + 500.0) - 250.0
		var k := (0.42 + 0.1 * (i % 3)) * _settle
		if k > 0.02:
			_picture(PINE, Vector2(x, 14), k)
	for f in features:
		if f["kind"] == Kind.RAMP:
			var x: float = float(f["s"]) - at
			_picture(FLAG, Vector2(x - 26.0, -_height(x - 26.0, at) + 8.0), 0.6)
	_draw_snow(at)


## Bottom centre of the picture on `at`.
func _picture(tex: Texture2D, at: Vector2, k: float) -> void:
	var size := tex.get_size() * k
	draw_texture_rect(tex, Rect2(at - Vector2(size.x / 2.0, size.y), size), false)


## The snow in one mesh: white crust, soft shade under it, blue ice below.
func _draw_snow(at: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var line := PackedVector2Array()
	var layers: Array[float] = [0.0, 20.0, 44.0, 70.0, DEPTH]
	var tints: Array[Color] = [SNOW, SNOW, SNOW_SHADE, ICE_TOP, ICE_DEEP]
	var n := int(WIDTH / STEP) + 2
	# Columns stuck to the snow, so the lip of a ramp does not shimmer.
	var first := -fposmod(at, STEP)
	for i in n:
		var x := first + i * STEP
		var top := -_height(x, at)
		line.append(Vector2(x, top + 1.0))
		for k in layers.size():
			points.append(Vector2(x, top + layers[k] if k < 4 else DEPTH))
			colors.append(tints[k])
		if i == 0:
			continue
		var c := i * layers.size()
		for k in layers.size() - 1:
			var a := c - layers.size() + k
			var b := c + k
			indices.append_array([a, b, b + 1, a, b + 1, a + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
	draw_polyline(line, OUTLINE, 4.0, true)
	# Sparkling ice streaks rushing by inside the snow.
	var streaks := PackedVector2Array()
	for i in 16:
		var x := scroll_x(i, 16, at, WIDTH + 240.0) - 120.0
		var y := 92.0 + float((i * 67) % 150)
		var w := 50.0 + float((i * 31) % 70)
		streaks.append(Vector2(x, y))
		streaks.append(Vector2(x + w, y - 10.0))
	draw_multiline(streaks, Color(1, 1, 1, 0.4), 5.0)
	# Chevrons on the ramps: this way, up!
	for f in features:
		if f["kind"] != Kind.RAMP:
			continue
		for k in 3:
			var x: float = float(f["s"]) - at - 220.0 + 75.0 * k
			var chevron := PackedVector2Array()
			for p: Vector2 in [Vector2(-16, 10), Vector2(0, 10), Vector2(16, 26), Vector2(0, 42), Vector2(-16, 42), Vector2(0, 26)]:
				chevron.append(Vector2(x + p.x, p.y - _height(x + p.x, at)))
			draw_colored_polygon(chevron, Color("#ff9f3b") if (int(_t * 8.0) + k) % 3 != 2 else Color("#ffe45c"))


func _draw_front() -> void:
	if _speed > 60.0:
		var fast := _speed / SPEED
		for i in STREAKS:
			var x := scroll_x(i, STREAKS, _drawn_scroll() * 2.2, WIDTH + 400.0) - 200.0
			var y := -90.0 - float((i * 137) % 700)
			_front.draw_line(Vector2(x, y), Vector2(x + 90.0 * fast, y), Color(1, 1, 1, minf(0.4 * fast, 0.75)), 3.0)
	_draw_skis()


## Her red skis, always on her feet during the race (even in the air).
func _draw_skis() -> void:
	if not is_instance_valid(_player) or _is_respawning():
		return
	var feet := to_local(_player_prev.lerp(_player.global_position, Engine.get_physics_interpolation_fraction()) + Vector2(0, FEET))
	if feet.x < -80.0 or feet.x > WIDTH + 80.0:
		return
	var face := float(_player.get(&"facing")) if _player.get(&"facing") != null else 1.0
	for k in 2:
		var off := Vector2(-8.0 * face, -2.0) if k == 0 else Vector2(6.0 * face, 2.0)
		var col := LUGE.darkened(0.25) if k == 0 else LUGE
		var pts := ski_points(face)
		for i in pts.size():
			pts[i] = feet + (off + pts[i]).rotated(_tilt)
		_front.draw_polyline(pts, LUGE_DARK, 11.0, true)
		_front.draw_polyline(pts, col, 7.0, true)
	# Snow spray behind her when she glides.
	if _player.is_on_floor() and _speed > 60.0:
		for i in 3:
			var k2 := fmod(_t * 5.0 + i / 3.0, 1.0)
			_front.draw_circle(feet + Vector2(-60.0 - 50.0 * k2, -4.0 - 26.0 * k2 * (1.0 - k2 * 0.6)),
					11.0 * (1.0 - k2), Color(1, 1, 1, 0.8))


## Pure: a ski as a polyline under her feet, tip curled up in front.
static func ski_points(face: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-62 * face, 0), Vector2(50 * face, 0), Vector2(64 * face, -4),
		Vector2(72 * face, -14)])
