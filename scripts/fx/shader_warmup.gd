extends Node
## Web only: compiles the effect shaders once, on the title or the map (idle moments), one per
## couple of frames, so the first time an effect shows up in a level it does not freeze the game.
## Each shader is drawn for two frames on a 4 px square that is all but invisible.

const DIR := "res://scripts/fx/"
## Shaders that appear during play (the watercolor filter is already up on the title).
const SHADERS: PackedStringArray = [
	"flash", "hue_shift", "blast_warp", "sound_waves", "jelly", "heat_haze", "spotlight", "wind",
	"bg_sway", "ground_sway", "sea", "lava", "painted_ground", "room_wall",
]

static var started := false


## Starts the warm-up once per session (nothing outside the web build).
static func start(host: Node) -> void:
	if started or not OS.has_feature("web"):
		return
	started = true
	var warm := (load("res://scripts/fx/shader_warmup.gd") as GDScript).new() as Node
	warm.name = "ShaderWarmup"
	host.add_child(warm)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for name in SHADERS:
		var path := DIR + name + ".gdshader"
		if ResourceLoader.exists(path):
			var shader := load(path) as Shader
			if shader != null:
				var rect := ColorRect.new()
				var mat := ShaderMaterial.new()
				mat.shader = shader
				rect.material = mat
				rect.size = Vector2(4, 4)
				rect.modulate = Color(1, 1, 1, 0.004)
				rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(rect)
				for i in 2:
					await get_tree().process_frame
				rect.queue_free()
	queue_free()
