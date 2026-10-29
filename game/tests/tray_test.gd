extends Node
## Integration test for the co-op tray (mâm cỗ) on the Chợ Đêm level, run offline with two
## vendors where the second one is driven by setting its position (as a remote peer would be).
## Run: godot --headless --path game res://tests/tray_test.tscn

var level: Node
var fails := 0
var max_tilt := 0.0
var dropped := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Net.start_solo("A")
	Net.roster[2] = {"name": "B", "slot": 1}
	level = load("res://world/level.gd").new()
	level.name = "Level"
	level.setup(3, 1234, [1, 2])
	add_child(level)
	for _i in 5:
		await get_tree().physics_frame
	var tray: CoopTray = level.hazards.tray
	var a: Player = level.get_player(1)
	var b: Player = level.get_player(2)

	# 1) Gentle carry along the avenue to the wedding table -> delivered.
	var start: Vector3 = tray.home
	_place(a, b, start, 0.0)
	tray.host_grab(1)
	tray.host_grab(2)
	check(tray.state == CoopTray.TrayState.CARRIED, "two vendors pick up the tray")
	var route := [Vector3(start.x, 0, start.z), Vector3(46.0, 0, start.z), Vector3(46.0, 0, 5.0)]
	var money_before: int = level.shift.money
	await _walk(a, b, route, 2.6, func(): max_tilt = maxf(max_tilt, tray.tilt_deg))
	for _i in 30:
		await get_tree().physics_frame
	check(level.shift.stats["trays"] == 1 and level.shift.money == money_before + 120, "careful walk delivers the tray (+120k), peak tilt %.1f° (stats %s, money %d)" % [max_tilt, level.shift.stats, level.shift.money])

	# 2) Jerky carry (sudden 6 m/s dash) -> tray drops.
	for _i in 200:
		await get_tree().physics_frame
	check(tray.state == CoopTray.TrayState.ON_TABLE, "tray respawns on its table")
	_place(a, b, tray.home, 0.0)
	tray.host_grab(1)
	tray.host_grab(2)
	await _walk(a, b, [Vector3(tray.home.x, 0, tray.home.z), Vector3(tray.home.x + 14.0, 0, tray.home.z)], 7.0, func(): dropped = dropped or tray.state == CoopTray.TrayState.COOLDOWN)
	check(dropped, "dashing with the tray makes it fall")

	# 3) A lone vendor cannot keep the tray: the join window expires.
	for _i in 420:
		await get_tree().physics_frame
	tray.host_grab(1)
	for _i in int((Balance.COOP_JOIN_WINDOW + 0.5) * 60):
		await get_tree().physics_frame
	check(tray.state == CoopTray.TrayState.ON_TABLE, "without a partner the tray goes back after %.0f s" % Balance.COOP_JOIN_WINDOW)

	print("\ntray test: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(1 if fails > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL ", what)


func _place(a: Player, b: Player, centre: Vector3, _yaw: float) -> void:
	a.global_position = Vector3(centre.x - 1.2, 0, centre.z + 1.2)
	b.global_position = Vector3(centre.x + 1.2, 0, centre.z + 1.2)


## Moves both carriers along waypoints at a given speed with accel-limited velocity.
func _walk(a: Player, b: Player, route: Array, speed: float, probe: Callable) -> void:
	var dt := 1.0 / 60.0
	var pos: Vector3 = route[0]
	var v := Vector3.ZERO
	for i in range(1, route.size()):
		var goal: Vector3 = route[i]
		while pos.distance_to(goal) > 0.2:
			var want := (goal - pos).normalized() * speed
			v = v + (want - v).limit_length(Balance.WALK_ACCEL * dt * (3.0 if speed > 5.0 else 1.0))
			pos += v * dt
			_place(a, b, pos, 0.0)
			await get_tree().physics_frame
			probe.call()
