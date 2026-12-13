extends Node2D
## The tide, world 4's signature mechanic (docs/LEVEL_DESIGN.md). The sea
## slowly rises and falls: a long rest at low tide (sand bars and caves are
## dry), a smooth rise, a long rest at high tide (buoys float up to the sand),
## a smooth fall. The node's y IS the water line: its children (the sea
## pictures, the spray) ride along. Tide shells (tide_shell.gd) glow
## `WARNING` seconds before the water starts to move.
## Falling into the water is a friendly "plouf": a splash, and she comes back
## at her last flag without losing anything (Player.fall_out()).

## The water started to move (true = rising).
signal turned(rising: bool)

## Water line (px) at low and high tide. High is smaller (higher on screen).
@export var low_y := 944.0
@export var high_y := 688.0
## Seconds for a full low -> high -> low cycle, and for each rest at the top
## and the bottom (the rest of the half-cycle is the smooth move).
@export var period := 10.0
@export var plateau := 3.0

## A tide shell lights up this long before the water moves (s).
const WARNING := 2.0
## Feet this far under the water line = plouf (a little paddling is allowed).
const PLOUF_DEPTH := 36.0
const SPLASH_COLOR := Color("#bdf3ff")

var time := 0.0
var _was_moving := false


## Pure: 0 at low tide, 1 at high tide, smooth in between.
static func level_at(t: float, per: float, plat: float) -> float:
	var half := per / 2.0
	var move := maxf(half - plat, 0.001)
	var u := fposmod(t, per)
	if u < plat:
		return 0.0
	if u < half:
		return smoothstep(0.0, 1.0, (u - plat) / move)
	if u < half + plat:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (u - half - plat) / move)


## Pure: the water line (px) at `t` seconds.
static func water_y_at(t: float, low: float, high: float, per: float, plat: float) -> float:
	return lerpf(low, high, level_at(t, per, plat))


## Pure: seconds until the water starts moving again (0 while it moves).
static func seconds_to_turn(t: float, per: float, plat: float) -> float:
	var half := per / 2.0
	var u := fposmod(t, per)
	if u < plat:
		return plat - u
	if u < half:
		return 0.0
	if u < half + plat:
		return half + plat - u
	return 0.0


## Pure: will the next move be a rise? (true during the low rest)
static func next_is_rise(t: float, per: float, plat: float) -> bool:
	var u := fposmod(t, per)
	return u < plat or u >= per / 2.0 + plat


## Pure: should the tide shells glow now?
static func is_warning(t: float, per: float, plat: float) -> bool:
	var s := seconds_to_turn(t, per, plat)
	return s > 0.0 and s <= WARNING


## Pure: feet at `feet_y` under the water line `water` = plouf.
static func is_plouf(feet_y: float, water: float) -> bool:
	return feet_y > water + PLOUF_DEPTH


func _ready() -> void:
	add_to_group(&"tide")
	position.y = water_y()


func water_y() -> float:
	return water_y_at(time, low_y, high_y, period, plateau)


func warning() -> bool:
	return is_warning(time, period, plateau)


func rising_next() -> bool:
	return next_is_rise(time, period, plateau)


func _physics_process(delta: float) -> void:
	time += delta
	position.y = water_y()
	var moving := seconds_to_turn(time, period, plateau) == 0.0
	if moving and not _was_moving:
		turned.emit(level_at(time, period, plateau) < 0.5)
	_was_moving = moving
	var player := get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	if player == null or not player.has_method(&"fall_out"):
		return
	if player.call(&"is_respawning"):
		return
	var half_height: float = player.get(&"SIZE").y / 2.0 if player.get(&"SIZE") != null else 60.0
	var feet := player.global_position.y + half_height
	if is_plouf(feet, global_position.y):
		_plouf(Vector2(player.global_position.x, global_position.y))
		player.call(&"fall_out")


## A big friendly splash (the "splash" sound plays on Player.fell).
func _plouf(at: Vector2) -> void:
	Fx.sparkle(at, SPLASH_COLOR, 40)
	Fx.pop_text(at + Vector2(0, -80), "Plouf !", Color("#3fb6d8"))
	Fx.shake(3.0, 0.15)
