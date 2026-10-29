class_name FollowCamera
extends Camera3D
## 3/4 top-down camera that follows the local player with critically-damped smoothing
## and trauma-based screen shake (offset = max * trauma^2 * noise).

var OFFSET := Vector3(0, 11.5, 10.0)
const SMOOTH := 5.0
const MAX_SHAKE := 0.45
const TRAUMA_DECAY := 1.6

var target: Node3D
var trauma := 0.0
var bounds := Rect2()
var _focus := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	fov = 50.0
	if Game.cli.has("zoom"):
		OFFSET *= float(Game.cli["zoom"])
	_noise.frequency = 2.5
	if target:
		_focus = target.global_position
	global_position = _focus + OFFSET
	look_at(_focus, Vector3.UP)


func add_trauma(amount: float) -> void:
	if Save.setting("shake"):
		trauma = minf(1.0, trauma + amount)


func _process(dt: float) -> void:
	_t += dt
	if is_instance_valid(target):
		var want := target.global_position
		want.x = clampf(want.x, bounds.position.x, bounds.end.x)
		want.z = clampf(want.z, bounds.position.y, bounds.end.y)
		_focus = _focus.lerp(want, 1.0 - exp(-SMOOTH * dt))
	trauma = maxf(0.0, trauma - TRAUMA_DECAY * dt)
	var s := trauma * trauma * MAX_SHAKE
	var shake := Vector3(_noise.get_noise_2d(_t * 40.0, 0.0), _noise.get_noise_2d(0.0, _t * 40.0), _noise.get_noise_2d(_t * 40.0, 100.0)) * s
	global_position = _focus + OFFSET + shake
	look_at(_focus + shake * 0.5, Vector3.UP)
