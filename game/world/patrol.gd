class_name Patrol
extends Node3D
## Dân phòng (ward patrol officer). Host-side AI built on a finite-state machine:
##
##   patrol --sees vendor--> suspicious --keeps seeing for 0.7 s--> chase --loses sight 1.5 s--> search
##     ^                         |                                    |                          |
##     +------- loses sight -----+            catch --> cooldown -----+-------- 3 s ------------+
##
## Perception: view cone (range + half-angle via dot product) and line of sight (ray cast
## against world geometry). Vendors standing under an awning, or carrying nothing, are ignored.
## Movement: A* paths on the tile grid (GridNav), seek/arrive along path points.

signal state_entered(patrol: Patrol, state: StringName)
signal caught(patrol: Patrol, player: Player)

const STATE_CODES := [&"patrol", &"suspicious", &"chase", &"search", &"cooldown"]
const CONE_COLORS := {
	&"patrol": Color(1.0, 0.85, 0.35, 0.32), &"suspicious": Color(1.0, 0.55, 0.15, 0.32),
	&"chase": Color(0.9, 0.15, 0.1, 0.38), &"search": Color(1.0, 0.55, 0.15, 0.25), &"cooldown": Color(0.6, 0.6, 0.6, 0.12),
}
const PERCEPTION_INTERVAL := 0.1
const REPATH_INTERVAL := 0.35

var level: Node
var nav: GridNav
var waypoints: Array = []  # world positions
var fsm := StateMachine.new(self)

var target: Player = null
var last_known := Vector3.ZERO
var _wp := 0
var _path := PackedVector3Array()
var _path_i := 0
var _speed := 0.0
var _yaw := 0.0
var _seen_time := 0.0
var _unseen_time := 0.0
var _perceive_cd := 0.0
var _repath_cd := 0.0
var _look_dir := 1.0
var _arrived_at := -1.0

var _cone: MeshInstance3D
var _character: CharacterModel
var _last_pos := Vector3.ZERO
var _alert: Label3D
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _net_state := &"patrol"


func setup(i: int, owner_level: Node, grid: GridNav, cells: Array) -> void:
	name = "Patrol%d" % i
	level = owner_level
	nav = grid
	for c in cells:
		waypoints.append(Levels.tile_to_world(c.x, c.y))
	position = waypoints[0]
	_net_pos = position


func _ready() -> void:
	_character = CharacterModel.new(Models.PATROL_CHARACTER, 1.5)
	add_child(_character)
	add_child(Mat.box(Vector3(0.12, 0.12, 0.3), Color("c0392b"), Vector3(-0.36, 0.72, 0)))  # red armband
	_cone = MeshInstance3D.new()
	_cone.mesh = _build_cone_mesh()
	_cone.position.y = 0.06
	_cone.material_override = Mat.flat(CONE_COLORS[&"patrol"])
	add_child(_cone)
	_alert = Mat.label3d("!", 90, Palette.DANGER, Palette.CREAM)
	_alert.position = Vector3(0, 2.4, 0)
	_alert.visible = false
	add_child(_alert)
	if multiplayer.is_server():
		fsm.changed.connect(func(_a, b): state_entered.emit(self, b))
		fsm.start(&"patrol")


func _build_cone_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(Balance.PATROL_VIEW_HALF_ANGLE_DEG)
	var segs := 16
	var r := Balance.PATROL_VIEW_RANGE
	for i in segs:
		var a0 := -half + 2.0 * half * i / segs
		var a1 := -half + 2.0 * half * (i + 1) / segs
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a1) * r, 0, -cos(a1) * r))
		st.add_vertex(Vector3(sin(a0) * r, 0, -cos(a0) * r))
	return st.commit()


func state_code() -> int:
	return STATE_CODES.find(fsm.current)


func current_state() -> StringName:
	return fsm.current if multiplayer.is_server() else _net_state


func yaw() -> float:
	return _yaw


# ---------------------------------------------------------------- host AI
func ai_step(dt: float) -> void:
	_perceive_cd -= dt
	_repath_cd -= dt
	fsm.update(dt)
	_follow_path(dt)


func _enter_patrol() -> void:
	target = null
	_speed = Balance.PATROL_WALK_SPEED
	_wp = _nearest_waypoint()
	_path_to(waypoints[_wp])


func _update_patrol(_dt: float) -> void:
	if _path_i >= _path.size():
		_wp = (_wp + 1) % waypoints.size()
		_path_to(waypoints[_wp])
	var seen := _perceive()
	if seen:
		target = seen
		fsm.go(&"suspicious")


func _enter_suspicious() -> void:
	_speed = 0.0
	_seen_time = 0.0
	_unseen_time = 0.0


func _update_suspicious(dt: float) -> void:
	_face(target.global_position, dt)
	if _perceive_target(target):
		_seen_time += dt
		_unseen_time = 0.0
		var perks: Perks = level.perks
		if _seen_time >= perks.suspicion_time:
			fsm.go(&"chase")
	else:
		_unseen_time += dt
		if _unseen_time > 1.0:
			fsm.go(&"patrol")


func _enter_chase() -> void:
	_speed = Balance.PATROL_SPEED
	_unseen_time = 0.0
	last_known = target.global_position
	_repath_cd = 0.0


func _update_chase(dt: float) -> void:
	if not is_instance_valid(target):
		fsm.go(&"patrol")
		return
	if _perceive_target(target):
		last_known = target.global_position
		_unseen_time = 0.0
	else:
		_unseen_time += dt
		if _unseen_time >= Balance.PATROL_LOSE_SIGHT_TIME:
			fsm.go(&"search")
			return
	if _repath_cd <= 0.0:
		_repath_cd = REPATH_INTERVAL
		_path_to(last_known)
	var d := _flat(target.global_position - global_position).length()
	if d < Balance.PATROL_CATCH_RADIUS and _visible_candidate(target):
		caught.emit(self, target)
		fsm.go(&"cooldown")


func _enter_search() -> void:
	_arrived_at = -1.0
	_speed = Balance.PATROL_WALK_SPEED * 1.3
	_path_to(last_known)
	_look_dir = 1.0 if randf() > 0.5 else -1.0


func _update_search(dt: float) -> void:
	if _path_i >= _path.size():
		if _arrived_at < 0.0:
			_arrived_at = fsm.time_in_state
		_yaw += _look_dir * dt * 1.8  # look around
	var seen := _perceive()
	if seen:
		target = seen
		fsm.go(&"chase")
	elif _arrived_at >= 0.0 and fsm.time_in_state > maxf(Balance.PATROL_SEARCH_TIME + 2.0, _arrived_at + Balance.PATROL_SEARCH_TIME):
		fsm.go(&"patrol")
	elif fsm.time_in_state > 15.0:
		fsm.go(&"patrol")  # could not get there


## A dog barked at `pos`: a patrol on its round (or merely suspicious) walks over to look.
## Returns true if this patrol reacts.
func hear(pos: Vector3, radius := Balance.DOG_BARK_HEAR) -> bool:
	if fsm.current != &"patrol" and fsm.current != &"suspicious":
		return false
	if _flat(pos - global_position).length() > radius:
		return false
	last_known = pos
	fsm.go(&"search")
	return true


func _enter_cooldown() -> void:
	target = null
	_speed = Balance.PATROL_WALK_SPEED * 0.7
	_wp = (_nearest_waypoint() + 1) % waypoints.size()
	_path_to(waypoints[_wp])


func _update_cooldown(_dt: float) -> void:
	if fsm.time_in_state > Balance.PATROL_COOLDOWN:
		fsm.go(&"patrol")


# ---------------------------------------------------------------- perception
func _visible_candidate(p: Player) -> bool:
	return is_instance_valid(p) and not p.hidden_in_awning and level.is_carrying_goods(p)


func _perceive() -> Player:
	if _perceive_cd > 0.0:
		return null
	_perceive_cd = PERCEPTION_INTERVAL
	var best: Player = null
	var best_d := INF
	for p in level.players_list():
		if _perceive_target(p):
			var d := _flat(p.global_position - global_position).length()
			if d < best_d:
				best_d = d
				best = p
	return best


## View cone + line of sight. Very close vendors are noticed from any direction.
func _perceive_target(p: Player) -> bool:
	if not _visible_candidate(p):
		return false
	var to := _flat(p.global_position - global_position)
	var d := to.length()
	if d > Balance.PATROL_VIEW_RANGE:
		return false
	var fwd := Carrier.forward_2d(_yaw)
	var cos_half := cos(deg_to_rad(Balance.PATROL_VIEW_HALF_ANGLE_DEG))
	if d > 1.6 and fwd.dot(Vector2(to.x, to.z) / d) < cos_half:
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), p.global_position + Vector3(0, 1.2, 0), MapBuilder.LAYER_WORLD)
	return space.intersect_ray(q).is_empty()


# ---------------------------------------------------------------- movement
func _path_to(dest: Vector3) -> void:
	_path = nav.path_world(global_position, dest)
	_path_i = 1 if _path.size() > 1 else 0
	if _path.size() > 0 and nav.is_walkable(Levels.world_to_tile(dest)):
		_path[_path.size() - 1] = Vector3(dest.x, 0, dest.z)


func _follow_path(dt: float) -> void:
	if _speed <= 0.0 or _path_i >= _path.size():
		return
	var to := _flat(_path[_path_i] - global_position)
	var d := to.length()
	if d < 0.25:
		_path_i += 1
		return
	var step := minf(d, _speed * dt)
	global_position += to / d * step
	_face(global_position + to, dt)


func _face(point: Vector3, dt: float) -> void:
	var to := _flat(point - global_position)
	if to.length() < 0.01:
		return
	var want := Locomotion.yaw_of(Vector2(to.x, to.z))
	_yaw = _yaw + clampf(wrapf(want - _yaw, -PI, PI), -8.0 * dt, 8.0 * dt)


func _nearest_waypoint() -> int:
	var best := 0
	for i in waypoints.size():
		if global_position.distance_to(waypoints[i]) < global_position.distance_to(waypoints[best]):
			best = i
	return best


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- replication & visuals
func set_net_pose(p: Vector3, y: float, code: int) -> void:
	_net_pos = p
	_net_yaw = y
	_net_state = STATE_CODES[clampi(code, 0, STATE_CODES.size() - 1)]


func _process(dt: float) -> void:
	if not multiplayer.is_server():
		global_position = global_position.lerp(_net_pos, minf(1.0, dt * 12.0))
		_yaw = lerp_angle(_yaw, _net_yaw, minf(1.0, dt * 12.0))
	rotation.y = _yaw
	var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length() / maxf(dt, 0.0001)
	_last_pos = global_position
	_character.locomote(moved, dt)
	var s := current_state()
	_cone.material_override = Mat.flat(CONE_COLORS.get(s, CONE_COLORS[&"patrol"]))
	_alert.visible = s == &"chase" or s == &"suspicious"
	_alert.text = "!" if s == &"chase" else "?"
