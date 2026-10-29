class_name Motorbike
extends Node3D
## Lane-following motorbike. Host-side AI: cruise along the lane, "arrive"-style braking
## for anything ahead (players or the bike in front), honk when braking hard for a player.
## Peers only render the replicated pose.

signal honked(bike: Motorbike)

var lane_z := 0.0
var dir := 1
var cruise := 6.0
var speed := 6.0
var min_x := -10.0
var max_x := 60.0
var honk_cd := 0.0

var _target_pos := Vector3.ZERO
var _target_yaw := 0.0
var _wheel_spin := 0.0
var _wheels: Array[Node3D] = []


func setup(i: int, z: float, direction: int, cruise_speed: float, x: float, bounds: Vector2, color: Color) -> void:
	name = "Bike%d" % i
	lane_z = z
	dir = direction
	cruise = cruise_speed
	speed = cruise_speed
	min_x = bounds.x
	max_x = bounds.y
	position = Vector3(x, 0, z)
	rotation.y = -PI / 2 if dir > 0 else PI / 2
	_target_pos = position
	_target_yaw = rotation.y
	set_meta("color", color)


func _ready() -> void:
	var c: Color = get_meta("color")
	add_child(Mat.box(Vector3(0.36, 0.45, 1.4), c, Vector3(0, 0.6, 0)))
	add_child(Mat.box(Vector3(0.3, 0.12, 0.6), Color("2b1d14"), Vector3(0, 0.88, 0.2)))
	add_child(Mat.box(Vector3(0.7, 0.06, 0.06), Color("3b3b3b"), Vector3(0, 1.05, -0.55)))
	for z in [-0.55, 0.55]:
		var wheel := Mat.cyl(0.28, 0.28, 0.12, Color("1d1d1d"), Vector3(0, 0.28, z), 10)
		wheel.rotation.z = PI / 2
		add_child(wheel)
		_wheels.append(wheel)
	# rider + headlight
	add_child(Mat.cyl(0.2, 0.25, 0.65, Color("3d5a80"), Vector3(0, 1.25, 0.15), 7))
	add_child(Mat.sphere(0.2, Color("f2f2f2"), Vector3(0, 1.72, 0.15), 8))
	add_child(Mat.sphere(0.09, Color("fff3b0"), Vector3(0, 0.8, -0.72), 6, 2.5))


## Host AI step. obstacles_x: x positions of things in this lane (players, other bikes).
func ai_step(dt: float, obstacles: Array) -> void:
	honk_cd = maxf(0.0, honk_cd - dt)
	var gap := INF
	var gap_is_player := false
	for o in obstacles:
		var dx: float = (o[0] - position.x) * dir
		if dx > 0.2 and dx < gap:
			gap = dx
			gap_is_player = o[1]
	# Arrive behaviour: desired speed proportional to free distance, capped at cruise.
	var desired := cruise
	if gap < INF:
		desired = clampf((gap - 1.4) * 1.5, 0.0, cruise)
	var rate := Balance.BIKE_ACCEL if desired > speed else Balance.BIKE_BRAKE_DECEL
	speed = move_toward(speed, desired, rate * dt)
	if gap_is_player and gap < 7.0 and honk_cd <= 0.0 and desired < cruise * 0.7:
		honk_cd = Balance.BIKE_HONK_COOLDOWN
		honked.emit(self)
	position.x += speed * dir * dt
	if dir > 0 and position.x > max_x:
		position.x = min_x
	elif dir < 0 and position.x < min_x:
		position.x = max_x
	_target_pos = position


func set_net_pose(x: float, s: float) -> void:
	_target_pos = Vector3(x, 0, lane_z)
	speed = s
	if absf(position.x - x) > 8.0:
		position = _target_pos  # wrapped around


func _process(dt: float) -> void:
	if not multiplayer.is_server():
		# Dead reckoning between 20 Hz snapshots, then ease toward the corrected pose.
		_target_pos.x += speed * dir * dt
		position = position.lerp(_target_pos, minf(1.0, dt * 12.0))
	_wheel_spin += speed * dt / 0.28
	for w in _wheels:
		w.rotation.x = _wheel_spin
