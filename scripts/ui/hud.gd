extends CanvasLayer
## In-game HUD: hearts, star counter and fury gauge. Icons, not words, so a
## 6-year-old can read it. Call `bind_player(player)` once the player exists.

const Fury := preload("res://scripts/player/fury.gd")

@onready var _hearts: HBoxContainer = $Margin/Rows/Hearts
@onready var _star_count: Label = $Margin/Rows/Stars/Count
@onready var _star_icon: Control = $Margin/Rows/Stars/Icon
@onready var _bolt_icon: Control = $Margin/Rows/Fury/Icon
@onready var _gauge: Control = $Margin/Rows/Fury/Gauge

var _stars := 0
var _full := false


## Connects to the player's signals and shows its current state.
func bind_player(player: Node) -> void:
	player.connect(&"health_changed", set_hearts)
	player.connect(&"stars_changed", set_stars)
	player.connect(&"fury_changed", set_fury)
	player.connect(&"super_fury_started", set_super.bind(true))
	player.connect(&"super_fury_ended", set_super.bind(false))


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
	var ratio := float(value) / maxf(float(max_value), 1.0)
	_full = value >= max_value
	_gauge.set(&"full", _full)
	if not _gauge.get(&"super_active"):
		_gauge.set(&"ratio", ratio)
	if _full:
		_bolt_icon.call(&"bounce")


func set_super(active: bool) -> void:
	_gauge.set(&"super_active", active)
	if active:
		_gauge.set(&"full", false)
		_gauge.set(&"ratio", 1.0)
		var tween := create_tween()
		tween.tween_property(_gauge, "ratio", 0.0, Fury.SUPER_TIME)
		set_meta(&"super_tween", tween)
	else:
		if has_meta(&"super_tween"):
			var t: Tween = get_meta(&"super_tween")
			if t != null and t.is_valid():
				t.kill()
		_gauge.set(&"ratio", 0.0)


func star_count_text() -> String:
	return _star_count.text


## Pure: is heart number `index` (0-based) full with `current` hearts left?
static func heart_filled(index: int, current: int) -> bool:
	return index < current
