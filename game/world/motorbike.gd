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
const SCOOTER_YAW := PI  # model's nose points +Z; our forward is -Z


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


const SCOOTERS := ["res://assets/polypizza/scooter_blue.glb", "res://assets/polypizza/scooter_purple.glb"]
const RIDERS := ["character-male-b", "character-female-e", "character-male-f", "character-female-b"]


func _ready() -> void:
	var idx := int(name.trim_prefix("Bike"))
	var bike := Models.fitted_path(SCOOTERS[idx % SCOOTERS.size()], 1.9)
	bike.rotation.y = SCOOTER_YAW
	add_child(bike)
	var rider := CharacterModel.new(RIDERS[idx % RIDERS.size()], 1.3)
	rider.position = Vector3(0, 0.42, 0.25)
	add_child(rider)
	rider.play("sit")
	# helmet (mũ bảo hiểm)
	add_child(Mat.sphere(0.34, get_meta("color"), Vector3(0, 1.48, 0.25), 10))
	add_child(Mat.sphere(0.09, Color("fff3b0"), Vector3(0, 0.85, -0.95), 6, 3.0))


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
	# lean a little when braking hard
	rotation.x = lerpf(rotation.x, 0.0, minf(1.0, dt * 6.0))
