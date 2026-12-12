extends CanvasLayer
## In-game HUD: hearts, star counter and fury gauge. Icons, not words, so a
## 6-year-old can read it. Call `bind_player(player)` once the player exists.

const Player := preload("res://scripts/player/player.gd")
const FuryGauge := preload("res://scripts/ui/fury_gauge.gd")

@onready var _hearts: HBoxContainer = $Margin/Rows/Hearts
@onready var _star_count: Label = $Margin/Rows/Stars/Count
@onready var _star_icon: Control = $Margin/Rows/Stars/Icon
@onready var _bolt_icon: Control = $Margin/Rows/Fury/Icon
@onready var _gauge: FuryGauge = $Margin/Rows/Fury/Gauge

var _stars := 0
var _full := false
var _player: Player


## Connects to the player's signals and shows its current state.
func bind_player(player: Player) -> void:
	_player = player
	player.health_changed.connect(set_hearts)
	player.stars_changed.connect(set_stars)
	player.fury_changed.connect(set_fury)
	player.fury_not_ready.connect(_gauge.wobble)
	player.super_fury_started.connect(set_super.bind(true))
	player.super_fury_ended.connect(set_super.bind(false))


## The gauge follows the player's fury (meter, or draining super fury timer).
func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_gauge.ratio = _player.fury.display_ratio()


func set_hearts(current: int, max_hearts: int) -> void:
	var icons := _hearts.get_children()
	for i in icons.size():
		var icon: Control = icons[i]
		icon.visible = i < max_hearts
		icon.set(&"filled", heart_filled(i, current))


func set_stars(count: int) -> void:
	_star_count.text = str(count)
	if count != _stars:
		_star_icon.call(&"bounce")
	_stars = count


func set_fury(value: int, max_value: int) -> void:
	var was_full := _full
	_full = value >= max_value
	_gauge.full = _full
	if _full and not was_full:
		_bolt_icon.call(&"bounce")


func set_super(active: bool) -> void:
	_gauge.super_active = active
	if active:
		_gauge.full = false


func star_count_text() -> String:
	return _star_count.text


## Pure: is heart number `index` (0-based) full with `current` hearts left?
static func heart_filled(index: int, current: int) -> bool:
	return index < current
