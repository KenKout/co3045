class_name CoopTray
extends Node3D
## Mâm cỗ: a large tray two vendors carry together. Host-authoritative.
##
## The tray is a point mass tied to the midpoint of the two carriers' hands by a
## spring-damper:   x'' = K (m - x) - D (x' - m')
## Its lag behind the midpoint tilts it: tilt = atan(|m - x| / 1 m). Above the item's
## spill angle, or if the carriers drift further apart than COOP_SNAP_DIST, it drops.

enum TrayState { ON_TABLE, WAITING, CARRIED, COOLDOWN }

var state := TrayState.ON_TABLE
var holder_a := 0
var holder_b := 0
var home := Vector3.ZERO
var vel := Vector3.ZERO
var tilt_deg := 0.0
var wait_left := 0.0
var cooldown_left := 0.0
var _snap_to_mid := false
var _prev_mid := Vector3.ZERO

var _visual: Node3D
var _poles: Array[MeshInstance3D] = []
var _hint: Label3D
var _net_pos := Vector3.ZERO


func setup(pos: Vector3) -> void:
	name = "Tray"
	home = pos + Vector3(0, 0.95, 0)
	position = home
	_net_pos = home


func _ready() -> void:
	var table := Node3D.new()
	table.top_level = true
	add_child(table)
	table.global_position = home - Vector3(0, 0.95, 0)
	var t_model := Models.fitted("furniture-kit", "tableCrossCloth", 1.8)
	table.add_child(t_model)
	var body := StaticBody3D.new()
	body.collision_layer = MapBuilder.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, 0.9, 1.2)
	cs.shape = bs
	cs.position.y = 0.45
	body.add_child(cs)
	table.add_child(body)
	var sign := Mat.label3d("Mâm cỗ · cần 2 người", 38, Color("ffd166"), Color("7a1f17"))
	sign.position = Vector3(0, 2.3, 0)
	table.add_child(sign)
	_visual = Node3D.new()
	add_child(_visual)
	var plate := Models.fitted("food-kit", "plate", 1.1)
	_visual.add_child(plate)
	var dishes := [["pot-stew", 0.38, Vector3(0.2, 0.03, 0.12)], ["cake", 0.36, Vector3(-0.22, 0.03, 0.1)],
		["dim-sum", 0.14, Vector3(0.0, 0.03, -0.25)], ["rice-ball", 0.12, Vector3(0.18, 0.03, -0.22)],
		["bowl", 0.24, Vector3(-0.2, 0.03, -0.2)]]
	for d in dishes:
		var m := Models.fitted("food-kit", d[0], d[1])
		m.position = d[2]
		_visual.add_child(m)
	for i in 2:
		var pole := Mat.cyl(0.03, 0.03, 1.0, Color("c8a165"), Vector3.ZERO, 5)
		pole.top_level = true
		pole.visible = false
		add_child(pole)
		_poles.append(pole)
	_hint = Mat.label3d("", 34, Palette.CREAM, Palette.INK)
	_hint.position = Vector3(0, 1.0, 0)
	add_child(_hint)


func is_holder(peer: int) -> bool:
	return (state == TrayState.WAITING and holder_a == peer) or (state == TrayState.CARRIED and (holder_a == peer or holder_b == peer))


# ---------------------------------------------------------------- host logic
## Returns a short message for the HUD toast, or "" if nothing happened.
func host_grab(peer: int) -> String:
	match state:
		TrayState.ON_TABLE:
			state = TrayState.WAITING
			holder_a = peer
			wait_left = Balance.COOP_JOIN_WINDOW
			return "Gọi bạn cùng khiêng mâm!"
		TrayState.WAITING:
			if peer != holder_a:
				state = TrayState.CARRIED
				holder_b = peer
				vel = Vector3.ZERO
				_snap_to_mid = true
				return "Khiêng mâm tới tiệc cưới. Đi chậm thôi!"
	return ""


## Host step. Returns "dropped", "timeout", "ready" or "".
func host_step(dt: float, pa: Player, pb: Player) -> String:
	match state:
		TrayState.WAITING:
			wait_left -= dt
			if pa:
				position = position.lerp(pa.global_position + Vector3(0, 1.1, 0), minf(1.0, dt * 6.0))
			if wait_left <= 0.0 or pa == null:
				_reset()
				return "timeout"
		TrayState.CARRIED:
			if pa == null or pb == null:
				return _drop()
			var ha := pa.global_position + Vector3(0, 1.1, 0)
			var hb := pb.global_position + Vector3(0, 1.1, 0)
			var mid := (ha + hb) * 0.5
			if _snap_to_mid:
				# The second carrier lifts their side: the tray starts level between both hands.
				_snap_to_mid = false
				position = mid
				_prev_mid = mid
			# Damping acts on the velocity relative to the hands, not on absolute velocity,
			# otherwise a tray carried at constant speed would trail behind.
			var mid_vel := (mid - _prev_mid) / dt
			_prev_mid = mid
			var acc := (mid - position) * Balance.COOP_SPRING - (vel - mid_vel) * Balance.COOP_DAMP
			vel += acc * dt
			position += vel * dt
			var lag := Vector2(position.x - mid.x, position.z - mid.z).length()
			tilt_deg = rad_to_deg(atan(lag / 1.0))
			if tilt_deg > Balance.ITEMS["mam"]["spill_deg"] or ha.distance_to(hb) > Balance.COOP_SNAP_DIST:
				return _drop()
		TrayState.COOLDOWN:
			cooldown_left -= dt
			if cooldown_left <= 0.0:
				_reset()
				return "ready"
	return ""


func _drop() -> String:
	state = TrayState.COOLDOWN
	cooldown_left = 6.0
	holder_a = 0
	holder_b = 0
	return "dropped"


func host_delivered() -> void:
	state = TrayState.COOLDOWN
	cooldown_left = 2.0
	holder_a = 0
	holder_b = 0
	position = home


func _reset() -> void:
	state = TrayState.ON_TABLE
	holder_a = 0
	holder_b = 0
	position = home
	vel = Vector3.ZERO
	tilt_deg = 0.0


# ---------------------------------------------------------------- replication & visuals
func set_net(s: int, p: Vector3, tilt: float, a: int, b: int) -> void:
	state = s as TrayState
	_net_pos = p
	tilt_deg = tilt
	holder_a = a
	holder_b = b


func _process(dt: float) -> void:
	if not multiplayer.is_server():
		position = position.lerp(_net_pos, minf(1.0, dt * 14.0))
	_visual.visible = state != TrayState.COOLDOWN
	var lvl := get_parent()
	var holders := [holder_a, holder_b] if state == TrayState.CARRIED else ([holder_a] if state == TrayState.WAITING else [])
	for i in 2:
		_poles[i].visible = i < holders.size()
		if i < holders.size():
			var p: Player = lvl.get_player(holders[i])
			if p:
				var hand := p.global_position + Vector3(0, 1.1, 0)
				var mid := (hand + global_position) * 0.5
				var span := hand - global_position
				_poles[i].global_position = mid
				if span.length() > 0.05:
					_poles[i].global_basis = Basis(Quaternion(Vector3.UP, span.normalized())) * Basis.from_scale(Vector3(1, span.length(), 1))
	_visual.rotation.x = deg_to_rad(tilt_deg) * 0.6
	match state:
		TrayState.WAITING:
			_hint.text = "Chờ người thứ hai bấm E..."
		TrayState.CARRIED:
			_hint.text = "Nghiêng %d°/%d°" % [int(tilt_deg), int(Balance.ITEMS["mam"]["spill_deg"])]
		_:
			_hint.text = ""
