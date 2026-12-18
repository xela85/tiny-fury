extends Node2D
## Sonic scream shockwave (issue #11): a small BLAST that warps the screen in
## front of her mouth (blast_warp), a bright burst, plus little musical notes
## flying out. No circles/arcs any more. Facing left mirrors it. Frees itself when done.

const DURATION := 0.45
## Arcs, launched one after the other.
const RING_COUNT := 4
const RING_DELAY := 0.06
const RING_START := 24.0
## Half opening angle of each arc (radians).
const ARC_HALF_ANGLE := 0.85
const RING_WIDTH := 14.0
const RING_COLORS: Array[Color] = [
	Color("#ff6fd8"), # pink
	Color("#ffd93b"), # yellow
	Color("#3bd1ff"), # sky blue
	Color("#7cff6f"), # green
]
const OUTLINE_COLOR := Color("#2b1a4a")
const NOTE_COUNT := 3
const NOTE_COLORS: Array[Color] = [Color("#ff6fd8"), Color("#3b8bff"), Color("#ffd93b")]

## 1 = right, -1 = left.
var facing := 1
## How far the outer arc goes (px).
var reach := 220.0
var _time := 0.0


const BlastWarp := preload("res://scripts/fx/blast_warp.gd")


func _ready() -> void:
	z_index = 40
	# Petit blast, centré un peu devant la bouche.
	var ctr := global_position + Vector2(reach * 0.25 * (1.0 if facing >= 0 else -1.0), 0.0)
	BlastWarp.launch(get_parent(), ctr, reach * 0.9, 26.0, DURATION)
	scale.x = 1.0 if facing >= 0 else -1.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
		return
	queue_redraw()


## Pure: progress (0..1) of ring `index` at `time`, or -1 if not launched yet.
static func ring_progress(time: float, index: int) -> float:
	var start := index * RING_DELAY
	if time < start:
		return -1.0
	var life := DURATION - (RING_COUNT - 1) * RING_DELAY
	return clampf((time - start) / life, 0.0, 1.0)


## Pure: radius of a ring at `progress` (eases out to `max_radius`).
static func ring_radius(progress: float, max_radius: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return lerpf(RING_START, max_radius, 1.0 - (1.0 - t) * (1.0 - t))


func _draw() -> void:
	# Soft glow at the mouth.
	var glow := clampf(1.0 - _time / (DURATION * 0.6), 0.0, 1.0)
	if glow > 0.0:
		draw_circle(Vector2.ZERO, 26.0 * (0.6 + glow * 0.4), Color(1, 1, 1, 0.55 * glow))
	# Éclat en étoile devant la bouche (pas de cercle).
	var t := clampf(_time / DURATION, 0.0, 1.0)
	for i in 5:
		var ang := lerpf(-0.7, 0.7, i / 4.0)
		var dir := Vector2(cos(ang), sin(ang))
		var tip := dir * lerpf(20.0, reach * 0.8, 1.0 - (1.0 - t) * (1.0 - t))
		var base := dir * tip.length() * 0.3
		var side := dir.orthogonal() * (9.0 * (1.0 - t) + 1.0)
		var col := RING_COLORS[i % RING_COLORS.size()]
		draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]),
			Color(col, (1.0 - t) * 0.9))
	for n in NOTE_COUNT:
		_draw_note(n)


## A little "♪" flying out along the wave, wobbling up and down.
func _draw_note(n: int) -> void:
	var t := clampf(_time / DURATION, 0.0, 1.0)
	var angle := lerpf(-0.6, 0.6, float(n) / maxf(NOTE_COUNT - 1, 1))
	var dist := lerpf(30.0, reach * 0.85, 1.0 - (1.0 - t) * (1.0 - t))
	var pos := Vector2(cos(angle), sin(angle)) * dist
	pos.y += sin(_time * 30.0 + n * 2.0) * 10.0 - t * 30.0
	var alpha := 1.0 - t * t
	var col := Color(NOTE_COLORS[n % NOTE_COLORS.size()], alpha)
	var outline := Color(OUTLINE_COLOR, alpha)
	var s := 0.8 + 0.4 * t
	# Notes stay readable when the wave is mirrored (facing left).
	draw_set_transform(pos, -0.25, Vector2(s * scale.x, s))
	var head := Vector2(0, 0)
	var stem_top := Vector2(7, -26)
	draw_line(Vector2(7, 0), stem_top, outline, 6.0)
	draw_line(stem_top, stem_top + Vector2(10, 8), outline, 6.0)
	draw_circle(head, 10.0, outline)
	draw_line(Vector2(7, 0), stem_top, col, 3.0)
	draw_line(stem_top, stem_top + Vector2(10, 8), col, 3.0)
	draw_circle(head, 7.5, col)
	draw_set_transform(Vector2.ZERO)
