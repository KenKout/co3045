extends Node
## Hazards and the co-op tray: spawns motorbikes, traffic lights, patrols and dogs, runs their
## AI on the host, resolves hits / catches / bites, sends wind gusts, and replicates poses to
## peers at 20 Hz.

const SNAPSHOT_HZ := 20.0
const BIKE_COLORS := [Color("d62828"), Color("1d3557"), Color("f4a261"), Color("2a9d8f"), Color("e9c46a"), Color("6d597a")]

var level: Node
var bikes: Array[Motorbike] = []
var patrols: Array[Patrol] = []
var tray: CoopTray = null
var dogs: Array[Dog] = []
## Traffic lights (Ngã Tư): true while bikes must stop at the crossings.
var red := false
var _signal_t := 0.0
var _signal_lamps: Array[MeshInstance3D] = []
var _gust_t := 0.0

var _snap_acc := 0.0
var _hit_cd := {}  # peer -> seconds


func _ready() -> void:
	var cfg: Dictionary = level.cfg
	var w: float = level.map[0].length() * Balance.TILE
	var i := 0
	for lane in cfg["bikes"]:
		var z := (float(lane[0]) + 0.5) * Balance.TILE
		for k in int(lane[3]):
			var b := Motorbike.new()
			var x: float = lerpf(-4.0, w + 4.0, (k + 0.5) / float(lane[3])) + level.rng.randf_range(-3.0, 3.0)
			b.setup(i, z, int(lane[1]), float(lane[2]) * level.rng.randf_range(0.9, 1.1), x, Vector2(-8.0, w + 8.0), BIKE_COLORS[i % BIKE_COLORS.size()])
			b.honked.connect(_on_honk)
			level.entities.add_child(b)
			bikes.append(b)
			i += 1
	var j := 0
	for route in cfg["patrols"]:
		var p := Patrol.new()
		p.setup(j, level, level.nav, route)
		p.caught.connect(_on_caught)
		p.state_entered.connect(_on_patrol_state)
		level.entities.add_child(p)
		patrols.append(p)
		j += 1
	var k := 0
	for y in level.map.size():
		for x in level.map[y].length():
			if level.map[y][x] == "g":
				var d := Dog.new()
				d.setup(k, Levels.tile_to_world(x, y), level)
				d.barked.connect(_on_bark)
				d.bit.connect(_on_bite)
				level.entities.add_child(d)
				dogs.append(d)
				k += 1
	if cfg.has("signals"):
		_build_signals(cfg["signals"])
	_gust_t = Balance.GUST_EVERY * level.rng.randf_range(0.6, 1.4)
	for y in level.map.size():
		var x: int = level.map[y].find("m")
		if x >= 0:
			tray = CoopTray.new()
			tray.setup(Levels.tile_to_world(x, y))
			level.add_child(tray)
	if tray and level.wedding and level.players.size() >= 2:
		level.wedding.set_order({"mam": 1}, {"mam": 1}, 1.0, 1.0)


func tray_holds(peer: int) -> bool:
	return tray != null and tray.is_holder(peer)


func _physics_process(dt: float) -> void:
	if not multiplayer.is_server() or not level.shift.is_running():
		return
	for peer in _hit_cd.keys():
		_hit_cd[peer] = maxf(0.0, _hit_cd[peer] - dt)
	_step_signals(dt)
	_step_bikes(dt)
	for p in patrols:
		p.ai_step(dt)
	for d in dogs:
		d.ai_step(dt)
	_step_gusts(dt)
	if tray:
		_step_tray(dt)
	_snap_acc += dt
	if _snap_acc >= 1.0 / SNAPSHOT_HZ:
		_snap_acc = 0.0
		_send_snapshot()


# ---------------------------------------------------------------- motorbikes
func _step_bikes(dt: float) -> void:
	var players: Array = level.players_list()
	for b in bikes:
		var obstacles := []
		for p in players:
			if absf(p.global_position.z - b.lane_z) < 1.1:
				obstacles.append([p.global_position.x, true])
		for o in bikes:
			if o != b and o.lane_z == b.lane_z:
				obstacles.append([o.position.x, false])
		if red:
			# Stop before each crossing ahead, unless already too close to brake comfortably.
			for cx in level.cfg["signals"]["crossings"]:
				var stop: float = float(cx) - b.dir * 3.2
				var gap: float = (stop - b.position.x) * b.dir
				if gap > b.speed * b.speed / (2.0 * Balance.BIKE_BRAKE_DECEL) + 0.6:
					obstacles.append([stop, false])
		b.ai_step(dt, obstacles)
		for p in players:
			var dx: float = p.global_position.x - b.position.x
			var dz: float = p.global_position.z - b.lane_z
			if absf(dx) < Balance.BIKE_HIT_RADIUS and absf(dz) < 0.75 and b.speed > Balance.BIKE_HIT_MIN_SPEED and _hit_cd.get(p.peer_id, 0.0) <= 0.0:
				_hit_cd[p.peer_id] = 1.2
				level.shift.stats["hits"] += 1
				level.shift.credit(p.peer_id, "hits")
				var side := signf(dz) if absf(dz) > 0.05 else 1.0
				var dv := Vector2(b.dir * 0.5, side).normalized() * Balance.BIKE_KNOCK_SPEED * clampf(b.speed / 6.0, 0.5, 1.2)
				_player_hit.rpc(p.peer_id, dv, p.global_position)
				if Game.cli.has("debug"):
					print("[debug] bike hit peer=%d speed=%.1f" % [p.peer_id, b.speed])
				if tray_holds(p.peer_id):
					_tray_dropped()


func _on_honk(b: Motorbike) -> void:
	_honk_fx.rpc(b.position)


@rpc("authority", "call_local", "reliable")
func _honk_fx(_pos: Vector3) -> void:
	Audio.play("honk", 0.1, -3.0)


@rpc("authority", "call_local", "reliable")
func _player_hit(peer: int, dv: Vector2, pos: Vector3) -> void:
	Audio.play("bonk")
	Fx.float_text(level.entities, "Bị xe quẹt!", pos + Vector3(0, 2.2, 0), Color("ffab91"), 46)
	var p: Player = level.get_player(peer)
	if p and p == level.local_player():
		p.apply_hit(dv, Balance.STUN_HIT)
		level.camera.add_trauma(0.6)


# ---------------------------------------------------------------- traffic lights
func _build_signals(sig: Dictionary) -> void:
	var h: int = level.map.size()
	for cx in sig["crossings"]:
		var y := 0
		while y < h:
			if level.map[y][0] == "=":
				# a pole on each kerb of this road, lamp facing the camera
				for side in [-1, 2]:
					var z: float = (y + (0 if side < 0 else 2)) * Balance.TILE + side * 0.3
					var pole := Node3D.new()
					pole.position = Vector3(float(cx) + 2.4, 0, z)
					level.entities.add_child(pole)
					pole.add_child(Mat.cyl(0.06, 0.06, 2.6, Color("3a3a3a"), Vector3(0, 1.3, 0), 6))
					pole.add_child(Mat.box(Vector3(0.3, 0.55, 0.22), Color("222222"), Vector3(0, 2.75, 0)))
					var lamp := Mat.sphere(0.11, Color("4caf50"), Vector3(0, 2.75, 0.13), 8, 3.0)
					pole.add_child(lamp)
					_signal_lamps.append(lamp)
				y += 2
			else:
				y += 1
	_apply_signal()


func _step_signals(dt: float) -> void:
	if not level.cfg.has("signals"):
		return
	var sig: Dictionary = level.cfg["signals"]
	_signal_t += dt
	if _signal_t >= float(sig["red"] if red else sig["green"]):
		_signal_t = 0.0
		_set_signal.rpc(not red)


@rpc("authority", "call_local", "reliable")
func _set_signal(is_red: bool) -> void:
	red = is_red
	_apply_signal()
	Audio.play("signal", 0.02, -10.0)
	if level.hud:
		level.hud.toast("Đèn đỏ: xe dừng, sang đường!" if red else "Đèn xanh: xe chạy", Palette.LEAF if red else Palette.DANGER)


func _apply_signal() -> void:
	for l in _signal_lamps:
		l.material_override = Mat.flat(Color("e53935") if red else Color("4caf50"), 3.0)


# ---------------------------------------------------------------- wind gusts (rain, shower)
func _step_gusts(dt: float) -> void:
	if not level.gusty():
		return
	_gust_t -= dt
	if _gust_t > 0.0:
		return
	_gust_t = Balance.GUST_EVERY * level.rng.randf_range(0.6, 1.4)
	var a: float = level.rng.randf() * TAU
	_gust.rpc(Vector2(cos(a), sin(a)) * Balance.GUST_KICK)


@rpc("authority", "call_local", "reliable")
func _gust(dv: Vector2) -> void:
	var p: Player = level.local_player()
	if p:
		p.carrier.kick(dv)
		level.camera.add_trauma(0.15)
	if level.hud:
		level.hud.toast("Gió giật!", Palette.INK_SOFT)


# ---------------------------------------------------------------- dogs
func _on_bark(d: Dog) -> void:
	var heard := false
	for p in patrols:
		heard = p.hear(d.global_position) or heard
	_bark_fx.rpc(d.global_position, heard)


@rpc("authority", "call_local", "reliable")
func _bark_fx(pos: Vector3, heard: bool) -> void:
	Audio.play("bark", 0.08)
	Fx.float_text(level.entities, "Gâu gâu!", pos + Vector3(0, 1.6, 0), Color("ffd166"), 50)
	if heard and level.hud:
		level.hud.toast("Chó sủa: dân phòng đang tới xem!", Palette.DANGER)


func _on_bite(d: Dog, p: Player) -> void:
	level.shift.stats["bitten"] += 1
	level.shift.credit(p.peer_id, "bitten")
	var to := Vector2(p.global_position.x - d.global_position.x, p.global_position.z - d.global_position.z)
	var dv := to.normalized() * Balance.DOG_BITE_KICK if to.length() > 0.01 else Vector2(0, Balance.DOG_BITE_KICK)
	var stolen := p.carrier.remove_item("banh_mi")
	if stolen:
		level.broadcast_inventory(p)
	_bite_fx.rpc(p.peer_id, dv, p.global_position, stolen)
	if tray_holds(p.peer_id):
		_tray_dropped()


@rpc("authority", "call_local", "reliable")
func _bite_fx(peer: int, dv: Vector2, pos: Vector3, stolen: bool) -> void:
	Audio.play("bonk", 0.1)
	Fx.float_text(level.entities, "Chó tha mất bánh mì!" if stolen else "Bị chó đớp!", pos + Vector3(0, 2.2, 0), Color("ffab91"), 46)
	var p: Player = level.get_player(peer)
	if p and p == level.local_player():
		p.apply_hit(dv, Balance.DOG_BITE_STUN)
		level.camera.add_trauma(0.45)


# ---------------------------------------------------------------- patrols
func _on_patrol_state(p: Patrol, state: StringName) -> void:
	if state == &"chase":
		_patrol_fx.rpc("whistle", p.global_position, "Đứng lại!")


@rpc("authority", "call_local", "reliable")
func _patrol_fx(sfx: String, pos: Vector3, text: String) -> void:
	Audio.play(sfx, 0.05)
	Fx.float_text(level.entities, text, pos + Vector3(0, 2.6, 0), Color("ff6b5b"), 50)


func _on_caught(_patrol: Patrol, pl: Player) -> void:
	if tray_holds(pl.peer_id):
		_tray_dropped()
	pl.carrier.clear()
	level.broadcast_inventory(pl)
	level.shift.credit(pl.peer_id, "caught")
	level.shift.add_money(-Balance.CATCH_FINE)
	_caught_fx.rpc(pl.peer_id, pl.global_position)
	level.shift.register_catch()


@rpc("authority", "call_local", "reliable")
func _caught_fx(peer: int, pos: Vector3) -> void:
	Audio.play("caught", 0.0)
	Fx.float_text(level.entities, "Bị tịch thu! -%s" % Balance.format_money(Balance.CATCH_FINE), pos + Vector3(0, 2.4, 0), Color("ff6b5b"), 50)
	var p: Player = level.get_player(peer)
	if p and p == level.local_player():
		p.stunned = Balance.STUN_CAUGHT
		level.camera.add_trauma(0.7)
		level.hud.toast("Bị dân phòng bắt: mất hết hàng trong thúng", Palette.DANGER)


# ---------------------------------------------------------------- co-op tray
func tray_interaction(p: Player) -> Dictionary:
	if tray == null:
		return {}
	var near_table: bool = level._dist2d(p.global_position, tray.home) < Balance.INTERACT_RADIUS + 0.5
	var near_tray: bool = level._dist2d(p.global_position, tray.global_position) < Balance.INTERACT_RADIUS + 1.0
	match tray.state:
		CoopTray.TrayState.ON_TABLE:
			if near_table:
				if level.players.size() < 2:
					return {"kind": "none", "text": "Mâm cỗ cần 2 người chơi"}
				return {"kind": "tray", "text": "Nhấc mâm cỗ"}
		CoopTray.TrayState.WAITING:
			if near_tray and tray.holder_a != p.peer_id:
				return {"kind": "tray", "text": "Khiêng mâm cùng bạn"}
	return {}


func request_tray() -> void:
	_req_tray.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _req_tray() -> void:
	if not multiplayer.is_server() or tray == null or level.players.size() < 2:
		return
	var sid: int = level._sender()
	var msg := tray.host_grab(sid)
	if msg != "":
		_tray_msg.rpc(msg, false)


func _step_tray(dt: float) -> void:
	var pa: Player = level.get_player(tray.holder_a) if tray.holder_a != 0 else null
	var pb: Player = level.get_player(tray.holder_b) if tray.holder_b != 0 else null
	var ev := tray.host_step(dt, pa, pb)
	match ev:
		"dropped":
			_tray_msg.rpc("Mâm cỗ đổ rồi!", true)
			level.shift.stats["spilled"] += 1
			level.shift.stats["goods_cost"] += Balance.item_cost("mam")
		"timeout":
			_tray_msg.rpc("Không ai khiêng cùng, mâm được đặt lại", false)
	if tray.state == CoopTray.TrayState.CARRIED and level.wedding:
		if level._dist2d(tray.global_position, level.wedding.global_position) < 2.6:
			var pay := Balance.order_pay({"mam": 1}, 1.0)
			level.shift.add_money(pay)
			level.shift.stats["trays"] += 1
			for holder in [tray.holder_a, tray.holder_b]:
				level.shift.credit(holder, "trays")
				level.shift.credit(holder, "earned", pay / 2)
			level.shift.stats["orders"] += 1
			level.shift.stats["goods_cost"] += Balance.item_cost("mam")
			tray.host_delivered()
			level.fx_all("deliver", level.wedding.global_position + Vector3(0, 2.4, 0), "+" + Balance.format_money(pay), Palette.LEAF_LIGHT)
			_tray_msg.rpc("Tiệc cưới nhận mâm cỗ!", false)


func _tray_dropped() -> void:
	if tray and tray.state == CoopTray.TrayState.CARRIED:
		tray._drop()
		_tray_msg.rpc("Mâm cỗ đổ rồi!", true)
		level.shift.stats["spilled"] += 1
		level.shift.stats["goods_cost"] += Balance.item_cost("mam")


@rpc("authority", "call_local", "reliable")
func _tray_msg(msg: String, bad: bool) -> void:
	if bad:
		Audio.play("tray_drop")
		Debris.spawn(level.entities, "mam", tray.global_position, Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1)))
		level.camera.add_trauma(0.5)
	level.hud.toast(msg, Palette.DANGER if bad else Palette.INK)


# ---------------------------------------------------------------- replication
func _send_snapshot() -> void:
	if not Net.online:
		return
	var f := PackedFloat32Array()
	for b in bikes:
		f.append_array([b.position.x, b.speed])
	for p in patrols:
		f.append_array([p.global_position.x, p.global_position.z, p.yaw(), float(p.state_code())])
	for d in dogs:
		f.append_array([d.global_position.x, d.global_position.z, d._yaw, float(d.state), d._attack])
	for c in level.customers:
		f.append_array(c.net_pose())
	var ints := PackedInt32Array()
	if tray:
		f.append_array([tray.global_position.x, tray.global_position.y, tray.global_position.z, tray.tilt_deg])
		ints.append_array([tray.state, tray.holder_a, tray.holder_b])
	_snapshot.rpc(f, ints)


@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(f: PackedFloat32Array, ints: PackedInt32Array) -> void:
	var k := 0
	for b in bikes:
		if k + 1 >= f.size():
			return
		b.set_net_pose(f[k], f[k + 1])
		k += 2
	for p in patrols:
		if k + 3 >= f.size():
			return
		p.set_net_pose(Vector3(f[k], 0, f[k + 1]), f[k + 2], int(f[k + 3]))
		k += 4
	for d in dogs:
		if k + 4 >= f.size():
			return
		d.set_net_pose(Vector3(f[k], 0, f[k + 1]), f[k + 2], int(f[k + 3]), f[k + 4] > 0.0)
		k += 5
	for c in level.customers:
		if k + 2 >= f.size():
			return
		c.set_net_pose(Vector3(f[k], 0, f[k + 1]), f[k + 2])
		k += 3
	if tray and k + 3 < f.size() and ints.size() >= 3:
		tray.set_net(ints[0], Vector3(f[k], f[k + 1], f[k + 2]), f[k + 3], ints[1], ints[2])
