extends Node2D
## Shaders of the Music world (asked by the player: "rajoute des shaders"):
## - glowing ribbons of sound and light-notes across the sky
##   (sound_waves.gdshader), in time with the music;
## - the painted backgrounds glow a little on each beat (`pulse` of
##   bg_sway.gdshader, set by level.gd on every Background layer).
## Placed in the level after `Background` (in front of the painted sky,
## behind props, enemies and the heroine). Origin = top-left of the layer.

const Beat := preload("res://scripts/level/music/beat.gd")
const Waves := preload("res://scripts/fx/sound_waves.gdshader")

@export var size := Vector2(17152, 2400)
## World y of the middle ribbon of sound.
@export var ribbon_y := 0.0

var waves: ColorRect
var _mat: ShaderMaterial
var _clock := 0.0


func _ready() -> void:
	waves = ColorRect.new()
	waves.name = "SoundWaves"
	waves.size = size
	waves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = Waves
	_mat.set_shader_parameter(&"size", size)
	_mat.set_shader_parameter(&"ribbon_y", ribbon_y)
	waves.material = _mat
	add_child(waves)


func _process(delta: float) -> void:
	_clock = Beat.follow(_clock, delta, Beat.music_position(get_tree()))
	var pulse := Beat.pulse(_clock)
	_mat.set_shader_parameter(&"origin", global_position)
	_mat.set_shader_parameter(&"clock", _clock)
	_mat.set_shader_parameter(&"beat", pulse)
	var bg := get_parent().get_node_or_null(^"Background") if get_parent() != null else null
	if bg == null:
		return
	for layer in bg.get_children():
		for sprite in layer.get_children():
			var m := (sprite as CanvasItem).material as ShaderMaterial if sprite is CanvasItem else null
			if m != null:
				m.set_shader_parameter(&"pulse", pulse)
