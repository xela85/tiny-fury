extends "res://scripts/enemies/pterodactyl.gd"
## Krakoukass (scene: res://scenes/enemies/krakoukass.tscn): a made-up cloud
## critter, a lavender fluff-ball with a banana beak and a rainbow tail. Patrols
## like a pterodactyl, but BOUNCES on the air as if on an invisible trampoline,
## and now and then shouts "KRA-KOU-KASS!". Same altitude rule: the heroine can
## always walk under it. Stomp it to pop it in rainbow feathers.

## One bounce (bottom -> top -> bottom) takes this long.
const BOUNCE_PERIOD := 1.1
const CRY_EVERY := 4.0
const CRY_TIME := 0.7
const SOUND_RANGE := 900.0
const RAINBOW_FEATHERS: Array[Color] = [Color("#ff6b6b"), Color("#ffe14d"), Color("#6cb8ff")]

var _cry_clock := 0.0
var _crying := false


## Pure: bounce height offset at `time`: a sharp "boing" at the bottom (+A)
## and a soft top (-A), always within ±AMPLITUDE.
static func bounce_offset(time: float) -> float:
	return AMPLITUDE - 2.0 * AMPLITUDE * absf(sin(PI * time / BOUNCE_PERIOD))


func _wave(time: float) -> float:
	return bounce_offset(time)


func _feather_colors() -> Array[Color]:
	return RAINBOW_FEATHERS


func _move(delta: float) -> void:
	super(delta)
	_cry_clock += delta
	var crying := fposmod(_cry_clock, CRY_EVERY) >= CRY_EVERY - CRY_TIME
	if crying != _crying:
		_crying = crying
		_sprite.play(&"cry" if crying else &"fly")
		if crying:
			_cry()
	# Squash a little at the bottom of each bounce.
	var k := absf(sin(PI * _time / BOUNCE_PERIOD))
	_visual.scale = Vector2(1.0 + 0.12 * (1.0 - k) ** 4, 1.0 - 0.12 * (1.0 - k) ** 4)


func _cry() -> void:
	var player := find_player()
	if player == null or player.global_position.distance_to(global_position) > SOUND_RANGE:
		return
	Sfx.play("krakoukass")
	Fx.pop_text(global_position + Vector2(-30, -60), "KRA-KOU-KASS !", Color("#c9a6ff"))
