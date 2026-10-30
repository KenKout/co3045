class_name Player
extends CharacterBody3D
## A street vendor carrying a shoulder pole. The owning peer simulates movement and
## basket swing; other peers interpolate the replicated state.

signal interact_pressed(player: Player)

const NET_SEND_HZ := 30.0
const INTERP_DELAY := 0.1

var peer_id := 1
var slot := 0
var display_name := ""
var character_name := ""
var hat_index := 0
var level: Node  # Level
var carrier := Carrier.new()
var is_local := false
var stunned := 0.0
var hidden_in_awning := false
var running := false
var bot: Node = null  # optional autopilot (tests)

## Accumulated stats (owner side).
var run_time := 0.0
var brace_time := 0.0
var distance := 0.0

var _vel2 := Vector2.ZERO
var _yaw := 0.0
var _send_acc := 0.0
var _snapshots: Array = []  # [time, pos, yaw, tf, tb, flags]
var _bob := 0.0

var _model: Node3D
var _pole: Node3D
var _ropes: Array[Node3D] = []
var _basket_items: Array[Node3D] = []
var _label: Label3D
var _character: CharacterModel
var _look_root: Node3D


## look: {"char": Kenney character name, "hat": index into Profile.HAT_COLORS} from the roster.
func setup(id: int, slot_index: int, player_name: String, owner_level: Node, look: Dictionary = {}) -> void:
	peer_id = id
	character_name = String(look.get("char", PLAYER_CHARACTERS[slot_index % PLAYER_CHARACTERS.size()]))
	hat_index = int(look.get("hat", 0))
	slot = slot_index
	display_name = player_name
	level = owner_level
	name = "P%d" % id
	set_multiplayer_authority(id)


func _ready() -> void:
	is_local = peer_id == multiplayer.get_unique_id()
	collision_layer = MapBuilder.LAYER_PLAYER
	collision_mask = MapBuilder.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.6
	shape.shape = cap
	shape.position.y = 0.8
	add_child(shape)
	_build_model()
	carrier.set_perks(level.perks)
	carrier.spilled.connect(_on_spilled)
	floor_snap_length = 0.3


const PLAYER_CHARACTERS := ["character-female-c", "character-male-e", "character-female-a", "character-male-c"]
const SHOULDER_Y := 0.92


func _build_model() -> void:
	var c: Color = Palette.PLAYER_COLORS[slot % Palette.PLAYER_COLORS.size()]
	_model = Node3D.new()
	add_child(_model)
	_look_root = Node3D.new()
	_model.add_child(_look_root)
	_build_look()
	# player-coloured ring on the ground: who is who at a glance
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.52
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	ring.scale = Vector3(1, 0.15, 1)
	ring.position.y = 0.03
	ring.material_override = Mat.flat(c, 0.6)
	add_child(ring)
	# shoulder pole along the facing axis (-Z)
	_pole = Node3D.new()
	_pole.position = Vector3(0.24, SHOULDER_Y, 0)
	_model.add_child(_pole)
	var pole_mesh := Mat.cyl(0.035, 0.035, Balance.POLE_HALF * 2.0 + 0.16, Color("c8a165"), Vector3.ZERO, 6)
	pole_mesh.rotation.x = PI / 2
	_pole.add_child(pole_mesh)
	for i in 2:
		var rope := Node3D.new()
		rope.position = Vector3(0, 0, -Balance.POLE_HALF if i == Carrier.FRONT else Balance.POLE_HALF)
		_pole.add_child(rope)
		var L := Balance.ROPE_LENGTH * 0.85
		for a in 3:
			var ang := TAU * a / 3.0
			var foot := Vector3(cos(ang) * 0.19, -L, sin(ang) * 0.19)
			var strand := Mat.cyl(0.008, 0.008, foot.length(), Color("5a4232"), foot / 2.0, 4)
			strand.basis = Basis(Quaternion(Vector3.DOWN, foot.normalized()))
			rope.add_child(strand)
		var basket := Models.fitted("food-kit", "steamer", 0.46)
		basket.position = Vector3(0, -L - 0.2, 0)
		rope.add_child(basket)
		var items := Node3D.new()
		items.position = Vector3(0, -L - 0.04, 0)
		rope.add_child(items)
		_basket_items.append(items)
		_ropes.append(rope)
	_label = Mat.label3d(display_name, 40, c.lightened(0.35))
	_label.position = Vector3(0, 2.05, 0)
	add_child(_label)


func _build_look() -> void:
	for c in _look_root.get_children():
		c.queue_free()
	_character = CharacterModel.new(character_name, 1.45)
	_look_root.add_child(_character)
	add_hat(_look_root, hat_index)


## Applies a roster look change (profile edited while in the hub).
func set_look(info: Dictionary) -> void:
	var ch := String(info.get("char", character_name))
	var hat := int(info.get("hat", hat_index))
	display_name = String(info.get("name", display_name))
	if ch == character_name and hat == hat_index:
		return
	character_name = ch
	hat_index = hat
	_build_look()


## nón lá (conical hat) sized for the big chibi head, in the profile's colour.
static func add_hat(parent: Node3D, index: int) -> void:
	var c: Color = Profile.HAT_COLORS[clampi(index, 0, Profile.HAT_COLORS.size() - 1)]
	parent.add_child(Mat.cyl(0.0, 0.5, 0.3, c, Vector3(0, 1.5, 0.02), 12))
	parent.add_child(Mat.cyl(0.5, 0.5, 0.025, c.darkened(0.15), Vector3(0, 1.36, 0.02), 12))


func yaw() -> float:
	return _yaw


func planar_velocity() -> Vector2:
	return _vel2


func flags() -> int:
	return (1 if carrier.bracing else 0) | (2 if running else 0) | (4 if stunned > 0.0 else 0)


# ---------------------------------------------------------------- owner simulation
func _physics_process(dt: float) -> void:
	if is_local:
		_simulate(dt)
		_send_acc += dt
		if _send_acc >= 1.0 / NET_SEND_HZ:
			_send_acc = 0.0
			if Net.online:
				_net_state.rpc(global_position, _yaw, carrier.swings[0].theta, carrier.swings[1].theta, flags())
	else:
		_interpolate()
	_update_visuals(dt)


func _read_input() -> Dictionary:
	if bot:
		return bot.decide(self)
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return {"dir": dir, "run": Input.is_action_pressed("run"), "brace": Input.is_action_pressed("brace")}


func _simulate(dt: float) -> void:
	var cmd := {"dir": Vector2.ZERO, "run": false, "brace": false}
	if level.accepting_input() and stunned <= 0.0:
		cmd = _read_input()
	stunned = maxf(0.0, stunned - dt)
	var dir: Vector2 = cmd["dir"]
	carrier.bracing = cmd["brace"]
	running = cmd["run"] and not carrier.bracing and dir.length() > 0.1
	var prev := _vel2
	var desired := Locomotion.step_velocity(prev, dir, running, carrier.bracing, dt, carrier.perks.speed_mult)
	velocity = Vector3(desired.x, velocity.y - 20.0 * dt, desired.y)
	var before := global_position
	move_and_slide()
	if is_on_floor():
		velocity.y = 0.0
	var actual := Vector2(velocity.x, velocity.z)
	# A wall stop is an acceleration the input did not ask for; the arms absorb most of it.
	var a_cmd := (desired - prev) / dt
	var a_wall := (actual - desired) / dt
	var body_accel := a_cmd + a_wall * Balance.WALL_SOFTEN
	_vel2 = actual
	_yaw = Locomotion.step_yaw(_yaw, _vel2, dt, carrier.bracing)
	carrier.tick(_yaw, body_accel, dt)
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	distance += moved
	if running:
		run_time += dt
	if carrier.bracing and dir.length() > 0.1:
		brace_time += dt
	if not bot and Input.is_action_just_pressed("interact") and level.accepting_input():
		interact_pressed.emit(self)


func _on_spilled(basket: int, item_id: String, dir: Vector2) -> void:
	if Game.cli.has("debug"):
		print("[debug] spill b=%d %s ang=%.1f thr=%.1f v=%s pos=%s" % [basket, item_id, carrier.swings[basket].angle_deg(), carrier.threshold_deg(basket), _vel2, global_position])
	level.on_local_spill(self, basket, item_id, dir)


## Called on the owner when a motorbike hits this player.
func apply_hit(dv: Vector2, stun_time: float) -> void:
	carrier.kick(dv)
	_vel2 += dv * 0.6
	velocity = Vector3(_vel2.x, velocity.y, _vel2.y)
	stunned = maxf(stunned, stun_time)


# ---------------------------------------------------------------- replication
@rpc("authority", "call_remote", "unreliable_ordered")
func _net_state(p: Vector3, y: float, tf: Vector2, tb: Vector2, f: int) -> void:
	_snapshots.append([Time.get_ticks_msec() / 1000.0, p, y, tf, tb, f])
	if _snapshots.size() > 20:
		_snapshots.pop_front()


func _interpolate() -> void:
	if _snapshots.is_empty():
		return
	var render_t := Time.get_ticks_msec() / 1000.0 - INTERP_DELAY
	while _snapshots.size() >= 3 and _snapshots[1][0] <= render_t:
		_snapshots.pop_front()
	var a: Array = _snapshots[0]
	var b: Array = _snapshots[1] if _snapshots.size() > 1 else a
	var span: float = maxf(b[0] - a[0], 0.0001)
	var k := clampf((render_t - a[0]) / span, 0.0, 1.0)
	var prev_pos := global_position
	global_position = (a[1] as Vector3).lerp(b[1], k)
	_yaw = lerp_angle(a[2], b[2], k)
	carrier.swings[0].theta = (a[3] as Vector2).lerp(b[3], k)
	carrier.swings[1].theta = (a[4] as Vector2).lerp(b[4], k)
	var f: int = b[5]
	carrier.bracing = (f & 1) != 0
	running = (f & 2) != 0
	stunned = 0.2 if (f & 4) else 0.0
	var dt := get_physics_process_delta_time()
	_vel2 = Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z) / dt


# ---------------------------------------------------------------- visuals
func _update_visuals(dt: float) -> void:
	_model.rotation.y = _yaw
	var speed := _vel2.length()
	_bob += dt * (6.0 + speed * 2.2)
	# the pole bounces with each step
	_pole.position.y = SHOULDER_Y + absf(sin(_bob)) * minf(speed, 4.0) * 0.012
	# Pole tilts toward the heavier basket.
	_pole.rotation.x = clampf(carrier.imbalance_kg() * 0.08, -0.25, 0.25)
	var inv := _model.global_transform.basis.orthonormalized().inverse()
	for i in 2:
		var th: Vector2 = carrier.swings[i].theta
		var dir := Vector3(sin(th.x), 0.0, sin(th.y))
		dir.y = -sqrt(maxf(0.05, 1.0 - dir.x * dir.x - dir.z * dir.z))
		var local_dir := (inv * dir).normalized()
		_ropes[i].basis = Basis(Quaternion(Vector3.DOWN, local_dir)) * Basis(Vector3.RIGHT, -_pole.rotation.x)
	_character.visible = stunned <= 0.0 or fmod(Time.get_ticks_msec() / 90.0, 2.0) < 1.0
	_character.locomote(speed, dt)
	_label.text = display_name + (" · đang núp" if hidden_in_awning else "")


## Rebuild the little item meshes inside each basket after an inventory change.
func refresh_basket_meshes() -> void:
	for i in 2:
		var holder := _basket_items[i]
		for ch in holder.get_children():
			ch.queue_free()
		var items: Array = carrier.baskets[i]
		for j in items.size():
			var m := ItemMesh.make(items[j])
			m.position = Vector3((j - (items.size() - 1) / 2.0) * 0.16, 0.06 + (j % 2) * 0.05, 0)
			holder.add_child(m)


func basket_world_pos(i: int) -> Vector3:
	return _ropes[i].global_position + _ropes[i].global_basis * Vector3(0, -Balance.ROPE_LENGTH, 0)
