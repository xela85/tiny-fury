extends Control
## The end of the game: the heroine and the T-Rex family's doudou celebrate on
## a sunny cloud sky, confetti rains, "BRAVO !" bounces. A / Start / Space /
## Enter then goes back to the title screen (only when this screen is the
## current scene, so tests can check the `back_requested` signal).

signal back_requested

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Doudou := preload("res://scripts/fx/doudou.gd")
const Fireworks := preload("res://scripts/fx/fireworks.gd")

const TITLE_SCENE := "res://scenes/ui/title.tscn"
const MUSIC := "nuages_loop"
const SKY := preload("res://assets/sprites/tiles/nuages/painted/bg_1_sky.png")
const CLOUDS := preload("res://assets/sprites/tiles/nuages/painted/bg_2_clouds.png")
const HEROINE_FRAMES := preload("res://assets/ai/heroine/heroine_ai_frames.tres")
const OUTLINE := Color("#2b1a4a")
const WORD_COLORS: Array[Color] = [Color("#ffd93b"), Color("#ff9f1c"), Color("#ff3b5c"), Color("#ff6fd8"), Color("#8ec5ff")]
## Presses are ignored for this long (a press still held from the last level).
const INPUT_GRACE := 1.5
const CONFETTI_INTERVAL := 1.2

var is_leaving := false
var input_grace := INPUT_GRACE
var _age := 0.0
var _confetti_time := 0.0
var _firework_round := 0
var _title: Label
var _heroine: AnimatedSprite2D
var _heroine_base := Vector2.ZERO


func _ready() -> void:
	var view := get_viewport_rect().size
	for texture: Texture2D in [SKY, CLOUDS]:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.position = Vector2(0, view.y - texture.get_height())
		add_child(sprite)
	_title = _label("★ ★ ★", 230, Color("#ffd93b"), 64)
	_title.position = Vector2(0, 60)
	_title.size = Vector2(view.x, 300)
	_title.pivot_offset = _title.size / 2
	_title.scale = Vector2(0.3, 0.3)
	create_tween().tween_property(_title, "scale", Vector2.ONE, 0.7) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var sub := _label("♥", 70, Color("#ff6fd8"), 28)
	sub.position = Vector2(0, 380)
	sub.size = Vector2(view.x, 120)
	var prompt := _label("␣" if Actions.using_keyboard else "A", 56, Color("#3fbf4a"), 22)
	prompt.position = Vector2(0, view.y - 150)
	prompt.size = Vector2(view.x, 100)
	var blink := create_tween().set_loops()
	blink.tween_property(prompt, "modulate:a", 0.35, 0.7)
	blink.tween_property(prompt, "modulate:a", 1.0, 0.7)
	_heroine = AnimatedSprite2D.new()
	_heroine.sprite_frames = HEROINE_FRAMES
	_heroine.scale = Vector2(0.75, 0.75)
	_heroine.offset = Vector2(0, -261.5)
	_heroine.position = Vector2(view.x * 0.4, view.y - 170)
	_heroine.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_heroine_base = _heroine.position
	add_child(_heroine)
	_fireworks()
	_heroine.play(&"idle")
	var doudou := Doudou.new()
	doudou.position = Vector2(view.x * 0.6, view.y - 300)
	doudou.scale = Vector2(3.0, 3.0)
	add_child(doudou)
	var bounce := create_tween().set_loops()
	bounce.tween_property(doudou, "position:y", doudou.position.y - 40.0, 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bounce.tween_property(doudou, "position:y", doudou.position.y, 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null:
		if sfx.has_method(&"play_music"):
			sfx.call(&"play_music", MUSIC)
		if sfx.has_method(&"play"):
			sfx.call(&"play", "victory")
	_confetti()


func _process(delta: float) -> void:
	_age += delta
	_title.rotation = sin(_age * 2.5) * 0.04
	# The heroine hops for joy.
	_heroine.position.y = _heroine_base.y - absf(sin(_age * 4.0)) * 60.0
	_confetti_time += delta
	if _confetti_time >= CONFETTI_INTERVAL:
		_confetti_time = 0.0
		_confetti()
		_firework_round += 1
		if _firework_round % 5 == 0:
			_fireworks()


## Grand feu d'artifice au-dessus de l'écran de fin.
func _fireworks() -> void:
	var view := get_viewport_rect().size
	Fireworks.launch(self, Vector2(view.x * 0.5, view.y * 0.62), 10, view.x * 0.42, 0.3, view.y * 0.5)


## Pure: is `event` a press that leaves the ending?
static func is_continue_event(event: InputEvent) -> bool:
	if event == null or event.is_echo():
		return false
	for action in [Actions.JUMP, Actions.PAUSE, Actions.UI_ACCEPT]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _age < input_grace:
		return
	if is_continue_event(event):
		get_viewport().set_input_as_handled()
		leave()


## Back to the title screen. Only the first call does anything.
func leave() -> void:
	if is_leaving:
		return
	is_leaving = true
	back_requested.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(TITLE_SCENE)


func _confetti() -> void:
	var view := get_viewport_rect().size
	var fx := get_node_or_null(^"/root/Fx")
	if fx != null and fx.has_method(&"confetti"):
		fx.call(&"confetti", Vector2(view.x * randf_range(0.15, 0.85), view.y * 0.2), 90)


func _label(text: String, size: int, color: Color, outline: int) -> Label:
	var label := Label.new()
	var settings := LabelSettings.new()
	var font := FontVariation.new()
	font.base_font = get_theme_default_font()
	font.variation_embolden = 1.4
	settings.font = font
	settings.font_size = size
	settings.font_color = color
	settings.outline_size = outline
	settings.outline_color = OUTLINE
	label.label_settings = settings
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
