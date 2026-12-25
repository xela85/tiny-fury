extends RefCounted
## Boss strategies of the play-test bot (tools/bot_run.gd --boss). One method
## per boss family: it presses the same buttons a child would (move, jump,
## scream) and may read the boss' public state, like a child reads his signals.
## `tick()` is called once per physics frame while the fight is on.

const Actions := preload("res://scripts/autoload/input_setup.gd")

var _jump_hold := 0
var _since_jump := 0
var _state := {} ## per-fight scratch memory of a strategy


## Releases everything, runs the strategy of `boss`; false = no strategy yet.
func tick(player: CharacterBody2D, arena: Node2D, boss: Node2D) -> bool:
	Input.action_release(Actions.MOVE_LEFT)
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.POWER)
	Input.action_release(Actions.RAGE)
	_since_jump += 1
	if _jump_hold > 0:
		_jump_hold -= 1
		if _jump_hold == 0:
			Input.action_release(Actions.JUMP)
	var script_name: String = boss.get_script().resource_path.get_file().get_basename()
	var m := "_" + script_name
	if not has_method(m):
		return false
	call(m, player, arena, boss)
	if OS.get_environment("BOT_DEBUG") != "":
		_state["n"] = int(_state.get("n", 0)) + 1
		if _state["n"] % 120 == 0:
			print("BOSSDBG player=", player.global_position, " floor=", player.is_on_floor(), " boss=", boss.global_position, " ", boss.get("phase"), " ", boss.get("seed").growth if boss.get("seed") else "")
	return true


func stop() -> void:
	for a in [Actions.MOVE_LEFT, Actions.MOVE_RIGHT, Actions.JUMP, Actions.POWER, Actions.RAGE, Actions.REWIND]:
		Input.action_release(a)


# ---- primitives ----------------------------------------------------------

## Walk towards `x`; true when within `tol` px.
func walk_to(player: Node2D, x: float, tol := 30.0) -> bool:
	var dx := x - player.global_position.x
	if absf(dx) <= tol:
		return true
	Input.action_press(Actions.MOVE_RIGHT if dx > 0.0 else Actions.MOVE_LEFT)
	return false


func jump(hold := 30) -> void:
	if _jump_hold == 0 and _since_jump > 12:
		Input.action_press(Actions.JUMP)
		_jump_hold = hold
		_since_jump = 0


func scream() -> void:
	Input.action_press(Actions.POWER)


func _left(arena: Node2D) -> float:
	return arena.global_position.x


func _right(arena: Node2D) -> float:
	return arena.global_position.x + arena.width


# ---- T-Rex (Jungle): hang from a vine, jump off when he hops right below ----

func _trex_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	if player.get(&"hanging_on") != null:
		# A swing or two below her (a child is not instant), then A.
		_state["below"] = int(_state.get("below", 0)) + 1 if player.hanging_on.get(&"boss_below") else 0
		if _state["below"] > 90:
			jump()
		return
	if boss.phase != boss.Phase.PROWL:
		return
	var vine: Node2D = null
	for v in boss.vines:
		if v.usable and (vine == null or absf(v.global_position.x - player.global_position.x) < absf(vine.global_position.x - player.global_position.x)):
			vine = v
	if vine == null:
		return
	var dx: float = boss.global_position.x - player.global_position.x
	if absf(dx) < 260.0 and signf(dx) == signf(vine.global_position.x - player.global_position.x):
		jump() # he is in the way: hop over him (his head is a trampoline)
	if walk_to(player, vine.global_position.x, 30.0):
		jump()


## Run at a stunned/sitting boss and land on his head.
func stomp(player: CharacterBody2D, boss: Node2D, reach := 230.0) -> void:
	var dx := boss.global_position.x - player.global_position.x
	if absf(dx) > reach:
		walk_to(player, boss.global_position.x, 10.0)
	elif player.is_on_floor():
		jump()
		walk_to(player, boss.global_position.x, 10.0)
	else:
		walk_to(player, boss.global_position.x, 10.0)


# ---- Volcano: he sits on a vent (tickle = stomp), then lies on his back ----

func _ankylosaure_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	if boss.phase == boss.Phase.SIT or boss.phase == boss.Phase.BACK:
		stomp(player, boss)
	else:
		_keep_away(player, boss)


## Back off while the boss is walking about (dangerous to touch).
func _keep_away(player: Node2D, boss: Node2D, dist := 450.0) -> void:
	var dx := player.global_position.x - boss.global_position.x
	if absf(dx) < dist:
		Input.action_press(Actions.MOVE_RIGHT if dx > 0.0 else Actions.MOVE_LEFT)


# ---- Ice: send his blocks back (scream), hop over snowmen, jump on the caught Yéti ----

func _glacier_boss(player: CharacterBody2D, arena: Node2D, boss: Node2D) -> void:
	if boss.phase == boss.Phase.CAUGHT:
		stomp(player, boss)
		return
	walk_to(player, _left(arena) + 500.0, 60.0)
	for e in player.get_tree().get_nodes_in_group(&"enemies"):
		if e.get_script() == null or not e is Node2D or not e.call(&"is_alive"):
			continue
		var gap: float = (e as Node2D).global_position.x - player.global_position.x
		var file: String = e.get_script().resource_path.get_file()
		if file == "sled_block.gd" and gap > 0.0 and gap < 190.0:
			if Engine.get_physics_frames() % 12 == 0: # tap it, a held button counts once
				scream()
		elif file == "race_snowman.gd" and gap > 0.0 and gap < 300.0 and player.is_on_floor():
			jump()


# ---- Beach: grab the orange band, run away; round 2: let go (A) when his arms are up ----

func _bodybuilder_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	var band: Node2D = boss.band
	_state["open"] = int(_state.get("open", 0)) + 1 if band.shows_button() else 0
	if band.state == band.State.HELD:
		Input.action_press(Actions.MOVE_RIGHT if player.global_position.x > boss.global_position.x else Actions.MOVE_LEFT)
		if _state["open"] > 60: # half a second: a child is not instant
			jump()
	elif band.state == band.State.REST:
		walk_to(player, band.handle.x, 20.0)


# ---- Garden: touch the molehill that shakes; climb the beanstalk for the last one ----

func _mole_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	if boss.phase == boss.Phase.CALM:
		return
	var pot_x: float = boss.pot.global_position.x
	var top_y: float = boss.pot.global_position.y - boss.POT_SIZE.y
	var feet_y := player.global_position.y + 60.0
	var tx := boss.global_position.x
	var px := player.global_position.x
	if px < pot_x - 110.0 and (tx > pot_x + 110.0 or boss.finds >= 2):
		# The hill is beyond or on the flower pot: grow the beanstalk and ride it.
		if not boss.seed.grown:
			walk_to(player, boss.seed.global_position.x, 15.0)
		elif feet_y > top_y + 40.0:
			# Ride the lift if it is still coming; else climb the ladder leaves.
			if boss.seed.growth < 1.0:
				walk_to(player, boss.seed.global_position.x, 15.0)
			elif walk_to(player, boss.seed.global_position.x - 88.0, 12.0) and player.is_on_floor():
				jump()
		else:
			walk_to(player, tx, 15.0)
	elif px > pot_x + 110.0 and boss.finds >= 2:
		# Last hill on the pot, she is on the far side: try the scream from a jump.
		if walk_to(player, pot_x + 150.0, 20.0):
			Input.action_press(Actions.MOVE_LEFT)
			if absf(player.velocity.y) < 150.0 and not player.is_on_floor():
				scream() # at the top of the jump
			jump(90)
	elif boss.phase == boss.Phase.PEEK:
		walk_to(player, tx, 15.0)


# ---- Moon: bat the glowing balls back into the saucer ----

func _saucer_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	var ball: Node2D = null
	for b in boss.balls:
		if is_instance_valid(b) and not b.sent and not b.done:
			ball = b
			break
	if ball == null:
		return
	var dx := ball.global_position.x - player.global_position.x
	var dy := player.global_position.y - ball.global_position.y
	walk_to(player, ball.global_position.x, 25.0)
	if dy < 260.0 and absf(dx) < 260.0:
		scream()
	if dy < 300.0 and absf(dx) < 100.0 and player.is_on_floor():
		jump()


# ---- Candy: bump the lit jar from below; pull the lever when the belt runs backwards ----

func _baby_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	if boss.belt.direction != 1:
		if walk_to(player, boss.lever.global_position.x, 20.0):
			scream()
		return
	if boss.candy != null:
		# Keep off the belt while the candy rides to his mouth.
		return
	var jar: Node2D = boss.jars[boss.jar_for_meal(boss.meals)]
	var dx := jar.global_position.x - player.global_position.x
	walk_to(player, jar.global_position.x, 20.0)
	if absf(dx) < 60.0 and player.is_on_floor():
		jump()


# ---- Music: repeat the series of drums by landing on them ----

func _maestro_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	if boss.phase != boss.Phase.LISTEN or boss.got >= boss.series.size():
		return
	var pad: Node2D = boss.pads[boss.series[boss.got]]
	if OS.get_environment("BOT_DEBUG") != "" and Engine.get_physics_frames() % 120 == 0:
		print("MAEDBG series=", boss.series, " got=", boss.got, " pad=", pad.global_position, " player=", player.global_position)
	var dx := pad.global_position.x - player.global_position.x
	var feet_y: float = player.global_position.y + player.SIZE.y / 2.0
	var on_it: bool = player.is_on_floor() and absf(dx) < 60.0 and feet_y < pad.global_position.y - 40.0
	if on_it:
		jump(8) # hop on the spot: a new landing
		return
	if not player.is_on_floor():
		walk_to(player, pad.global_position.x, 10.0)
		return
	# Hop over a drum standing in the way (landing on it would play its note).
	for other in boss.pads:
		if other == pad:
			continue
		var ox: float = other.global_position.x - player.global_position.x
		if ox * dx > 0.0 and absf(ox) < absf(dx) and absf(ox) < 150.0 + 40.0:
			jump()
			walk_to(player, pad.global_position.x, 10.0)
			return
	if absf(dx) > 90.0 and absf(dx) < 210.0:
		jump()
	walk_to(player, pad.global_position.x, 10.0)


# ---- Pony: hop over the rope as it sweeps the grass ----

func _diplo_boss(player: CharacterBody2D, arena: Node2D, boss: Node2D) -> void:
	walk_to(player, _left(arena) + 700.0, 40.0)
	if boss.phase != boss.Phase.SWING or not player.is_on_floor():
		return
	var to_ground: float = TAU - fposmod(boss.theta, TAU)
	var time_left: float = to_ground * boss.period_for(boss.jumps) / TAU
	if time_left < 0.3 and time_left > 0.05:
		jump(60)


# ---- Circus: ride into a ring cannon, fire when he walks above ----

func _triclown_boss(player: CharacterBody2D, arena: Node2D, boss: Node2D) -> void:
	var ring: Array[Node2D] = []
	for c in arena.get_parent().get_node("Cannons").get_children():
		if String(c.name).begins_with("RingCannon"):
			ring.append(c as Node2D)
	var inside: Node = player.get(&"hanging_on")
	if inside != null:
		if inside.call(&"is_loaded"):
			var f: Vector3 = inside.flight(inside.call(&"mouth"), inside.call(&"landing"), 1.0)
			var ahead: float = boss.global_position.x + boss.velocity_x() * f.z
			if boss.is_walking() and absf(ahead - (inside as Node2D).global_position.x) < 80.0:
				jump(10)
		return
	# Ride into the nearest ring cannon (any: he walks over all of them).
	var best: Node2D = ring[0]
	for c in ring:
		if absf(c.global_position.x - player.global_position.x) < absf(best.global_position.x - player.global_position.x):
			best = c
	walk_to(player, best.global_position.x, 10.0)


# ---- Sky: pop the balloons (wind), scream at the ball, then rage at the storm ----

func _nuagosaure_boss(player: CharacterBody2D, _arena: Node2D, boss: Node2D) -> void:
	if boss.phase == boss.Phase.BALL:
		if not walk_to(player, boss.global_position.x, 300.0):
			return
		scream()
		return
	if boss.phase == boss.Phase.STORM:
		if player.fury.can_activate():
			if _since_jump % 10 == 0: # tap it, a held button counts once
				Input.action_press(Actions.RAGE)
		elif player.is_super_furious():
			walk_to(player, boss.global_position.x, 10.0)
		elif is_instance_valid(boss.gem):
			walk_to(player, boss.gem.global_position.x, 10.0)
		return
	if boss.balloons.is_empty():
		return
	var target: Vector2 = boss.balloon_position(0)
	var best := INF
	for i in boss.balloons.size():
		var p: Vector2 = boss.balloon_position(i)
		if player.global_position.distance_to(p) < best:
			best = player.global_position.distance_to(p)
			target = p
	var inside := false
	for c in boss.currents:
		var cx: float = c.global_position.x + c.size.x / 2.0
		if absf(player.global_position.x - cx) < c.size.x / 2.0 - 10.0 and player.global_position.y > c.global_position.y - 100.0:
			inside = true
	var airborne := not player.is_on_floor()
	if not inside and not airborne or (not inside and player.global_position.y > target.y + 500.0):
		# Walk into the nearest wind column.
		var cur: Node2D = boss.currents[0]
		for c in boss.currents:
			if absf(c.global_position.x - target.x) < absf(cur.global_position.x - target.x):
				cur = c
		walk_to(player, cur.global_position.x + cur.size.x / 2.0, 15.0)
		return
	walk_to(player, target.x, 12.0)
	jump(40)
	if absf(target.x - player.global_position.x) < 200.0 and absf(target.y - player.global_position.y) < 100.0:
		scream()


# ---- Clock: wait for eggs in the air, then rewind (LB) so they fly back ----

func _coucou_boss(player: CharacterBody2D, arena: Node2D, boss: Node2D) -> void:
	# Stay on the left side of the arena, away from the eggs.
	walk_to(player, arena.global_position.x + 260.0, 40.0)
	var rewinding := Input.is_action_pressed(Actions.REWIND)
	var hits: int = boss.hits
	if rewinding:
		var held := int(_state.get("held", 0)) + 1
		_state["held"] = held
		if hits > int(_state.get("hits", 0)) or held > 360:
			Input.action_release(Actions.REWIND)
			_state["hits"] = hits
			_state["held"] = 0
			_state["cool"] = 60
		return
	var cool := int(_state.get("cool", 0))
	if cool > 0:
		_state["cool"] = cool - 1
		return
	if boss.phase != boss.Phase.OUT:
		return
	for e in boss.eggs:
		if is_instance_valid(e) and float(e.call(&"age")) > 0.8:
			_state["hits"] = hits
			_state["held"] = 0
			Input.action_press(Actions.REWIND)
			return


## Aspirosaure: get behind (left of) the sock, push or scream it into his
## nozzle; hop over the balls of dust.
func _aspiro_boss(player: CharacterBody2D, arena: Node2D, boss: Node2D) -> void:
	for c in arena.get_children():
		if c.has_method(&"pop") and c != boss and c is Node2D:
			var gap: float = (c as Node2D).global_position.x - player.global_position.x
			if gap > 0.0 and gap < 190.0 and player.is_on_floor():
				jump()
	if boss.phase != boss.Phase.SUCK or not boss.sock.is_finite():
		walk_to(player, arena.global_position.x + 500.0, 40.0)
		return
	if player.global_position.x > boss.sock.x - 40.0:
		walk_to(player, boss.sock.x - 150.0, 10.0)
	else:
		walk_to(player, boss.mouth().x, 10.0)
