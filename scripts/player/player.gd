extends CharacterBody2D
## The heroine (scene: res://scenes/player/player.tscn). Sprites come from
## heroine_frames.tres; squash & stretch is tweened on the `Visual` pivot node
## (at her feet), never on the body itself. Movement is deliberately forgiving for a 6-year-old: coyote time,
## jump buffering and variable jump height.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Health := preload("res://scripts/player/health.gd")
const Fury := preload("res://scripts/player/fury.gd")
const FuryAura := preload("res://scripts/fx/fury_aura.gd")
const Scream := preload("res://scripts/player/scream.gd")
const ScreamWave := preload("res://scripts/fx/scream_wave.gd")
const Shockwave := preload("res://scripts/fx/shockwave.gd")
const Fireworks := preload("res://scripts/fx/fireworks.gd")
const Pony := preload("res://scripts/player/pony.gd")

## Hearts changed (hit or refill). Hook for the HUD.
signal health_changed(current: int, max_hearts: int)
## Hearts reached 0. Never a game over: `respawned` follows shortly.
signal died
## Back at `respawn_point` with full hearts (after dying or falling).
signal respawned
## Fell out of the level (pit, lava). Hook for the "bloup" sound.
signal fell
## Left the ground with a jump. Hook for sounds / FX.
signal jumped
## Touched the ground after a real fall (`fall_speed` > LAND_MIN_SPEED px/s at
## impact, so tiny drops stay quiet). Hook for sounds / FX.
signal landed(fall_speed: float)
## A hit landed (heart lost). Hook for sounds / FX.
signal hurt
## Fury meter changed (0..max_value). Hook for the HUD gauge.
signal fury_changed(value: int, max_value: int)
## The fury meter just became full ("press POWER!"). Hook for sounds / FX.
signal fury_full
## RAGE (B) pressed with a non-full meter: the HUD gauge wobbles.
signal fury_not_ready
## Super fury started / ended (full meter + POWER).
signal super_fury_started
signal super_fury_ended
## Sonic scream (POWER with a non-full meter). Hook for sounds / FX.
signal screamed
## Star count changed. Hook for the HUD counter.
signal stars_changed(count: int)
## A star reward was just won (id from GameProgress.REWARDS).
signal reward_won(id: String)
## An enemy was popped by the heroine (enemies call `on_enemy_popped`).
signal enemy_popped(at: Vector2)

## Collision box (must match the CollisionShape2D in player.tscn). Origin is
## its centre; the sprite's feet sit on its bottom edge.
const SIZE := Vector2(56, 120)
const RUN_SPEED := 420.0
const ACCEL := 3000.0
const FRICTION := 2600.0
## On ice (tile custom data "slippery") she speeds up and stops more slowly.
const ICE_ACCEL_SCALE := 0.4
const ICE_FRICTION_SCALE := 0.1
const GRAVITY := 2200.0
const MAX_FALL_SPEED := 1400.0
const JUMP_VELOCITY := -980.0
const JUMP_CUT := 0.5
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.15
## Landing faster than this (a "big fall", e.g. from a high platform) shakes
## the screen a little. A normal jump on flat ground lands at ~980 px/s.
const BIG_LANDING_SPEED := 1100.0
const BIG_LANDING_SHAKE := 4.0
const BIG_LANDING_SHAKE_TIME := 0.2
## Getting hit: pushed away from the hazard, input ignored for a moment.
const KNOCKBACK_SPEED := 300.0
const KNOCKBACK_LIFT := -420.0
const KNOCKBACK_TIME := 0.25
## Ground is looked for this far behind her before a knockback (px): a hit
## must never push her into a pit (she just hops in place instead).
const KNOCKBACK_SAFE_DISTANCE := 140.0
const KNOCKBACK_GROUND_PROBE := 260.0
const HIT_SHAKE := 6.0
const HIT_SHAKE_TIME := 0.2
const BLINK_ALPHA := 0.3
## Delay before reappearing after 0 hearts or a fall.
const RESPAWN_DELAY := 0.5
## Animation: below this horizontal speed (px/s) on the floor she is idle.
const RUN_ANIM_MIN_SPEED := 30.0
## The "hurt" pose is held a little longer than the knockback itself.
const HURT_ANIM_TIME := 0.4
## Squash & stretch (scale of the Visual pivot), then springs back to 1.
const JUMP_STRETCH := Vector2(0.8, 1.2)
const LAND_SQUASH := Vector2(1.3, 0.7)
const SQUASH_IN_TIME := 0.05
const SQUASH_OUT_TIME := 0.2
## Landings slower than this (tiny drops, steps) get no squash and no `landed`.
const LAND_MIN_SPEED := 200.0
## The "power" pose is held this long when the super fury starts.
const POWER_POSE_TIME := 0.45
## Super fury aura: ellipse radius and centre (relative to the body centre).
const AURA_RADIUS := Vector2(80, 100)
const AURA_OFFSET := Vector2(0, -12)
## Where the won hat sits (on her head, in Visual space).
const HAT_OFFSET := Vector2(0, -102)
const CAPE_OFFSET := Vector2(-4, -64)
## Bounce after stomping an enemy (higher while jump is held).
const STOMP_BOUNCE_VELOCITY := -750.0
const STOMP_BOUNCE_HELD_VELOCITY := -1000.0
## Sonic scream: "power" pose, shake, and where the wave leaves her (mouth).
const SCREAM_POSE_TIME := 0.3
const SCREAM_SHAKE := 6.0
const SCREAM_SHAKE_TIME := 0.15
const SCREAM_MOUTH := Vector2(24, -34)
## On her pony (Pony world, Level.pony): faster, jumps higher and longer, a
## bigger body (the pony's) with the hooves where her feet were.
const RIDE_SPEED_SCALE := 1.35
const RIDE_JUMP_VELOCITY := -1060.0
const RIDE_SIZE := Vector2(110, 170)
## Her picture goes up so her hips sit on the saddle.
const RIDE_LIFT := -48.0

var facing := 1
## Rising from launch(): the jump cut is off until she comes down.
var launched := false
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _dust: CPUParticles2D
var health := Health.new()
## Where she reappears. Checkpoints update it; defaults to the spawn position.
var respawn_point := Vector2.ZERO
var _respawn_point_set := false
var _knockback_timer := 0.0
var _respawn_timer := 0.0
var _respawning := false
var fury := Fury.new()
var stars := 0
var hat: Node2D
var cape: HeroCape
var wings: HeroWings
var _boot_sparks: CPUParticles2D
## Rewards: total stars = `reward_other` (banked in other levels) + the best of
## `reward_best` (banked here before) and the stars of this run.
var reward_other := 0
var reward_best := 0
var _rewards_given := {}
var _aura: FuryAura
var _hurt_timer := 0.0
## True while the "power" pose is shown (see POWER_POSE_TIME).
var powering := false
var _power_timer := 0.0
var _squash_tween: Tween
var scream := Scream.new()
var _scream_origin := Vector2.ZERO
var _scream_facing := 1
## Enemies already hit by the current scream (each is hit once).
var _scream_hits: Array[Node] = []
## False while a cutscene plays (e.g. the finish flag party): move and jump
## inputs are ignored, she slows to a stop but gravity still applies.
var controls_enabled := true
## Set by a swinging vine (scripts/level/vine.gd) while she hangs from it: the
## vine moves her and her own movement is skipped until it lets her go.
var hanging_on: Node2D = null

@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D
## On skis (banquise sled race, set by sled_track.gd): she glides, never walks.
var skiing := false
## Her pony when she rides one (mount_pony()), else null.
var pony: Node2D = null
## Clock world: time is rewinding (scripts/level/horloge/time_rewind.gd moves
## her along her past; her own physics waits).
var rewinding := false
@onready var _rig: HeroineRig = $Visual/Rig


func _ready() -> void:
	add_to_group(&"player")
	_dust = _make_dust()
	add_child(_dust)
	# Outside Visual (squash must not distort it) and first child, so it is
	# drawn behind the sprite.
	_aura = FuryAura.new()
	_aura.name = "FuryAura"
	_aura.radius = AURA_RADIUS
	_aura.position = AURA_OFFSET
	add_child(_aura)
	move_child(_aura, 0)
	if not _respawn_point_set:
		respawn_point = global_position
		_respawn_point_set = true
	health_changed.emit.call_deferred(health.current, health.max_hearts)
	fury_changed.emit.call_deferred(fury.value, Fury.MAX)
	stars_changed.emit.call_deferred(stars)
	# Rewards won in earlier levels (or games) are simply worn again.
	reward_other = GameProgress.total_stars()
	apply_rewards(false)
	_add_trail(GameProgress.chosen_trail())


func set_respawn_point(point: Vector2) -> void:
	respawn_point = point
	_respawn_point_set = true


func _physics_process(delta: float) -> void:
	if rewinding:
		_update_sprite()
		return
	if _respawning:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			respawn()
		return
	health.tick(delta)
	modulate.a = 1.0 if Health.blink_visible(health.invincible_left) else BLINK_ALPHA
	_knockback_timer -= delta
	_hurt_timer -= delta
	_update_fury(delta)
	if is_instance_valid(hanging_on):
		_coyote_timer = 0.0
		_update_sprite()
		return
	hanging_on = null

	var dir := Input.get_axis(Actions.MOVE_LEFT, Actions.MOVE_RIGHT) if controls_enabled else 0.0
	if _knockback_timer <= 0.0:
		velocity.x = step_horizontal(velocity.x, dir, delta, fury.speed_multiplier() * speed_scale_for(pony != null),
				is_on_floor() and _standing_on_ice())

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer -= delta
		velocity.y = apply_gravity(velocity.y, delta)

	if controls_enabled and Input.is_action_just_pressed(Actions.JUMP):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer -= delta

	if can_jump(is_on_floor(), _coyote_timer, _jump_buffer_timer) and not launched:
		velocity.y = jump_velocity_for(pony != null)
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_puff()
		_squash(JUMP_STRETCH)
		jumped.emit()

	if Input.is_action_just_released(Actions.JUMP) and velocity.y < 0.0 and not launched:
		velocity.y *= JUMP_CUT

	var was_on_floor := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if launched and velocity.y >= 0.0:
		launched = false
	if not was_on_floor and is_on_floor() and is_real_landing(fall_speed):
		_puff()
		_squash(LAND_SQUASH)
		landed.emit(fall_speed)
		if is_big_landing(fall_speed):
			Fx.shake(BIG_LANDING_SHAKE, BIG_LANDING_SHAKE_TIME)

	if dir != 0.0 and int(signf(dir)) != facing:
		facing = int(signf(dir))
	_update_sprite()


## Hurts the heroine (1 heart) from a hazard/enemy at `from_position`.
## Ignored while invincible or respawning. Returns true if the hit landed.
func take_hit(from_position: Vector2, amount := 1) -> bool:
	if hanging_on != null and hanging_on.is_in_group(&"cannons"):
		return false # inside a circus cannon or flying from it: untouchable
	if _respawning or is_super_furious() or not health.hit(amount):
		return false
	health_changed.emit(health.current, health.max_hearts)
	add_fury(Fury.GAIN_HIT)
	_hurt_timer = HURT_ANIM_TIME
	hurt.emit()
	Fx.flash(_rig)
	Fx.shake(HIT_SHAKE, HIT_SHAKE_TIME)
	if health.is_dead():
		_die()
	else:
		var push := knockback_velocity(from_position, global_position)
		velocity = safe_knockback(push, _has_ground_at(signf(push.x) * KNOCKBACK_SAFE_DISTANCE))
		_knockback_timer = KNOCKBACK_TIME
	return true


# --- Fury, stars (issue #10) --------------------------------------------------

## True during the 6 s super fury: invincible, faster, and every enemy or
## hazard she touches should pop. Enemies check this on contact.
func is_super_furious() -> bool:
	return fury.is_super()


## Adds fury (bolts +20, popped enemy +10, hit +15). Ignored in super fury.
func add_fury(amount: int) -> void:
	var was_full := fury.is_full()
	if fury.add(amount) != 0:
		fury_changed.emit(fury.value, Fury.MAX)
		if not was_full and fury.is_full():
			fury_full.emit()


## Enemies call this when the heroine pops them: +10 fury and a juice hook.
func on_enemy_popped(at: Vector2) -> void:
	add_fury(Fury.GAIN_ENEMY_POPPED)
	enemy_popped.emit(at)


## An enemy was stomped: bounce up (higher if jump is held).
func stomp_bounce(hold_jump: bool) -> void:
	velocity.y = stomp_bounce_velocity(hold_jump)
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_squash(JUMP_STRETCH)
	_puff()


## Thrown up by the level (a drum of the Music world): releasing the jump
## button does not cut this rise, so a child never loses the big bounce.
func launch(vertical_speed: float) -> void:
	stomp_bounce(true)
	velocity.y = vertical_speed
	launched = true


## She gets on her pony (Pony world): it gallops under her for the whole
## level. Her body becomes the pony's (hooves where her feet were).
func mount_pony() -> void:
	if pony != null:
		return
	pony = Pony.new()
	pony.name = "Pony"
	pony.rider = self
	_visual.add_child(pony)
	_visual.move_child(pony, 0)
	if _rig != null:
		_rig.lift = RIDE_LIFT
		_rig.riding = true
	var body := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if body != null:
		var shape := RectangleShape2D.new()
		shape.size = RIDE_SIZE
		body.shape = shape
		body.position.y = SIZE.y / 2.0 - RIDE_SIZE.y / 2.0
	_sfx_play("neigh")


func is_riding() -> bool:
	return pony != null


## Pure: run speed multiplier, on her pony or on foot.
static func speed_scale_for(riding: bool) -> float:
	return RIDE_SPEED_SCALE if riding else 1.0


## Pure: take-off speed of a jump, on her pony or on foot.
static func jump_velocity_for(riding: bool) -> float:
	return RIDE_JUMP_VELOCITY if riding else JUMP_VELOCITY


func _sfx_play(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)


## Pure: vertical speed of the stomp bounce.
static func stomp_bounce_velocity(hold_jump: bool) -> float:
	return STOMP_BOUNCE_HELD_VELOCITY if hold_jump else STOMP_BOUNCE_VELOCITY


func add_star(amount := 1) -> void:
	stars += amount
	stars_changed.emit(stars)
	apply_rewards(true)


## Total stars counting for the rewards (see `reward_other`).
func reward_total() -> int:
	return reward_other + maxi(reward_best, stars)


## Gives every reward the star total allows and not yet given. With `party`,
## each new one gets confetti and a pop-up. Called again when the level sets
## `reward_other` / `reward_best`.
func apply_rewards(party: bool) -> void:
	for reward in GameProgress.rewards_for(reward_total()):
		var id: String = reward["id"]
		if _rewards_given.has(id):
			continue
		_rewards_given[id] = true
		match id:
			"hat":
				if hat == null:
					hat = StarHat.new()
					_wear_on_head(hat)
			"cape":
				cape = HeroCape.new()
				_wear(cape, CAPE_OFFSET, -1)
			"scream":
				scream.range_mult = GameProgress.SCREAM_RANGE_MULTIPLIER
			"fury":
				fury.gain_mult = GameProgress.FURY_GAIN_MULTIPLIER
			"wings":
				wings = HeroWings.new()
				_wear(wings, Vector2(-8, -66), -1)
			"aura":
				_add_aura()
			"boots":
				_add_boot_sparks()
			"halo":
				_wear_on_head(HeroHalo.new())
			"crown":
				if hat != null:
					hat.queue_free()
				hat = HeroCrown.new()
				_wear_on_head(hat)
		if party:
			_reward_party(reward)


## Twinkles drifting up around her (reward "aura").
func _add_aura() -> void:
	var p := CPUParticles2D.new()
	p.name = "Aura"
	p.amount = 18
	p.lifetime = 1.2
	p.local_coords = true
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 55.0
	p.direction = Vector2(0, -1)
	p.spread = 30.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 30.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.color = Color("#fff3a0")
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.position = Vector2(0, -50)
	p.z_index = 2
	add_child(p)


## Sparks at her feet while she runs on the ground (reward "boots").
func _add_boot_sparks() -> void:
	var p := CPUParticles2D.new()
	p.name = "BootSparks"
	p.amount = 14
	p.lifetime = 0.4
	p.local_coords = false
	p.emitting = false
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, 400)
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 180.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color("#ffd93b")
	p.position = Vector2(0, 36)
	add_child(p)
	_boot_sparks = p


## Sparkles left behind her while she moves (the trail chosen on the map).
func _add_trail(id: String) -> void:
	if id == "" or not GameProgress.TRAILS.has(id):
		return
	var colors: Array = GameProgress.TRAILS[id]
	var p := CPUParticles2D.new()
	p.name = "Trail"
	p.amount = 24
	p.lifetime = 0.7
	p.local_coords = false
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 7.0
	p.scale_amount_max = 14.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray(colors)
	ramp.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return i / float(maxi(colors.size() - 1, 1))))
	p.color_initial_ramp = ramp
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.position = Vector2(0, 30)
	p.z_index = -1
	add_child(p)


func _wear(item: Node2D, offset: Vector2, z: int) -> void:
	item.name = item.get_class() if item.get_script() == null else String(item.get_script().get_global_name())
	item.position = offset
	item.z_index = z
	_visual.add_child(item)


## Hats and crowns sit on her head and follow it in every pose.
func _wear_on_head(item: Node2D) -> void:
	_wear(item, HAT_OFFSET, 1)
	if _rig != null and _rig.hat_anchor != null:
		item.reparent(_rig.hat_anchor, false)
		item.position = Vector2.ZERO


func _reward_party(reward: Dictionary) -> void:
	if hat != null and reward["id"] in ["hat", "crown"]:
		hat.scale = Vector2(0.2, 0.2)
		create_tween().tween_property(hat, "scale", Vector2.ONE, 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.confetti(global_position + HAT_OFFSET)
	# Récompense : pluie de feux d'artifice au-dessus d'elle + onde de choc dorée.
	Fireworks.launch(get_parent(), global_position + Vector2(0, -80), 5, 420.0, 0.2, 420.0)
	Shockwave.launch(get_parent(), global_position + AURA_OFFSET, false)
	Fx.shake(8.0, 0.3)
	Fx.pop_text(global_position + Vector2(0, -150), "★ %s ! ★" % reward["name"])
	Sfx.play("victory", 0.0)
	reward_won.emit(String(reward["id"]))


## Full meter: starts the super fury. Returns true if it started.
func start_super_fury() -> bool:
	if _respawning or not fury.activate():
		return false
	fury_changed.emit(fury.value, Fury.MAX)
	_aura.set_active(true)
	powering = true
	_power_timer = POWER_POSE_TIME
	Fx.shake(22.0, 0.5)
	Fx.confetti(global_position, 80)
	Shockwave.launch(get_parent(), global_position + AURA_OFFSET)
	super_fury_started.emit()
	return true


func _update_fury(delta: float) -> void:
	if controls_enabled and Input.is_action_just_pressed(Actions.RAGE):
		if fury.can_activate():
			start_super_fury()
		else:
			fury_not_ready.emit()
	if controls_enabled and Input.is_action_just_pressed(Actions.POWER):
		start_scream()
	_update_scream(delta)
	if powering:
		_power_timer -= delta
		if _power_timer <= 0.0:
			powering = false
	if fury.tick(delta):
		_aura.set_active(false)
		super_fury_ended.emit()


# --- Sonic scream (issue #11) -----------------------------------------------

## POWER with a non-full meter: a shockwave in front of her that pushes and
## pops every enemy it reaches. Returns false while on cooldown.
func start_scream() -> bool:
	if _respawning or not scream.start():
		return false
	_scream_facing = facing
	_scream_origin = global_position
	_scream_hits.clear()
	powering = true
	_power_timer = maxf(_power_timer, SCREAM_POSE_TIME)
	var mouth := global_position + Vector2(SCREAM_MOUTH.x * facing, SCREAM_MOUTH.y)
	var wave := ScreamWave.new()
	wave.name = "ScreamWave"
	wave.facing = facing
	wave.reach = Scream.RANGE * scream.range_mult
	var parent := get_parent() if get_parent() != null else self
	parent.add_child(wave)
	wave.global_position = mouth
	Fx.shake(SCREAM_SHAKE, SCREAM_SHAKE_TIME)
	Fx.pop_text(global_position + Vector2(0, -SIZE.y), "AAAH !", Color("#ff6fd8"))
	screamed.emit()
	_hit_with_scream()
	return true


func _update_scream(delta: float) -> void:
	scream.tick(delta)
	_hit_with_scream()


## Every enemy (group "enemies") inside the wave is pushed back, then popped.
func _hit_with_scream() -> void:
	if not scream.is_active() or not is_inside_tree():
		return
	var reach := scream.reach()
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not (enemy is Node2D) or _scream_hits.has(enemy):
			continue
		if enemy.has_method(&"is_alive") and not enemy.call(&"is_alive"):
			continue
		if not Scream.in_wave(_scream_origin, _scream_facing, (enemy as Node2D).global_position, reach):
			continue
		_scream_hits.append(enemy)
		if enemy.has_method(&"push"):
			enemy.call(&"push", global_position, Scream.PUSH_STRENGTH)
		if enemy.has_method(&"pop"):
			enemy.call(&"pop", global_position)


## Fell out of the level: reappear at `respawn_point` after a short delay.
## Costs no heart.
func fall_out() -> void:
	if _respawning:
		return
	fell.emit()
	_start_respawn()


func is_respawning() -> bool:
	return _respawning


## Back at `respawn_point` with full hearts and a short grace period.
func respawn() -> void:
	_respawning = false
	_respawn_timer = 0.0
	_knockback_timer = 0.0
	_hurt_timer = 0.0
	_power_timer = 0.0
	powering = false
	scream.reset()
	global_position = respawn_point
	velocity = Vector2.ZERO
	visible = true
	health.refill(Health.INVINCIBILITY_TIME)
	reset_physics_interpolation()
	health_changed.emit(health.current, health.max_hearts)
	respawned.emit()
	_puff()
	_squash(LAND_SQUASH)
	_update_sprite()


func _die() -> void:
	# A little "angry cloud" puff, never anything scary.
	Fx.confetti(global_position, 30)
	Fx.pop_text(global_position + Vector2(0, -SIZE.y), "Grrr !", Color("#ff6f3b"))
	died.emit()
	_start_respawn()


func _start_respawn() -> void:
	_respawning = true
	hanging_on = null
	_respawn_timer = RESPAWN_DELAY
	velocity = Vector2.ZERO
	visible = false


## Pure: no sideways push when there is no ground behind her (pit, lava).
static func safe_knockback(push: Vector2, ground_behind: bool) -> Vector2:
	return push if ground_behind else Vector2(0.0, push.y)


## Is there something to stand on below the point `offset_x` px beside her?
func _has_ground_at(offset_x: float) -> bool:
	if not is_inside_tree():
		return true
	var from := global_position + Vector2(offset_x, 0.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, KNOCKBACK_GROUND_PROBE), collision_mask, [get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Pure: pushed away horizontally from the source, with a small hop.
static func knockback_velocity(from_position: Vector2, player_position: Vector2) -> Vector2:
	var side := signf(player_position.x - from_position.x)
	if side == 0.0:
		side = -1.0
	return Vector2(side * KNOCKBACK_SPEED, KNOCKBACK_LIFT)


## Pure movement helpers: keep them static so they can be unit-tested.
static func step_horizontal(vx: float, dir: float, delta: float, speed_scale := 1.0, on_ice := false) -> float:
	var accel := ACCEL * (ICE_ACCEL_SCALE if on_ice else 1.0)
	var friction := FRICTION * (ICE_FRICTION_SCALE if on_ice else 1.0)
	if dir != 0.0:
		return move_toward(vx, dir * RUN_SPEED * speed_scale, accel * delta)
	return move_toward(vx, 0.0, friction * delta)


## True when the floor she stood on at the last move is a "slippery" tile.
func _standing_on_ice() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var layer := hit.get_collider() as TileMapLayer
		if layer == null or hit.get_normal().y > -0.7 or layer.tile_set.get_custom_data_layer_by_name("slippery") < 0:
			continue
		var data := layer.get_cell_tile_data(layer.get_coords_for_body_rid(hit.get_collider_rid()))
		if data != null and data.get_custom_data("slippery"):
			return true
	return false


static func apply_gravity(vy: float, delta: float) -> float:
	return minf(vy + GRAVITY * delta, MAX_FALL_SPEED)


## Pure: is this landing worth a squash, dust and the `landed` signal?
static func is_real_landing(fall_speed: float) -> bool:
	return fall_speed > LAND_MIN_SPEED


static func is_big_landing(fall_speed: float) -> bool:
	return fall_speed >= BIG_LANDING_SPEED


static func can_jump(on_floor: bool, coyote_timer: float, jump_buffer_timer: float) -> bool:
	return jump_buffer_timer > 0.0 and (on_floor or coyote_timer > 0.0)


## Pure: which heroine animation to show. Hurt wins over everything, then a
## power, then airborne (rising = jump, else fall), then run/idle on the floor.
static func animation_for(on_floor: bool, vel: Vector2, is_hurt: bool, is_powering := false) -> StringName:
	if is_hurt:
		return &"hurt"
	if is_powering:
		return &"power"
	if not on_floor:
		return &"jump" if vel.y < 0.0 else &"fall"
	if absf(vel.x) >= RUN_ANIM_MIN_SPEED:
		return &"run"
	return &"idle"


func _update_sprite() -> void:
	_sprite.flip_h = facing < 0
	if cape != null:
		cape.scale.x = float(facing)
		cape.position.x = CAPE_OFFSET.x * facing
		cape.position.y = CAPE_OFFSET.y + (RIDE_LIFT if pony != null else 0.0)
		cape.speed_ratio = clampf(absf(velocity.x) / RUN_SPEED, 0.0, 1.0)
	if wings != null:
		wings.scale.x = float(facing)
		wings.position.x = -8.0 * facing
		wings.airborne = not is_on_floor()
	if _boot_sparks != null:
		_boot_sparks.emitting = is_on_floor() and absf(velocity.x) > RUN_SPEED * 0.5
	var anim := animation_for(is_on_floor(), velocity, _hurt_timer > 0.0, powering)
	if skiing and anim == &"idle":
		anim = &"run" # on skis she always faces the slope, never stands front-on
	if pony != null:
		pony.scale.x = float(facing)
	if _rig != null:
		_rig.skiing = skiing
	if _sprite.animation != anim:
		_sprite.play(anim)


## Snaps the Visual pivot to `target` scale, then springs back to normal.
func _squash(target: Vector2) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", target, SQUASH_IN_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_visual, "scale", Vector2.ONE, SQUASH_OUT_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _puff() -> void:
	_dust.restart()
	_dust.emitting = true


func _make_dust() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 16
	p.lifetime = 0.4
	p.explosiveness = 1.0
	p.position = Vector2(0, SIZE.y / 2)
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0, 400)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.color = Color(1, 1, 1, 0.8)
	return p

