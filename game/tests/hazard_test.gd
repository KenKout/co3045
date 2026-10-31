extends Node
## Integration test for phase 3 hazards on real levels:
##  - Hẻm Sâu: a vendor tiptoeing (bracing) past a sleeping dog leaves it asleep; running past
##    wakes it, it barks, and the patrol within earshot leaves its round to search.
##  - Ngã Tư: on red, bikes stop before the crossings; R loads the back basket, Q moves goods.
## Run: godot --headless res://tests/hazard_test.tscn -- --save=<tmp>

var fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _level(id: int) -> Node:
	Net.start_solo("T")
	Game.cli["no-events"] = "1"
	var level: Node = load("res://world/level.gd").new()
	level.name = "Level"
	level.setup(id, 7, [1], {}, "sun")
	add_child(level)
	await _frames(5)
	return level


func _run() -> void:
	var level := await _level(5)
	var p: Player = level.get_player(1)
	var dog: Dog = level.hazards.dogs[0]
	var patrol: Patrol = level.hazards.patrols[0]
	p.carrier.baskets = [["banh_mi"], ["banh_mi"]]
	check(dog.state == Dog.DogState.SLEEP, "dog starts asleep")
	# tiptoe past: brace speed (1.8 m/s) is under the wake threshold
	var dir := Vector3(1, 0, 0)
	p.global_position = dog.global_position - dir * 3.0
	p.bot = _pilot(Vector2(1, 0), false, true)
	await _frames(150)
	check(dog.state == Dog.DogState.SLEEP, "bracing past a sleeping dog does not wake it (dist %.1f)" % p.global_position.distance_to(dog.global_position))
	# keep the patrol far from the dog first, then run past
	patrol.global_position = dog.global_position + Vector3(8, 0, 6)
	patrol.fsm.go(&"patrol")
	var states := []
	patrol.state_entered.connect(func(_pt, s): states.append(s))
	p.global_position = dog.global_position - dir * 3.0
	p.bot = _pilot(Vector2(1, 0), true, false)
	var woke := false
	for _i in 120:
		await get_tree().physics_frame
		woke = woke or dog.state != Dog.DogState.SLEEP
	check(woke, "running past wakes the dog")
	check(states.has(&"search") or states.has(&"chase"), "the bark draws the patrol off its round: %s" % str(states))
	level.queue_free()
	await _frames(3)

	level = await _level(4)
	var hz: Node = level.hazards
	hz._set_signal(true)
	for b in hz.bikes:
		b.speed = b.cruise
	await _frames(240)
	var stopped := 0
	for b in hz.bikes:
		if b.speed < 0.3:
			stopped += 1
	check(hz.red and stopped >= hz.bikes.size() / 2, "on red most bikes stop at the crossings (%d / %d)" % [stopped, hz.bikes.size()])
	var on_zebra := 0
	for b in hz.bikes:
		for cx in level.cfg["signals"]["crossings"]:
			if absf(b.position.x - float(cx)) < 1.8 and b.speed < 0.3:
				on_zebra += 1
	check(on_zebra == 0, "no bike waits on a zebra crossing")
	hz._set_signal(false)
	await _frames(120)
	var moving := 0
	for b in hz.bikes:
		if b.speed > 2.0:
			moving += 1
	check(moving >= hz.bikes.size() / 2, "on green they drive off again (%d moving)" % moving)
	# R at a stall loads into the back basket; Q (standing still) moves one item across
	var v: Player = level.get_player(1)
	v.bot = null
	v.carrier.clear()
	var stall: Node3D = level.stalls[0]
	v.global_position = stall.global_position + Vector3(0, 0, 1.2)
	await _frames(3)
	level._on_load_back_pressed(v)
	level._on_load_back_pressed(v)
	await _frames(3)
	check(v.carrier.baskets[1].size() == 2 and v.carrier.baskets[0].is_empty(), "R loads into the back basket: %s" % str(v.carrier.baskets))
	v.start_shift()
	await _frames(int(Balance.SHIFT_TIME * 60) + 10)
	check(v.carrier.baskets[0].size() == 1 and v.carrier.baskets[1].size() == 1, "Q moves one item to the front after %.1f s: %s" % [Balance.SHIFT_TIME, str(v.carrier.baskets)])
	# C swaps shoulders; F lures nearby customers into ordering
	v.carrier.baskets = [["dua"], ["dua", "trung"]]
	v.refresh_basket_meshes()
	v.start_swap()
	await _frames(int(Balance.SWAP_TIME * 60) + 10)
	check(v.carrier.baskets[0] == ["dua", "trung"] and v.carrier.baskets[1] == ["dua"], "C swaps the front and back baskets: %s" % str(v.carrier.baskets))
	var near: Customer = null
	for c in level.customers:
		if not c.passerby and not c.has_order():
			near = c
			break
	if near:
		v.global_position = near.global_position + Vector3(2.0, 0, 0)
		near.next_order_in = 60.0
		await _frames(2)
		v.start_call()
		await _frames(6)
		check(near.next_order_in <= Balance.CALL_ORDER_IN.y, "F (rao) makes a nearby idle customer order soon (%.1f s)" % near.next_order_in)
		check(v.call_cooldown > 0.0, "crying out has a cooldown")
	print("hazard test: %s" % ("PASS" if fails == 0 else "FAIL"))
	get_tree().quit(1 if fails > 0 else 0)


## Fixed input for the vendor (stands in for the keyboard).
class _Pilot extends Node:
	var cmd := {}
	func _init(d: Vector2, run: bool, brace: bool) -> void:
		cmd = {"dir": d, "run": run, "brace": brace}
	func decide(_p) -> Dictionary:
		return cmd


func _pilot(d: Vector2, run: bool, brace: bool) -> Node:
	var n := _Pilot.new(d, run, brace)
	add_child(n)
	return n
