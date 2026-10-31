extends Node
## Integration test of the day loop through the real main scene:
## hub (morning) -> gate opens the level picker -> shift -> result (profile + world recorded)
## -> hub (evening, gate closed) -> sleep on the cot -> next morning. Wardrobe opens the profile.
## Run with a throwaway save: godot --headless res://tests/hub_test.tscn -- --save=/tmp/x.json

var _fails := 0
var _main: Node


func check(cond: bool, what: String) -> void:
	if cond:
		print("ok   ", what)
	else:
		_fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	if Save.path == Save.PATH:
		print("FAIL: refusing to run on the real save; pass -- --save=<tmp path>")
		get_tree().quit(1)
		return
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(5)
	await _run()
	print("hub test: %s" % ("PASS" if _fails == 0 else "FAIL"))
	get_tree().quit(1 if _fails > 0 else 0)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _put_next_to(kind: String) -> Player:
	var hub: Node = Game.hub
	var p: Player = hub.local_player()
	for f in hub.fixtures:
		if f.kind == kind:
			p.global_position = f.global_position + Vector3(0, 0, 1.6)
	await _frames(3)
	return p


func _run() -> void:
	var day0 := Save.day()
	Net.start_solo("Tester")
	Game.enter_hub()
	await _frames(10)
	check(Game.state == Game.State.HUB and is_instance_valid(Game.hub), "solo play starts in the hub")
	check(Game.hub.players.size() == 1 and Game.hub.local_player() != null, "local vendor spawned in the hub")
	check(not Game.hub.is_evening(), "a new world starts in the morning")

	var p := await _put_next_to("gate")
	var it: Dictionary = Game.hub.best_interaction(p)
	check(it.get("kind", "") == "gate", "standing at the gate offers it: %s" % it.get("text", ""))
	Game.hub._on_interact_pressed(p)
	await _frames(2)
	check(Game.main.has_screen() and Game.main._current.get("in_hub") == true, "gate opens the level picker")
	check(not Game.hub.accepting_input(), "the vendor stops while a screen is open")
	Game.main.clear_screen()
	await _frames(6)

	# regression: gate picker closed, then the shop and back used to drop the menu diorama into the hub
	p = await _put_next_to("shop")
	Game.hub._on_interact_pressed(p)
	await _frames(2)
	check(Game.main.has_screen(), "the shop opens from the hub")
	Game.main.clear_screen()
	await _frames(6)
	check(not is_instance_valid(Game.diorama), "opening the shop in the hub does not spawn the menu diorama")

	# closing a shift early counts like the end of the shift
	Game.host_start_level(1)
	await _frames(10)
	Game.level.shift.money = Game.level.shift.target
	Game.level.shift.close_early()
	await _frames(10)
	check(Game.state == Game.State.RESULT and bool(Game.last_result.get("won", false)) and int(Game.last_result.get("stars", 0)) >= 1, "closing early with the target met is a win with stars")
	Save.data["world"]["phase"] = "morning"
	Game.enter_hub()
	await _frames(10)

	Game.cli["time"] = "1.5"
	Game.host_start_level(0)
	await _frames(10)
	check(Game.state == Game.State.PLAYING and not is_instance_valid(Game.hub), "picking a level leaves the hub for the shift")
	for _i in 200:
		if Game.state == Game.State.RESULT:
			break
		await get_tree().physics_frame
	check(Game.state == Game.State.RESULT, "the shift ends on the result screen")
	check(Save.phase() == "evening" and Save.day() == day0, "after a shift the same day turns to evening")
	check(int(Save.profile()["stats"]["shifts"]) == 2 and int(Save.profile()["levels"]["0"]["plays"]) == 1, "the shift is recorded in the personal profile")

	Game.enter_hub()
	await _frames(10)
	check(Game.state == Game.State.HUB and Game.hub.is_evening(), "result -> back to the hub in the evening")
	p = await _put_next_to("gate")
	Game.hub._on_interact_pressed(p)
	await _frames(2)
	check(not Game.main.has_screen(), "the gate stays closed in the evening")

	p = await _put_next_to("wardrobe")
	Game.hub._on_interact_pressed(p)
	await _frames(2)
	check(Game.main.has_screen() and Game.main._current.has_method("_stats_tab"), "the wardrobe opens the profile")
	Game.main.clear_screen()
	await _frames(6)

	p = await _put_next_to("cau")
	Game.hub._on_interact_pressed(p)
	await _frames(2)
	check(Game.main.has_screen() and Game.main._current.get("game") is DaCau, "the chalk circle opens the đá cầu mini-game")
	Game.main.clear_screen()
	await _frames(6)

	p = await _put_next_to("bed")
	check(Game.hub.best_interaction(p).get("kind", "") == "bed", "standing at the cot offers sleep")
	Game.hub._on_interact_pressed(p)
	await _frames(10)
	check(Save.day() == day0 + 1 and Save.phase() == "morning", "sleeping moves the world to the next morning")
	check(Game.state == Game.State.HUB and not Game.hub.is_evening() and int(Game.hub.view["day"]) == day0 + 1, "the hub is rebuilt for the new day")
