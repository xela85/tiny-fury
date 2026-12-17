extends Node2D
## Clock world: a big pendulum (origin = its pivot) with a plank under its
## brass bob. It swings with the clock's time, backwards when she rewinds.

const ClockPlatform := preload("res://scripts/level/horloge/clock_platform.gd")
const Cull := preload("res://scripts/fx/cull.gd")

const BOB_TEX := preload("res://assets/sprites/tiles/horloge/painted/bob.png")

@export var length := 320.0
@export var period := 3.2
@export var amplitude := 0.6
@export var phase := 0.0
@export var tiles := 3

const ROD := Color("#8a6a3a")
const BRASS := Color("#e2b85a")
const INK := Color("#3a2414")

var platform: AnimatableBody2D


func _ready() -> void:
	platform = ClockPlatform.new()
	platform.name = "Plank"
	platform.mode = "swing"
	platform.radius = length
	platform.period = period
	platform.amplitude = amplitude
	platform.phase = phase
	platform.tiles = tiles
	add_child(platform)


func _process(_delta: float) -> void:
	if Cull.on_screen(self, length + 200.0):
		queue_redraw()


func _draw() -> void:
	var end := platform.position if platform != null else Vector2(0, length)
	var dir := end.normalized()
	var side := dir.orthogonal() * 7.0
	draw_colored_polygon(PackedVector2Array([side, -side, end - dir * 40.0 - side, end - dir * 40.0 + side]), ROD)
	draw_line(side, end - dir * 40.0 + side, INK, 2.0, true)
	draw_line(-side, end - dir * 40.0 - side, INK, 2.0, true)
	# The brass bob, just above the plank.
	var bob := end - dir * 40.0
	draw_texture_rect(BOB_TEX, Rect2(bob - Vector2(36, 36), Vector2(72, 72)), false)
	draw_circle(Vector2.ZERO, 14.0, INK)
	draw_circle(Vector2.ZERO, 10.0, BRASS)
