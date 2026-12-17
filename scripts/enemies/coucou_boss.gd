extends "res://scripts/enemies/trex_boss.gd"
## Clock world boss: Coucou, a cuckoo-dino (round feathered body, a little
## dinosaur crest, a big yellow beak) who lives in the chalet at the top of a
## giant cuckoo clock. Out on his spring, he throws big speckled eggs into
## the arena. He is GOLDEN, so immune to time: when she rewinds, his eggs fly
## back up into his beak while he stays put ("gloup!" hiccup): that is the
## only way to beat him. Three swallowed eggs and he hiccups so hard he
## tumbles out of his house onto the floor, dizzy: the doudou falls.
## A rewind always brings him out of his house (he wonders what is going on),
## so a returning egg never hits a closed door. Eggs only bump her while they
## fall on her (never when rolling), and rewinding gives the heart back.
## Drawn in code (case, chalet, spring, bird).

enum Phase { HIDDEN, OUT, DIZZY, FALL, CALM }

const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
const Egg := preload("res://scripts/enemies/coucou_egg.gd")
const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")

## Five eggs to swallow (~30 s fight: with three the bot won in 14 s).
const HITS := 5
## The door of his chalet, from his origin (on the arena floor).
const DOOR := Vector2(0, -640)
## How far the spring pushes him out (px, to the left).
const SPRING_OUT := 190.0
const HIDDEN_TIME := 1.4
const OUT_TIME := 6.5
## When he throws, after coming out (s).
const THROWS: Array[float] = [0.9, 2.5, 4.1]
## From the 3rd swallowed egg on he gets cross: four eggs, closer together.
const THROWS_CROSS: Array[float] = [0.8, 1.8, 2.8, 3.8]
const CROSS_FROM := 2
## After a dizzy spell he hides in the clock (door shut) this long.
const SULK_TIME := 2.2
const DIZZY_TIME := 1.6
const FALL_TIME := 1.0
## Throw targets: around her, never closer to him than this (px).
const MIN_THROW_DIST := 360.0
## After this long without a swallowed egg, a bubble shows LB + egg arrow.
const HINT_AFTER := 9.0
## The "BONK!" when an egg flies back into his beak: how long his reaction
## lasts (knocked back, egg bulging down his throat, shocked eyes, a burst).
const GULP_TIME := 1.1

const WOOD := Color("#7a4a26")
const WOOD_DARK := Color("#4a2a16")
const WOOD_LIGHT := Color("#b07a44")
const ROOF := Color("#5a3a22")
const GOLD := Color("#ffd24a")
const FEATHER := Color("#5fb0c8")
const FEATHER_DARK := Color("#3a7a98")
const BELLY := Color("#fff1d0")
const BEAK := Color("#ffc23a")
const CREST := Color("#ff7a3a")
const INK := Color("#2b1d3a")
const SHELL_TINT := Color("#fff6e0")

signal swallowed(count: int)

var phase := Phase.HIDDEN
var hits := 0
var rewind_immune := true
## How far out he is (0 = inside, 1 = fully out).
var out := 0.0
var eggs: Array[Node2D] = []
var _phase_time := 0.0
var _thrown := 0
var _since_hit := 0.0
var _fall_y := 0.0
var _flap := 0.0
var _hint_shown := false
## 1 just after an egg flew back into his beak, down to 0 over GULP_TIME.
var gulp := 0.0
## Nothing happens before she walks into the arena.
var active := false


func _ready() -> void:
	super()
	_sprite.visible = false
	_dust.visible = false
	add_to_group(&"rewind_immune")
	set_meta(TimeRewind.IMMUNE, true)


func start_fight() -> void:
	active = true
	brain.state = Brain.State.IDLE
	phase = Phase.HIDDEN
	_phase_time = HIDDEN_TIME - 0.6
	_sfx("tick", 1.0)


func _rewinding() -> bool:
	var tr := TimeRewind.find(self)
	return tr != null and tr.rewinding


## His beak (global): where eggs leave and come back.
func beak() -> Vector2:
	return global_position + DOOR + Vector2(-SPRING_OUT * out - 70.0, 6.0 + _fall_y)


func is_out() -> bool:
	return phase == Phase.OUT or phase == Phase.DIZZY


func is_dizzy() -> bool:
	return phase == Phase.DIZZY or phase == Phase.CALM or phase == Phase.FALL


## Pure: how far the egg knocks him back (into his clock and up), 1 = it
## just hit, 0 = over: a sharp jolt, then a wobble back into place.
static func knockback(g: float) -> Vector2:
	if g <= 0.0:
		return Vector2.ZERO
	var k := 1.0 - g
	var jolt := exp(-k * 4.0) * cos(k * 14.0)
	return Vector2(70.0, -24.0) * jolt


## Pure: when he throws, by seconds out, after `swallowed_count` eggs.
static func throws_for(swallowed_count: int) -> Array[float]:
	return THROWS_CROSS if swallowed_count >= CROSS_FROM else THROWS


## Pure: may a returning egg be swallowed (and count) in this phase?
static func can_swallow(p: int) -> bool:
	return p == Phase.OUT


## Pure: where an egg aims, from the beak x `bx`, at her x `px`: at her, but
## at least MIN_THROW_DIST away from him and inside the arena [lo, hi].
static func throw_target(bx: float, px: float, lo: float, hi: float) -> float:
	var x := minf(px, bx - MIN_THROW_DIST)
	return clampf(x, lo, hi)


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	gulp = move_toward(gulp, 0.0, delta / GULP_TIME)
	if not active:
		queue_redraw()
		return
	_phase_time += delta
	_flap += delta
	_since_hit += delta
	var rewinding := _rewinding()
	match phase:
		Phase.HIDDEN:
			out = move_toward(out, 0.0, delta * 4.0)
			if _phase_time >= (SULK_TIME if hits > 0 else HIDDEN_TIME) or rewinding:
				_come_out()
		Phase.OUT:
			out = move_toward(out, 1.0, delta * 5.0)
			if not rewinding:
				var throws := throws_for(hits)
				while _thrown < throws.size() and _phase_time >= throws[_thrown]:
					_throw()
					_thrown += 1
				if _phase_time >= OUT_TIME:
					phase = Phase.HIDDEN
					_phase_time = 0.0
			else:
				_phase_time = minf(_phase_time, OUT_TIME - 1.0)
		Phase.DIZZY:
			out = 1.0
			if _phase_time >= DIZZY_TIME:
				# Back into the clock to sulk, then out again.
				phase = Phase.HIDDEN
				_phase_time = 0.0
				_thrown = 0
				_sfx("cuckoo", 0.85)
		Phase.FALL:
			var u := minf(1.0, _phase_time / FALL_TIME)
			out = 1.0
			_fall_y = -DOOR.y * u * u
			if u >= 1.0:
				_calm()
	var alive: Array[Node2D] = []
	for e in eggs:
		if is_instance_valid(e):
			alive.append(e)
	eggs = alive
	brain.x = global_position.x
	queue_redraw()


func _come_out() -> void:
	phase = Phase.OUT
	_phase_time = 0.0
	_thrown = 0
	_sfx("cuckoo", 1.0)


func _throw() -> void:
	var arena := get_parent() as Node2D
	var lo := (arena.global_position.x if arena != null else global_position.x - 1500.0) + 140.0
	var px := _player.global_position.x if is_instance_valid(_player) else lo + 400.0
	var b := beak()
	var target := Vector2(throw_target(b.x, px + randf_range(-60.0, 60.0), lo, b.x - MIN_THROW_DIST), global_position.y)
	var egg := Egg.new()
	egg.name = "Egg"
	egg.boss = self
	egg.from = b
	egg.to = target
	egg.floor_left = lo - 100.0
	var tr := TimeRewind.find(self)
	egg.born = tr.world_time if tr != null else 0.0
	(arena if arena != null else get_parent()).add_child(egg)
	eggs.append(egg)
	_squash(Vector2(1.2, 0.85))
	_sfx("plop", 1.2)


## An egg flew back into his beak (rewind). True if it counts.
func swallow(_egg: Node) -> bool:
	if not can_swallow(phase):
		# Still a visible BONK (he gulps it), it just doesn't count twice.
		if phase != Phase.CALM:
			gulp = 1.0
			_sfx("egg_back", 1.1)
		Fx.sparkle(beak(), GOLD, 12)
		return false
	hits += 1
	brain.hits = hits
	_since_hit = 0.0
	_hint_shown = false
	gulp = 1.0
	Fx.hitstop(0.08)
	_sfx("egg_back", 1.0)
	_sfx("boss_hit", 1.1)
	Fx.sparkle(beak(), Color("#fff27a"), 30)
	Fx.confetti(beak(), 30)
	Fx.shake(6.0, 0.2)
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", beak())
	hit_taken.emit(hits)
	swallowed.emit(hits)
	_phase_time = 0.0
	if hits >= HITS:
		phase = Phase.FALL
		_sfx("whoosh", 0.8)
	else:
		phase = Phase.DIZZY
	return true


func _calm() -> void:
	phase = Phase.CALM
	_phase_time = 0.0
	_fall_y = -DOOR.y
	brain.state = Brain.State.CALM
	brain.facing = -1
	for e in eggs:
		if is_instance_valid(e):
			e.call(&"crack")
	_sfx("boing", 0.8)
	_sfx("cuckoo", 0.8)
	Fx.confetti(global_position + Vector2(-SPRING_OUT, -120), 70)
	Fx.shake(5.0, 0.3)
	remove_from_group(GROUP)
	calmed.emit()


## Where she should look: true while the hint bubble is up.
func hint_visible() -> bool:
	return is_out() and _since_hit >= HINT_AFTER and not eggs.is_empty() and phase != Phase.CALM


# --- Contact: he never hurts and is never stomped --------------------------

func _check_player_contact() -> void:
	pass


func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	pass


func push(_from_position: Vector2, _strength: float) -> void:
	pass


func stun_now(_seconds := Brain.DIZZY_TIME) -> bool:
	return false


func take_hit() -> bool:
	return false


func hug() -> void:
	hugging = true
	_squash(Vector2(0.9, 1.1))
	Fx.sparkle(global_position + Vector2(-SPRING_OUT, -160), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


# --- Drawing (local space; origin on the floor under the clock) -------------

func _draw() -> void:
	_draw_case()
	var body := DOOR + Vector2(-SPRING_OUT * out - 10.0, _fall_y)
	if phase == Phase.CALM:
		body = Vector2(-SPRING_OUT - 30.0, -70.0)
	elif out > 0.02:
		_draw_spring(DOOR + Vector2(-26, 0), body + Vector2(40, 0))
	if out > 0.02 or phase == Phase.CALM:
		body += knockback(gulp)
		_draw_bird(body)
	_draw_door()
	_draw_hits()
	if hint_visible():
		_draw_hint(body + Vector2(-60, -190))


func _draw_case() -> void:
	# The tall clock case standing on the floor.
	var w := 150.0
	draw_rect(Rect2(-w / 2.0 + 8, DOOR.y + 120, w, -DOOR.y - 120), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-w / 2.0, DOOR.y + 110, w, -DOOR.y - 110), WOOD_DARK)
	draw_rect(Rect2(-w / 2.0 + 10, DOOR.y + 120, w - 20, -DOOR.y - 130), WOOD)
	# Its glass window with the pendulum (his own time: golden, immune).
	var win := Rect2(-44, DOOR.y + 200, 88, 300)
	draw_rect(win, Color("#2a1a10"))
	var a := 0.35 * sin(_wobble_time * 2.6)
	var top := Vector2(0, win.position.y + 10)
	var bob := top + Vector2(sin(a), cos(a)) * 250.0
	draw_line(top, bob, GOLD, 4.0, true)
	draw_circle(bob, 26.0, GOLD)
	draw_circle(bob + Vector2(-7, -7), 9.0, Color("#fff3c0"))
	draw_rect(win, Color(1, 1, 1, 0.08))
	draw_rect(Rect2(-w / 2.0 - 12, -24, w + 24, 24), WOOD_DARK)
	# The chalet on top.
	var cw := 260.0
	var base := DOOR.y + 120
	draw_rect(Rect2(-cw / 2.0, DOOR.y - 110, cw, 230), WOOD)
	for i in 6:
		draw_line(Vector2(-cw / 2.0 + 10 + i * 48.0, DOOR.y - 100), Vector2(-cw / 2.0 + 10 + i * 48.0, base - 6), WOOD_LIGHT, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-cw / 2.0 - 40, DOOR.y - 100), Vector2(0, DOOR.y - 250),
			Vector2(cw / 2.0 + 40, DOOR.y - 100), Vector2(cw / 2.0 + 20, DOOR.y - 80), Vector2(0, DOOR.y - 215),
			Vector2(-cw / 2.0 - 20, DOOR.y - 80)]), ROOF)
	# Carved leaves along the roof and a little bird on top.
	for i in 7:
		var x := -cw / 2.0 - 20 + i * (cw + 40) / 6.0
		var y := DOOR.y - 90 - (1.0 - absf(x) / (cw / 2.0 + 20)) * 125.0
		draw_circle(Vector2(x, y), 12.0, Color("#3a6a2a"))
	# The clock face under the door.
	var fc := Vector2(0, DOOR.y + 70)
	draw_circle(fc, 40.0, GOLD)
	draw_circle(fc, 34.0, Color("#fbf1d8"))
	var h := _wobble_time * 0.8
	draw_line(fc, fc + Vector2(sin(h), -cos(h)) * 26.0, INK, 3.0, true)
	draw_line(fc, fc + Vector2(sin(h / 12.0), -cos(h / 12.0)) * 16.0, INK, 5.0, true)
	# Pine-cone weights on chains.
	for sx: float in [-40.0, 40.0]:
		var ln := 120.0 + 30.0 * sx / 40.0
		draw_line(Vector2(sx, -20), Vector2(sx, -20 + ln * 0.0), INK, 2.0)
	draw_rect(Rect2(-w / 2.0, DOOR.y + 110, w, 12), WOOD_DARK)


func _draw_door() -> void:
	# The two little doors swing open as he comes out.
	var d := DOOR
	var dw := 64.0
	var dh := 84.0
	draw_rect(Rect2(d.x - dw / 2.0, d.y - dh / 2.0, dw, dh), Color("#1a100a"))
	var open := clampf(out * 3.0, 0.0, 1.0) if phase != Phase.CALM else 1.0
	var lw := dw / 2.0 * (1.0 - open * 0.85)
	draw_rect(Rect2(d.x - dw / 2.0 - open * 18.0, d.y - dh / 2.0, lw, dh), WOOD_LIGHT)
	draw_rect(Rect2(d.x + dw / 2.0 - lw + open * 18.0, d.y - dh / 2.0, lw, dh), WOOD_LIGHT)
	draw_arc(Vector2(d.x, d.y - dh / 2.0), dw / 2.0 + 6.0, PI, TAU, 16, WOOD_DARK, 8.0, true)


func _draw_spring(a: Vector2, b: Vector2) -> void:
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var u := float(i) / n
		var p := a.lerp(b, u)
		p.y += (12.0 if i % 2 == 0 else -12.0) * (0.0 if i == 0 or i == n else 1.0)
		pts.append(p)
	draw_polyline(pts, Color("#c9c0b0"), 5.0, true)
	draw_polyline(pts, Color("#7a7468"), 2.0, true)


func _draw_bird(c: Vector2) -> void:
	var dizzy := phase == Phase.DIZZY or phase == Phase.CALM or phase == Phase.FALL
	var sq := _visual.scale
	var k := 1.0 - gulp
	# Swallowing: his body swells as the egg goes down (gulp 1 -> 0).
	var r := 62.0 * (1.0 + (0.16 * sin(PI * minf(k / 0.7, 1.0)) if gulp > 0.0 else 0.0))
	# Golden glow: time does not touch him.
	draw_circle(c, r + 26.0 + 4.0 * sin(_wobble_time * 4.0), Color(1, 0.85, 0.3, 0.18))
	# Tail feathers.
	for i in 3:
		var ang := -0.5 + i * 0.4
		var tip := c + Vector2(r + 50.0, -20.0).rotated(ang * 0.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.5, -10 + i * 10), tip, tip + Vector2(-20, 14)]), FEATHER_DARK)
	# Body.
	var body := PackedVector2Array()
	for i in 24:
		var t := i * TAU / 24.0
		body.append(c + Vector2(cos(t) * r * sq.x, sin(t) * r * 0.92 * sq.y))
	draw_colored_polygon(body, FEATHER)
	var belly := PackedVector2Array()
	for i in 20:
		var t := i * TAU / 20.0
		belly.append(c + Vector2(-14 + cos(t) * r * 0.55, 16 + sin(t) * r * 0.6))
	draw_colored_polygon(belly, BELLY)
	if gulp > 0.0 and k < 0.7:
		# The egg, seen bulging down from the beak into his belly.
		var u := k / 0.7
		var eg := c + Vector2(-r + 10.0, 6.0).lerp(Vector2(-10.0, 22.0), u)
		draw_circle(eg, 22.0 * (1.0 - 0.3 * u), Color(SHELL_TINT, 0.9))
		draw_arc(eg, 22.0 * (1.0 - 0.3 * u), 0, TAU, 16, Color(INK, 0.5), 2.0, true)
	# Crest: three dino spikes.
	for i in 3:
		var base := c + Vector2(-20 + i * 24.0, -r * 0.85)
		var tip := base + Vector2(-8, -34 + i * 6.0)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-13, 6), tip, base + Vector2(13, 6)]), CREST)
	# Wing, flapping.
	var fl := sin(_flap * (14.0 if dizzy else 6.0)) * 0.35
	var wb := c + Vector2(14, 4)
	draw_colored_polygon(PackedVector2Array([wb, wb + Vector2(46, -10).rotated(fl), wb + Vector2(40, 26).rotated(fl), wb + Vector2(0, 30)]), FEATHER_DARK)
	# Eyes (big, round) and beak (wide open when throwing or swallowing).
	var shocked := gulp > 0.45
	for ex: float in [-30.0, 2.0]:
		var e := c + Vector2(ex, -18)
		var er := 23.0 if shocked else 17.0
		draw_circle(e, er, Color.WHITE)
		draw_arc(e, er, 0, TAU, 18, INK, 2.5, true)
		if shocked:
			draw_circle(e, 4.0, INK) # tiny pupils: "!!"
		elif dizzy:
			draw_arc(e, 8.0, _flap * 8.0, _flap * 8.0 + 4.5, 10, INK, 3.0, true)
		else:
			draw_circle(e + Vector2(-4, 2), 8.0, INK)
			draw_circle(e + Vector2(-7, -2), 3.0, Color.WHITE)
	var gape := 0.0
	if phase == Phase.OUT:
		for t: float in THROWS:
			gape = maxf(gape, 1.0 - absf(_phase_time - t) / 0.3)
	if phase == Phase.DIZZY and _phase_time < 0.4:
		gape = 1.0
	if gulp > 0.75:
		gape = 1.4
	var bk := c + Vector2(-r + 4, 6)
	draw_colored_polygon(PackedVector2Array([bk + Vector2(14, -16), bk + Vector2(-58, -4 - 10 * gape), bk + Vector2(10, 2)]), BEAK)
	draw_colored_polygon(PackedVector2Array([bk + Vector2(10, 2), bk + Vector2(-48, 6 + 18 * gape), bk + Vector2(14, 16)]), Color("#f0a020"))
	# Rosy cheek (puffed and red when the egg hits).
	draw_circle(c + Vector2(-34, 14), 10.0 + 8.0 * gulp, Color(1, 0.45, 0.5, 0.5 + 0.3 * gulp))
	if gulp > 0.6:
		# "BONK!": a gold burst at the beak where the egg went in.
		var at := bk + Vector2(-40, 4)
		var g2 := (gulp - 0.6) / 0.4
		var pts := PackedVector2Array()
		for i in 16:
			var rr := (48.0 if i % 2 == 0 else 22.0) * (1.6 - 0.6 * g2)
			pts.append(at + Vector2.from_angle(i * TAU / 16.0 + 0.2) * rr)
		draw_colored_polygon(pts, Color(1, 0.93, 0.35, g2))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 0.55, 0.1, g2), 3.0, true)
		# Little shock lines around his head.
		for i in 5:
			var d := Vector2.from_angle(-PI * 0.9 + i * 0.4)
			draw_line(c + d * (r + 18.0), c + d * (r + 40.0), Color(INK, g2), 4.0, true)
	if dizzy:
		for i in 3:
			var ang := _flap * 3.0 + i * TAU / 3.0
			_draw_star(c + Vector2(cos(ang) * 70.0, -r - 30.0 + sin(ang) * 16.0), 12.0)


func _draw_hits() -> void:
	# HITS eggs above the clock: one fills gold per swallowed egg.
	for i in HITS:
		var c := Vector2((i - (HITS - 1) / 2.0) * 70.0, DOOR.y - 320)
		var eg := PackedVector2Array()
		for k in 16:
			var t := k * TAU / 16.0
			eg.append(c + Vector2(cos(t) * 20.0, sin(t) * 26.0 - (4.0 if sin(t) < 0 else 0.0)))
		draw_colored_polygon(eg, GOLD if i < hits else Color(1, 1, 1, 0.3))
		draw_polyline(eg + PackedVector2Array([eg[0]]), INK, 3.0, true)


func _draw_hint(at: Vector2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 0.98, 0.9, 0.95)
	box.border_color = INK
	box.set_border_width_all(4)
	box.set_corner_radius_all(24)
	var r := Rect2(at - Vector2(90, 44), Vector2(180, 88))
	draw_style_box(box, r)
	var g := at + Vector2(-42, 0)
	if not ButtonGlyph.draw_key(self, "LB", g, 22.0, Color("#8a7cf0")):
		draw_rect(Rect2(g - Vector2(38, 18), Vector2(76, 36)), Color("#8a7cf0"))
		draw_string(ThemeDB.fallback_font, g + Vector2(-18, 10), "LB", HORIZONTAL_ALIGNMENT_CENTER, 36, 26, Color.WHITE)
	# An egg with an arrow curving back up to a beak.
	var e := at + Vector2(46, 14)
	draw_circle(e, 13.0, Color("#fff6e0"))
	draw_arc(e, 13.0, 0, TAU, 12, INK, 2.0, true)
	draw_arc(e + Vector2(0, -16), 22.0, PI * 0.6, PI * 1.6, 10, Color("#e8503f"), 4.0, true)
