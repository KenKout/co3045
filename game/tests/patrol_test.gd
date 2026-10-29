extends Node
## Integration test for the ward-patrol AI (FSM + view cone + line of sight + A* chase).
## Run: godot --headless --path game res://tests/patrol_test.tscn

var level: Node
var fails := 0
var states: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Net.start_solo("A")
	level = load("res://world/level.gd").new()
	level.name = "Level"
	level.setup(3, 99, [1])
	add_child(level)
	for _i in 5:
		await get_tree().physics_frame
	var p: Player = level.get_player(1)
	var patrol: Patrol = level.hazards.patrols[0]
	patrol.state_entered.connect(func(_pt, s): states.append(s))

	# Freeze the patrol at the west end of the avenue, looking east (+x).
	patrol.global_position = Levels.tile_to_world(3, 7)
	patrol._yaw = Locomotion.yaw_of(Vector2(1, 0))
	patrol.fsm.go(&"patrol")

	# 1) Empty-handed vendor straight ahead is ignored.
	p.carrier.clear()
	p.global_position = Levels.tile_to_world(6, 7)
	check(not patrol._perceive_target(p), "vendor with empty baskets is ignored")

	# 2) Carrying goods in the cone with clear line of sight -> seen.
	p.carrier.baskets = [["banh_mi"], []]
	check(patrol._perceive_target(p), "vendor carrying goods inside the view cone is seen")

	# 3) Behind the patrol (outside the cone, beyond the 'close' radius) -> not seen.
	p.global_position = patrol.global_position + Vector3(-4.0, 0, 0)
	check(not patrol._perceive_target(p), "vendor behind the patrol is not seen")

	# 4) Line of sight blocked by a building block.
	patrol.global_position = Levels.tile_to_world(6, 8)
	patrol._yaw = Locomotion.yaw_of(Vector2(0, 1))  # facing south, towards the block at rows 9-11
	p.global_position = Levels.tile_to_world(6, 12)
	check(not patrol._perceive_target(p), "building between patrol and vendor blocks sight")

	# 5) Standing under an awning hides the vendor.
	patrol.global_position = Levels.tile_to_world(5, 7)
	patrol._yaw = Locomotion.yaw_of(Vector2(-1, 0))
	p.global_position = Levels.tile_to_world(2, 7)  # 'H' tile
	await get_tree().physics_frame
	check(p.hidden_in_awning and not patrol._perceive_target(p), "vendor under an awning is hidden")

	# 6) Full loop: vendor in plain sight -> suspicious -> chase -> catch (goods confiscated).
	patrol.global_position = Levels.tile_to_world(3, 6)
	patrol._yaw = Locomotion.yaw_of(Vector2(1, 0))
	patrol.fsm.go(&"patrol")
	p.global_position = Levels.tile_to_world(9, 6)
	p.carrier.baskets = [["banh_mi", "trung"], ["banh_mi"]]
	level.broadcast_inventory(p)
	var t := 0.0
	while t < 8.0 and level.shift.catches == 0:
		p.global_position = Levels.tile_to_world(9, 6)  # vendor stands still
		await get_tree().physics_frame
		t += 1.0 / 60.0
	check(states.has(&"suspicious") and states.has(&"chase"), "FSM went patrol -> suspicious -> chase: %s" % str(states))
	check(level.shift.catches == 1 and p.carrier.total_items() == 0, "patrol caught the vendor in %.1f s and confiscated the goods" % t)
	check(patrol.fsm.is_in(&"cooldown"), "patrol enters cooldown after a catch")

	print("\npatrol test: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(1 if fails > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL ", what)
