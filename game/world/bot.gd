extends Node
## Autopilot used by automated tests (--bot): greedy order fulfilment with A* paths.
## Walks only (never runs), so it measures what a careful player can earn in a shift.

var level: Node
var _path := PackedVector3Array()
var _path_i := 0
var _goal := Vector3.INF
var _interact_cd := 0.0
var _repath_cd := 0.0


func decide(p: Player) -> Dictionary:
	var dt := get_physics_process_delta_time()
	_interact_cd -= dt
	_repath_cd -= dt
	var goal := _choose_goal(p)
	if goal == Vector3.INF:
		return {"dir": Vector2.ZERO, "run": false, "brace": false}
	if goal.distance_to(_goal) > 0.5 or _repath_cd <= 0.0:
		_goal = goal
		_repath_cd = 1.0
		_path = level.nav.path_world(p.global_position, goal)
		_path_i = 1 if _path.size() > 1 else 0
	var it: Dictionary = level.best_interaction(p)
	if _interact_cd <= 0.0 and it.get("kind", "") in ["load", "deliver"] and _wants(p, it):
		_interact_cd = 0.35
		level._on_interact_pressed(p)
	if level._dist2d(p.global_position, goal) < Balance.INTERACT_RADIUS - 0.6:
		return {"dir": Vector2.ZERO, "run": false, "brace": false}
	# Pure-pursuit style: aim at the first path point at least 1.4 m away (no orbiting).
	while _path_i < _path.size() - 1 and level._dist2d(p.global_position, _path[_path_i]) < 1.4:
		_path_i += 1
	var aim := goal
	if _path_i < _path.size() and not (_path_i == _path.size() - 1 and level._dist2d(p.global_position, _path[_path_i]) < 1.4):
		aim = _path[_path_i]
	var d := Vector2(aim.x - p.global_position.x, aim.z - p.global_position.z)
	if Game.cli.has("botlog") and Engine.get_physics_frames() % 60 == 0:
		print("[bot] pos=%s goal=%s aim=%s i=%d/%d items=%s" % [p.global_position.snappedf(0.1), goal, aim, _path_i, _path.size(), p.carrier.baskets])
	var dir := d.normalized() if d.length() > 0.05 else Vector2.ZERO
	# A careful vendor braces when arriving or turning sharply with fragile goods.
	var fragile := p.carrier.max_ratio() > 0.55
	var sharp := p.planar_velocity().length() > 0.5 and p.planar_velocity().normalized().dot(dir) < 0.5
	var arriving: bool = level._dist2d(p.global_position, goal) < 3.5
	var brace: bool = p.carrier.total_items() > 0 and (fragile or sharp or arriving or _near_sleeping_dog(p))
	return {"dir": dir, "run": Game.cli.get("bot") == "run" and not brace, "brace": brace}


## Careful vendors tiptoe past sleeping dogs.
func _near_sleeping_dog(p: Player) -> bool:
	for d in level.hazards.dogs:
		if d.state == Dog.DogState.SLEEP and level._dist2d(p.global_position, d.global_position) < Balance.DOG_WAKE_RADIUS + 1.5:
			return true
	return false


func _wants(p: Player, it: Dictionary) -> bool:
	if it["kind"] == "deliver":
		return true
	var need := _needed_items(p)
	return need.has(level.stalls[it["index"]].item_id)


## Items that open orders still need beyond what the bot already carries.
func _needed_items(p: Player) -> Array:
	var have := {}
	for b in p.carrier.baskets:
		for id in b:
			have[id] = int(have.get(id, 0)) + 1
	var need := []
	for c in level.customers:
		for id in c.order:
			var short: int = int(c.order[id]) - int(have.get(id, 0))
			for _i in maxi(0, short):
				need.append(id)
			have[id] = maxi(0, int(have.get(id, 0)) - int(c.order[id]))
	return need


func _choose_goal(p: Player) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	for c in level.customers:
		if not c.has_order():
			continue
		for id in c.order:
			if p.carrier.count(id) > 0:
				var d: float = level._dist2d(p.global_position, c.global_position)
				if d < best_d:
					best_d = d
					best = c.global_position
	var need := _needed_items(p)
	if p.carrier.can_add() and not need.is_empty() and (best == Vector3.INF or p.carrier.total_items() < 2):
		for s in level.stalls:
			if need.has(s.item_id):
				var d: float = level._dist2d(p.global_position, s.global_position)
				if best == Vector3.INF or d < best_d * 0.6:
					best_d = d
					best = s.global_position
	return best
