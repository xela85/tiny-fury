extends Node2D
## Clock world signature ride: a big brass gear turning with the clock's time,
## with planks at the ends of its spokes (a little Ferris wheel). The planks
## stay level and carry her up; rewinding time turns it backwards.
## The gear itself is drawn once and only rotated (no redraw).

const ClockPlatform := preload("res://scripts/level/horloge/clock_platform.gd")
const TimeRewind := preload("res://scripts/level/horloge/time_rewind.gd")
const ClockProp := preload("res://scripts/level/horloge/clock_prop.gd")

## Spoke length (px) = distance of the planks from the centre.
@export var radius := 256.0
@export var count := 4
## Seconds per turn: > 0 clockwise (left side goes up), < 0 anticlockwise.
@export var period := 12.0
@export var tiles := 3

var platforms: Array[AnimatableBody2D] = []
var _gear: Node2D
var _own_time := 0.0


func _ready() -> void:
	_gear = ClockProp.new()
	_gear.set(&"kind", "gear")
	_gear.set(&"size", radius * 0.62)
	_gear.set(&"spokes", count)
	_gear.set(&"spin", 0.0)
	# z 0: a z -1 prop hides behind the opaque painted background.
	_gear.z_index = 0
	add_child(_gear)
	for i in count:
		var p := ClockPlatform.new()
		p.name = "Plank%d" % (i + 1)
		p.mode = "orbit"
		p.radius = radius
		p.period = period
		p.phase = float(i) / count
		p.tiles = tiles
		add_child(p)
		platforms.append(p)
	_update()


func _physics_process(delta: float) -> void:
	_own_time += delta
	_update()


func _update() -> void:
	var tr := TimeRewind.find(self)
	var t: float = tr.world_time if tr != null else _own_time
	_gear.rotation = TAU * t / period
	_gear.set(&"spoke_length", radius)
