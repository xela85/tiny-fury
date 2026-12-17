extends CanvasLayer
## Boss fight mood: the stage dims and a soft spotlight follows the boss (a smaller one
## follows the heroine so she never gets lost). Alpha overlay only, see spotlight.gdshader.
## Layer 5: above the world, below the watercolor filter (9) and the HUD (10).
## Added by boss_arena.gd when the fight starts, faded out when the boss is calmed.

const Shader_ := preload("res://scripts/fx/spotlight.gdshader")
const FADE_IN := 1.2
const FADE_OUT := 1.0
## The boss is lit around his middle, not his feet (px above his origin).
const BOSS_LIFT := 140.0
const HERO_LIFT := 70.0
## A bit of life: the beam breathes (fraction of the radius).
const SHIMMER := 0.025

var boss: Node2D
var player: Node2D
var _rect: ColorRect
var _mat: ShaderMaterial
var _clock := 0.0
var _tween: Tween


## Pure: the beam breathes slowly and never stops (fraction of the radius, +-SHIMMER).
static func shimmer(t: float) -> float:
	return SHIMMER * (0.6 * sin(t * 2.3) + 0.4 * sin(t * 5.1 + 1.3))


## Pure: how bright the beam is `dist` px (scaled by `radius`) from its centre: 1 in the
## middle, 0 at the rim, smooth (no hard edge).
static func light_at(dist: float, radius: float) -> float:
	var x := clampf(dist / maxf(radius, 1.0), 0.0, 1.0)
	var s := clampf((x - 0.15) / 0.85, 0.0, 1.0)
	return 1.0 - s * s * (3.0 - 2.0 * s)


func _init() -> void:
	layer = 5
	name = "BossSpotlight"


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = Shader_
	_mat.set_shader_parameter(&"amount", 0.0)
	_rect.material = _mat
	add_child(_rect)
	_follow()


func fade(to: float, time: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: _mat.set_shader_parameter(&"amount", v),
			float(_mat.get_shader_parameter(&"amount")), to, time)


func light_up() -> void:
	fade(1.0, FADE_IN)


func light_down() -> void:
	boss = null
	fade(0.0, FADE_OUT)
	_tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_clock += delta
	_follow()


func _follow() -> void:
	if _mat == null:
		return
	var xf := get_viewport().get_canvas_transform()
	var scale := xf.x.length()
	# The overlay is in viewport pixels (FRAGCOORD): scale with the window.
	var win := get_viewport().get_visible_rect().size
	var k := win.y / 1080.0
	if is_instance_valid(boss):
		var p := xf * (boss.global_position + Vector2(0, -BOSS_LIFT))
		_mat.set_shader_parameter(&"boss_pos", p)
		_mat.set_shader_parameter(&"boss_radius", Vector2(620, 560) * k * scale)
	if is_instance_valid(player):
		_mat.set_shader_parameter(&"hero_pos", xf * (player.global_position + Vector2(0, -HERO_LIFT)))
		_mat.set_shader_parameter(&"hero_radius", Vector2(300, 300) * k * scale)
	_mat.set_shader_parameter(&"shimmer", shimmer(_clock))
