extends RefCounted
## Play-test bot for levels that are not "hold right" (the Clock tower is
## climbed bottom to top): it follows the level's `BotRoute` markers (feet
## points, built by the level's builder), pressing what a child would.
## Marker meta `do`:
##   "go"     walk to it, jump when it is higher (or at a wall / a pit);
##   "board"  stand there, wait for a moving plank to come within reach, jump on;
##   "ride"   stay on the plank (keep to its middle) until her feet are this high;
##   "grab"   walk to it until she carries a golden gear;
##   "rewind" hold LB until she is back near it (or the past runs out);
##   "hop"    stay on the plank she is on until it comes close to it, then jump there.
## When she falls well below the last point reached, she rewinds (like a
## child taught by the LB bubble) until she is back there.
## Used by tools/bot_run.gd and the level's scripted playthrough test.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const JUMP_FRAMES := 60
const FEET := 60.0

var steps: Array[Marker2D] = []
var index := 0
var _jump_hold := 0
var _since_jump := 100
var _hold := 0
var _plank: Node2D
var _from: Node2D
var _steer := 0.0
## Frames spent on the current step (debug, stuck detection).
var frames_on_step := 0
## Feet position at the last step reached (to notice a fall).
var _last_ok := Vector2.INF
var _recovering := false
## Times she rewound to undo a fall.
var recoveries := 0


static func has_route(level: Node) -> bool:
	return level.get_node_or_null(^"BotRoute") != null


func _init(level: Node) -> void:
	var route := level.get_node_or_null(^"BotRoute")
	if route != null:
		for c in route.get_children():
			if c is Marker2D:
				steps.append(c)


func done() -> bool:
	return index >= steps.size()


func current() -> String:
	return "" if done() else "%d:%s" % [index, steps[index].get_meta(&"do")]


func stop() -> void:
	for a in [Actions.MOVE_LEFT, Actions.MOVE_RIGHT, Actions.JUMP, Actions.REWIND]:
		Input.action_release(a)


func _next() -> void:
	if index < steps.size():
		_last_ok = steps[index].global_position
	index += 1
	frames_on_step = 0
	_plank = null


func tick(player: CharacterBody2D) -> void:
	Input.action_release(Actions.MOVE_LEFT)
	Input.action_release(Actions.MOVE_RIGHT)
	_since_jump += 1
	frames_on_step += 1
	if _jump_hold > 0:
		_jump_hold -= 1
		if _jump_hold == 0:
			Input.action_release(Actions.JUMP)
	if done():
		Input.action_press(Actions.MOVE_RIGHT)
		return
	if player.call(&"is_respawning"):
		return
	var s := steps[index]
	var kind := String(s.get_meta(&"do"))
	var target := s.global_position
	var feet := player.global_position + Vector2(0, FEET)
	var dx := target.x - feet.x
	var dy := target.y - feet.y
	if OS.get_environment("ROUTE_TRACE") == str(index) and frames_on_step % 10 == 0:
		print("TRACE ", frames_on_step, " ", player.global_position, " v=", player.velocity, " fl=", player.is_on_floor(), " jh=", _jump_hold, " sj=", _since_jump, " J=", Input.is_action_pressed(Actions.JUMP), " L=", Input.is_action_pressed(Actions.MOVE_LEFT), " pow=", player.powering)
	if _recover(player, feet, kind):
		return
	if frames_on_step == 1:
		_from = _plank_under(player)
	match kind:
		"go":
			if absf(dx) < 24.0 and absf(dy) < 40.0 and player.is_on_floor():
				_next()
				return
			_walk(dx, 10.0)
			if player.is_on_floor() and _since_jump > 24:
				if dy < -40.0 and absf(dx) < 300.0:
					_jump()
				elif player.is_on_wall() and absf(dx) > 30.0:
					_jump()
				elif dy > -40.0 and dy < 40.0 and absf(dx) > 80.0 and _pit_ahead(player, signf(dx)):
					_jump()
		"grab":
			for g in player.get_tree().get_nodes_in_group(&"gold_gears"):
				if g.get(&"carried"):
					_next()
					return
			_walk(dx, 6.0)
			if player.is_on_floor() and player.is_on_wall():
				_jump()
		"rewind":
			if absf(dx) < 90.0 and absf(dy) < 60.0:
				Input.action_release(Actions.REWIND)
				_next()
				return
			var tr: Node = player.get_tree().get_first_node_in_group(&"time_rewind")
			if tr != null and tr.history.size() <= 1 and tr.rewinding:
				Input.action_release(Actions.REWIND)
				_next()
				return
			Input.action_press(Actions.REWIND)
		"board":
			var on := _plank_under(player)
			if on != null and on != _from and player.is_on_floor():
				_plank = on
				_next()
				return
			if player.is_on_floor():
				if on == null and absf(dx) > 16.0:
					_walk(dx, 8.0)
					return
				if on != null:
					_walk(on.global_position.x - player.global_position.x, 30.0)
				var p := _reachable_plank(player, on)
				if p != null and _since_jump > 24:
					_plank = p
					_jump()
			elif _plank != null:
				_walk(_plank.global_position.x - player.global_position.x, 12.0)
		"hop":
			var on := _plank_under(player)
			if on == null:
				if player.is_on_floor():
					_next()
				else:
					_walk(dx, 10.0)
				return
			if absf(on.global_position.x - target.x) < 230.0 and _since_jump > 24:
				_walk(dx, 10.0)
				_jump()
			else:
				_walk(on.global_position.x - player.global_position.x, 20.0)
		"ride":
			var on := _plank_under(player)
			if on != null:
				_plank = on
			if feet.y <= target.y + 8.0 and player.is_on_floor():
				_next()
				return
			if _plank != null:
				_walk(_plank.global_position.x - player.global_position.x, 30.0)


## Fell far below the last point reached: hold LB until back there.
func _recover(player: CharacterBody2D, feet: Vector2, kind: String) -> bool:
	if kind == "rewind" or kind == "grab" or _last_ok == Vector2.INF:
		return false
	var tr: Node = player.get_tree().get_first_node_in_group(&"time_rewind")
	if tr == null:
		return false
	if not _recovering:
		if player.is_on_floor() and feet.y > _last_ok.y + 250.0:
			_recovering = true
			recoveries += 1
		else:
			return false
	if feet.distance_to(_last_ok) < 90.0 or (tr.rewinding and tr.history.size() <= 1):
		_recovering = false
		Input.action_release(Actions.REWIND)
		frames_on_step = 0
		return false
	Input.action_press(Actions.REWIND)
	return true


func _walk(dx: float, tol: float) -> void:
	if absf(dx) <= tol:
		return
	Input.action_press(Actions.MOVE_RIGHT if dx > 0.0 else Actions.MOVE_LEFT)


func _jump() -> void:
	# Never press in the frame it was released: the game would read a tap.
	if _jump_hold > 0 or Input.is_action_pressed(Actions.JUMP) or _since_jump <= JUMP_FRAMES + 3:
		return
	Input.action_press(Actions.JUMP)
	_jump_hold = JUMP_FRAMES
	_since_jump = 0


## Is there no floor a little ahead in direction `dir`?
func _pit_ahead(player: CharacterBody2D, dir: float) -> bool:
	var space := player.get_world_2d().direct_space_state
	var from := player.global_position + Vector2(dir * 60.0, 0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 200))
	q.exclude = [player.get_rid()]
	return space.intersect_ray(q).is_empty()


## The moving plank she stands on, or null.
func _plank_under(player: CharacterBody2D) -> Node2D:
	if not player.is_on_floor():
		return null
	var space := player.get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.position = player.global_position + Vector2(0, FEET + 8.0)
	for hit in space.intersect_point(q, 4):
		if hit["collider"] is AnimatableBody2D:
			return hit["collider"]
	return null


## A plank she can jump onto right now: a little above her feet, close, and
## coming her way or about to stop.
func _reachable_plank(player: CharacterBody2D, exclude: Node2D = null) -> Node2D:
	var feet := player.global_position + Vector2(0, FEET)
	var best: Node2D = null
	var best_d := INF
	for n in player.get_tree().get_nodes_in_group(&"clock_planks"):
		var p := n as Node2D
		if p == exclude:
			continue
		var rel := p.global_position - feet
		if rel.y > 10.0 or rel.y < -170.0:
			continue
		if absf(rel.x) > 200.0:
			continue
		var d := absf(rel.x)
		if d < best_d:
			best_d = d
			best = p
	return best
