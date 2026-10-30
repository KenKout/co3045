class_name Dog
extends Node3D
## Chó hẻm: sleeps on its spot, wakes when a vendor carrying goods hurries past, barks (which
## draws nearby patrols), chases for a few seconds and nips. Tiptoeing (bracing) past is safe.
## Host-side AI; peers render the replicated pose and state.

signal barked(dog: Dog)
signal bit(dog: Dog, player: Player)

enum DogState { SLEEP, ALERT, CHASE, RETURN }

const MODEL := "res://assets/polypizza/shiba.glb"
const ANIMS := {DogState.SLEEP: "Idle_2_HeadLow", DogState.ALERT: "Idle", DogState.CHASE: "Gallop", DogState.RETURN: "Walk"}

var index := 0
var home := Vector3.ZERO
var state := DogState.SLEEP
var target: Player = null
var level: Node

var _t := 0.0
var _bite_cd := 0.0
var _yaw := 0.0
var _anim: AnimationPlayer
var _zzz: Label3D
var _alert: Label3D
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _attack := 0.0
## After a bite or a chase the dog naps this long before it can be woken again.
var _rest := 0.0


func setup(i: int, pos: Vector3, owner_level: Node) -> void:
	index = i
	name = "Dog%d" % i
	home = pos
	position = pos
	_net_pos = pos
	level = owner_level
	_yaw = PI


func _ready() -> void:
	var m := Models.fitted_path(MODEL, 0.95, true)
	m.rotation.y = PI  # model faces +Z
	add_child(m)
	_anim = m.find_child("AnimationPlayer", true, false)
	if _anim:
		for n in ["Idle_2_HeadLow", "Idle", "Gallop", "Walk"]:
			if _anim.has_animation(n):
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	# a little mat under the sleeping spot so players can spot dog corners
	var mat := Mat.cyl(0.55, 0.55, 0.02, Color("8a5a3c"), Vector3.ZERO, 12)
	mat.top_level = true
	add_child(mat)
	mat.global_position = home + Vector3(0, 0.01, 0)
	_zzz = Mat.label3d("z z z", 40, Palette.CREAM, Palette.INK_SOFT)
	_zzz.position = Vector3(0.2, 1.0, 0)
	add_child(_zzz)
	_alert = Mat.label3d("Gâu!", 54, Palette.DANGER, Palette.CREAM)
	_alert.position = Vector3(0, 1.25, 0)
	_alert.visible = false
	add_child(_alert)
	_play()


func _play() -> void:
	if _anim == null:
		return
	var n: String = ANIMS[state]
	if _attack > 0.0 and _anim.has_animation("Attack"):
		n = "Attack"
	if _anim.has_animation(n) and _anim.current_animation != n:
		_anim.play(n, 0.15)


# ---------------------------------------------------------------- host AI
func ai_step(dt: float) -> void:
	_t += dt
	_bite_cd = maxf(0.0, _bite_cd - dt)
	_attack = maxf(0.0, _attack - dt)
	_rest = maxf(0.0, _rest - dt)
	match state:
		DogState.SLEEP:
			var p := _noisy_vendor() if _rest <= 0.0 else null
			if p:
				target = p
				_go(DogState.ALERT)
		DogState.ALERT:
			_face(target.global_position if is_instance_valid(target) else home, dt)
			if _t > 0.45:
				barked.emit(self)
				_go(DogState.CHASE)
		DogState.CHASE:
			if not is_instance_valid(target) or _t > Balance.DOG_CHASE_TIME or _flat(global_position - home).length() > Balance.DOG_LEASH:
				_go(DogState.RETURN)
				return
			var to := _flat(target.global_position - global_position)
			var d := to.length()
			if d > Balance.DOG_BITE_RADIUS * 0.8:
				_move(to / maxf(d, 0.001), Balance.DOG_SPEED, dt)
			if d < Balance.DOG_BITE_RADIUS and _bite_cd <= 0.0:
				_bite_cd = 1.4
				_attack = 0.5
				bit.emit(self, target)
				_go(DogState.RETURN)  # one nip, then it trots home satisfied
		DogState.RETURN:
			var to := _flat(home - global_position)
			if to.length() < 0.2:
				global_position = home
				_rest = Balance.DOG_REST
				_go(DogState.SLEEP)
			else:
				_move(to.normalized(), Balance.DOG_SPEED * 0.45, dt)


func _go(s: DogState) -> void:
	state = s
	_t = 0.0
	if s == DogState.SLEEP or s == DogState.RETURN:
		target = null


## A vendor with goods inside the wake radius, moving faster than a tiptoe.
func _noisy_vendor() -> Player:
	for p in level.players_list():
		if not level.is_carrying_goods(p):
			continue
		var d := _flat(p.global_position - global_position).length()
		if d < Balance.DOG_WAKE_RADIUS and p.planar_velocity().length() > Balance.DOG_TIPTOE_SPEED:
			return p
	return null


func _move(dir: Vector3, speed: float, dt: float) -> void:
	var next := global_position + dir * speed * dt
	if level.nav.is_walkable(Levels.world_to_tile(next)):
		global_position = next
	_face(global_position + dir, dt)


func _face(point: Vector3, dt: float) -> void:
	var to := _flat(point - global_position)
	if to.length() < 0.01:
		return
	var want := Locomotion.yaw_of(Vector2(to.x, to.z))
	_yaw += clampf(wrapf(want - _yaw, -PI, PI), -9.0 * dt, 9.0 * dt)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- replication & visuals
func set_net_pose(p: Vector3, y: float, code: int, attacking: bool) -> void:
	_net_pos = p
	_net_yaw = y
	state = clampi(code, 0, DogState.RETURN) as DogState
	if attacking:
		_attack = 0.3


func _process(dt: float) -> void:
	if not multiplayer.is_server():
		global_position = global_position.lerp(_net_pos, minf(1.0, dt * 12.0))
		_yaw = lerp_angle(_yaw, _net_yaw, minf(1.0, dt * 12.0))
		_attack = maxf(0.0, _attack - dt)
	rotation.y = _yaw
	_zzz.visible = state == DogState.SLEEP
	_zzz.position.y = 1.0 + fmod(Time.get_ticks_msec() / 1400.0, 1.0) * 0.3
	_alert.visible = state == DogState.ALERT or (state == DogState.CHASE and fmod(Time.get_ticks_msec() / 300.0, 2.0) < 1.0)
	_play()
