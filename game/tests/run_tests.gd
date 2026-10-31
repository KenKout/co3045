extends SceneTree
## Headless unit tests. Run: godot --headless --path game -s res://tests/run_tests.gd
## Exit code 0 = all passed.

var _fails := 0
var _count := 0


func _init() -> void:
	test_pendulum_period()
	test_pendulum_damping()
	test_pendulum_framerate_independence()
	test_pendulum_steady_acceleration()
	test_carrier_balance_and_capacity()
	test_carrier_spill_order()
	test_carrier_imbalance_threshold()
	test_economy()
	test_progression()
	test_perks()
	test_challenges()
	test_profile()
	test_hub_map()
	test_weather_and_goods()
	test_basket_choice()
	test_player_look()
	test_regulars_and_diary()
	test_festivals()
	test_da_cau()
	test_levels_well_formed()
	test_levels_reachable()
	test_state_machine()
	print("\n%d checks, %d failed" % [_count, _fails])
	quit(1 if _fails > 0 else 0)


func check(cond: bool, what: String) -> void:
	_count += 1
	if not cond:
		_fails += 1
		print("FAIL: ", what)
	else:
		print("ok   ", what)


func approx(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


# ---------------------------------------------------------------- physics
func test_pendulum_period() -> void:
	# Small swing, no damping: measured period must match T = 2*pi*sqrt(L/g).
	var p := SwingPendulum.new(0.6, 0.0)
	p.theta = Vector2(deg_to_rad(3.0), 0)
	var dt := 1.0 / 240.0
	var t := 0.0
	var crossings := []
	var prev := p.theta.x
	while t < 6.0 and crossings.size() < 5:
		p.step(Vector2.ZERO, dt)
		t += dt
		if prev > 0.0 and p.theta.x <= 0.0:
			crossings.append(t)
		prev = p.theta.x
	var measured: float = (crossings[-1] - crossings[0]) / float(crossings.size() - 1)
	check(approx(measured, p.period(), 0.01), "pendulum period %.3f s ~ analytic %.3f s" % [measured, p.period()])


func test_pendulum_damping() -> void:
	# Linear damping c: amplitude envelope decays as exp(-c t / 2).
	var p := SwingPendulum.new(0.6, 1.9)
	p.theta = Vector2(deg_to_rad(10.0), 0)
	var dt := 1.0 / 240.0
	for _i in int(2.0 / dt):
		p.step(Vector2.ZERO, dt)
	var peak := 0.0
	for _i in int(p.period() / dt):
		p.step(Vector2.ZERO, dt)
		peak = maxf(peak, absf(rad_to_deg(p.theta.x)))
	var expected := 10.0 * exp(-1.9 * 2.0 / 2.0)
	check(peak < 10.0 * 0.5 and approx(peak, expected, expected * 0.35), "damped amplitude after 2 s: %.2f° (expected ~%.2f°)" % [peak, expected])


func test_pendulum_framerate_independence() -> void:
	var peaks := []
	for hz in [30.0, 60.0, 144.0]:
		var p := SwingPendulum.new(0.6, 1.9)
		var dt: float = 1.0 / hz
		var peak := 0.0
		var t := 0.0
		while t < 3.0:
			p.step(Vector2(3.0 if t < 1.0 else 0.0, 0), dt)
			peak = maxf(peak, p.angle_deg())
			t += dt
		peaks.append(peak)
	check(approx(peaks[0], peaks[2], 1.5) and approx(peaks[1], peaks[2], 0.8), "peak swing independent of frame rate: %s" % str(peaks))


func test_pendulum_steady_acceleration() -> void:
	# Under constant pivot acceleration a the rest angle is atan(a/g), lagging behind.
	var p := SwingPendulum.new(0.6, 3.0)
	for _i in 600:
		p.step(Vector2(2.5, 0), 1.0 / 60.0)
	check(approx(rad_to_deg(p.theta.x), -rad_to_deg(atan(2.5 / 9.81)), 0.3), "steady lag angle %.2f° = -atan(a/g)" % rad_to_deg(p.theta.x))


# ---------------------------------------------------------------- carrier
func test_carrier_balance_and_capacity() -> void:
	var c := Carrier.new()
	var sides := []
	for _i in 6:
		sides.append(c.add_item("banh_mi"))
	check(sides == [0, 1, 0, 1, 0, 1], "items alternate into the lighter basket: %s" % str(sides))
	check(c.add_item("banh_mi") == -1 and not c.can_add(), "capacity 2 x %d enforced" % Balance.BASKET_CAPACITY)
	check(c.remove_item("banh_mi") and c.total_items() == 5, "remove_item")


func test_carrier_spill_order() -> void:
	var c := Carrier.new()
	c.baskets = [["banh_mi", "che", "trung"], []]
	var got := []
	c.spilled.connect(func(_b, id, _d): got.append(id))
	c.swings[0].theta = Vector2(deg_to_rad(40.0), 0)
	c.tick(0.0, Vector2.ZERO, 1.0 / 60.0)
	check(got == ["che"], "most fragile item (chè) spills first: %s" % str(got))
	check(c.baskets[0].size() == 2, "spilled item removed from basket")
	c.swings[0].theta = Vector2(deg_to_rad(40.0), 0)
	c.tick(0.0, Vector2.ZERO, 1.0 / 60.0)
	check(got.size() == 1, "spill cooldown prevents a second spill in the same instant")


func test_carrier_imbalance_threshold() -> void:
	var c := Carrier.new()
	c.baskets = [["trung", "trung"], []]
	var expected := 37.0 - Balance.IMBALANCE_PENALTY_DEG_PER_KG * 1.0
	check(approx(c.threshold_deg(0), expected, 0.01), "imbalance of 1 kg lowers spill angle to %.1f°" % expected)
	check(c.threshold_deg(1) > 900.0, "empty basket never spills")


# ---------------------------------------------------------------- economy
func test_economy() -> void:
	check(Balance.order_pay({"banh_mi": 2}, 1.0) == 30, "full-patience pay = base price")
	check(Balance.order_pay({"banh_mi": 2}, 0.0) == 18, "zero-patience pay = 60% of base")
	check(Balance.stars_for(100, 100) == 1 and Balance.stars_for(130, 100) == 2 and Balance.stars_for(160, 100) == 3 and Balance.stars_for(99, 100) == 0, "star thresholds 1.0 / 1.3 / 1.6 x target")
	check(Balance.scaled_target(150, 1) == 150 and Balance.scaled_target(150, 2) == 240, "target scales +60% per extra player")
	check(Balance.format_money(1250) == "1.250.000đ" and Balance.format_money(15) == "15.000đ", "money formatting")


# ---------------------------------------------------------------- progression
const SaveScript := preload("res://core/save.gd")


func test_progression() -> void:
	check(Balance.shift_profit(200, 80) == 120 and Balance.shift_profit(30, 80) == 0, "profit = revenue - goods cost, never negative")
	var w := SaveScript.new_world()
	check(not SaveScript.try_buy(w, "don_ganh"), "cannot buy with an empty wallet")
	w["wallet"] = 500
	check(SaveScript.try_buy(w, "don_ganh") and int(w["wallet"]) == 380 and int(w["upgrades"]["don_ganh"]) == 1, "buying tier 1 spends its cost")
	check(SaveScript.try_buy(w, "don_ganh") and int(w["wallet"]) == 100, "tier 2 costs more")
	check(not SaveScript.try_buy(w, "don_ganh") and Balance.upgrade_cost("don_ganh", 2) == -1, "maxed upgrade cannot be bought")
	var fresh := SaveScript.new_challenges(w, 2, ["che", "no_hit"])
	SaveScript.close_day(w, 2, 150, fresh)
	check(int(w["day"]) == 1 and w["phase"] == "evening" and int(w["wallet"]) == 250 and int(w["earned_total"]) == 150, "a finished shift banks the gain and turns the day to evening")
	SaveScript.next_day(w)
	check(int(w["day"]) == 2 and w["phase"] == "morning", "sleeping starts the next morning")
	check(SaveScript.new_challenges(w, 2, ["che", "orders"]) == ["orders"], "a challenge only pays out the first time")
	check(Balance.weekday(1) == "Thứ Hai" and Balance.weekday(8) == "Thứ Hai", "calendar wraps every 7 days")


func test_perks() -> void:
	var base := Perks.from_tiers({})
	check(approx(base.damping, Balance.DAMPING, 0.0001) and base.capacity == Balance.BASKET_CAPACITY, "no upgrades = base stats")
	var p := Perks.from_tiers({"don_ganh": 2, "nap_thung": 9, "thung_lon": 1, "unknown": 3})
	check(approx(p.damping, Balance.DAMPING + 0.6, 0.0001), "two tiers of đòn gánh add 0.6 damping")
	check(approx(p.spill_bonus_deg, 8.0, 0.0001), "tiers are clamped to the upgrade's max")
	check(approx(p.lid_delay, Balance.LID_DELAY, 0.0001) and approx(base.lid_delay, 0.0, 0.0001), "lids cost time per load / delivery")
	var c := Carrier.new()
	c.set_perks(p)
	c.baskets = [["che"], ["che"]]
	check(approx(c.threshold_deg(0), 39.0, 0.01) and approx(c.swings[0].damping, Balance.DAMPING + 0.6, 0.0001), "carrier uses upgraded spill angle and damping")
	c.clear()
	for _i in 8:
		c.add_item("banh_mi")
	check(c.total_items() == 8 and not c.can_add(), "thúng lớn holds 2 x 4")
	var fast := Locomotion.step_velocity(Vector2(0, -3.2), Vector2(0, -1), false, false, 10.0, 1.08)
	check(approx(fast.length(), Balance.WALK_SPEED * 1.08, 0.01), "dép tổ ong raises walk speed by 8%")


func test_challenges() -> void:
	var cfg := Levels.get_level(2)
	var stats := {"orders": 11, "spilled": 2, "lost_orders": 0, "caught": 0, "trays": 0, "hits": 0, "delivered": {"che": 5}}
	check(Levels.challenges_met(cfg, true, 2, stats) == ["che", "no_hit", "orders"], "Phố Cổ challenges judged from stats")
	check(Levels.challenges_met(cfg, false, 0, stats).is_empty(), "a lost shift completes no challenge")
	stats["hits"] = 1
	check(not Levels.challenges_met(cfg, true, 2, stats).has("no_hit"), "one bike hit fails 'no hit'")
	for i in Levels.count():
		check(Levels.get_level(i).get("challenges", []).size() == 3, "level %d has 3 challenges" % i)


func test_profile() -> void:
	var p := Profile.new_profile()
	check(Profile.title(p, 4) == "Người bán mới" and Profile.badge_count(p, 4) == 0, "new profile has no badges")
	var entry := {"level": 1, "won": true, "stars": 2, "money": 210, "orders": 9, "spilled": 0, "hits": 0, "caught": 0,
		"trays": 0, "earned": 180, "delivered": {"banh_mi": 10, "trung": 6}, "distance": 812.0, "run_time": 20.0}
	Profile.record_shift(p, entry)
	entry["money"] = 150
	entry["stars"] = 1
	entry["spilled"] = 2
	Profile.record_shift(p, entry)
	var s: Dictionary = p["stats"]
	check(int(s["shifts"]) == 2 and int(s["orders"]) == 18 and int(s["delivered"]["trung"]) == 12, "lifetime counters add up")
	check(int(s["clean_wins"]) == 1, "only spill-free wins count as clean")
	check(approx(float(s["distance"]), 1624.0, 0.01), "distance accumulates in metres")
	var lv: Dictionary = p["levels"]["1"]
	check(int(lv["best"]) == 210 and int(lv["stars"]) == 2 and int(lv["plays"]) == 2, "per-level best and stars keep the maximum")
	var b := Profile.badges(p, 4)
	check(b[0]["done"] and not b[1]["done"] and approx(b[1]["progress"], 0.18, 0.001), "badge progress: first order done, 18/100 orders")
	var old := {"stats": {"orders": 3}, "levels": {}}
	Profile.record_shift(old, entry)
	check(int(old["stats"]["shifts"]) == 1 and int(old["stats"]["orders"]) == 12, "old profiles missing counters still record")


func test_da_cau() -> void:
	var g := DaCau.new(3)
	var kicks := 0
	for _i in 2000:
		g.step(1.0 / 60.0)
		if g.over:
			break
		if g.height <= DaCau.ZONE * 0.7 and g.velocity < 0.0:
			if g.kick():
				kicks += 1
		if kicks >= 25:
			break
	check(not g.over and g.kicks == 25, "kicking low in the zone keeps the cầu up (25 kicks)")
	var early := DaCau.new(3)
	for _i in 10:
		early.step(1.0 / 60.0)
	check(not early.kick() and early.over, "kicking while the cầu is still high is a miss")
	var drop := DaCau.new(3)
	for _i in 600:
		drop.step(1.0 / 60.0)
	check(drop.over and drop.reason.contains("rơi"), "a cầu left alone lands")
	check(DaCau.reward(5) == 10 and DaCau.reward(100) == DaCau.REWARD_CAP, "reward 2k per kick, capped")


func test_festivals() -> void:
	var days := {}
	for d in range(1, 41):
		var f := Balance.festival_for(d)
		if f != "":
			days[d] = f
	check(not days.has(1) and not days.has(2) and not days.has(3), "no festival in the first three days")
	check(days.size() == 5 and days.values().has("tet") and days.values().has("trung_thu"), "a festival once a week, alternating: %s" % str(days))
	var ok := true
	for id in range(1, Levels.count()):
		var cfg := Levels.get_level(id)
		var m := Levels.with_popup_stall(cfg["map"], "w")
		var nav := GridNav.new()
		nav.build(m)
		var sx := -1
		var sy := -1
		var wx := -1
		var wy := -1
		for y in m.size():
			if String(m[y]).find("S") >= 0 and sx < 0:
				sx = String(m[y]).find("S")
				sy = y
			if String(m[y]).find("w") >= 0:
				wx = String(m[y]).find("w")
				wy = y
		var reach := wx >= 0 and not nav.astar.get_id_path(Vector2i(sx, sy), nav.nearest_walkable(Vector2i(wx + 1, wy))).is_empty()
		ok = ok and reach and String(m[wy]).length() == String(cfg["map"][wy]).length()
	check(ok, "every level gets a reachable festival pop-up stall")


func test_regulars_and_diary() -> void:
	var fr := {}
	var a := Regulars.befriend(fr, "ba_sau", 2)
	check(int(a["hearts"]) == 2 and int(a["gift"]) == 0, "two orders: 2 hearts, no gift yet")
	var b := Regulars.befriend(fr, "ba_sau", 5)
	check(int(b["hearts"]) == 7 and int(b["gift"]) == 150, "crossing 3 and 6 hearts pays both gifts (50 + 100)")
	var c := Regulars.befriend(fr, "ba_sau", 20)
	check(int(c["hearts"]) == Regulars.MAX_HEARTS and int(c["gift"]) == 200, "hearts cap at 10 and the last gift is paid once")
	check(int(Regulars.befriend(fr, "ba_sau", 3)["gift"]) == 0, "no gift again after the cap")
	check(Regulars.line("chu_tu", 0) != Regulars.line("chu_tu", 10), "regulars say warmer things as friendship grows")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	check(Regulars.pick(Levels.get_level(0), r) == "", "no regular in the tutorial")
	var ok := true
	for k in 20:
		var id := Regulars.pick(Levels.get_level(4), r)
		ok = ok and (id == "" or Levels.get_level(4)["items"].has(Regulars.LIST[id]["likes"]))
	check(ok, "a regular only comes where their favourite is sold")
	var dog := Diary.line({"won": true, "stats": {"bitten": 4}}, "Lan")
	check(dog.contains("Lan") and dog.contains("4"), "the diary tells the dog story: " + dog)
	check(Diary.line({"won": false, "stats": {}}, "Lan").contains("Lan"), "a quiet lost shift still gets a line")


func test_player_look() -> void:
	var old := PlayerLook.sanitize({"char": "character-male-c", "hat": 2})
	check(int(old["head"]) == PlayerLook.MODELS.find("character-male-c") and int(old["body"]) == int(old["head"]) and int(old["hat"]) == 2, "an old {char, hat} profile keeps its character and hat")
	var bad := PlayerLook.sanitize({"head": 99, "skin": -4, "top": 1000, "hat": -7})
	check(int(bad["head"]) == PlayerLook.MODELS.size() - 1 and int(bad["skin"]) == 0 and int(bad["top"]) == PlayerLook.CLOTH.size() - 1 and int(bad["hat"]) == -1, "a look from a peer is clamped to valid options")
	var all_ok := true
	var what := ""
	for m in PlayerLook.MODELS:
		var skin := CharacterModel._skin_colors(m)
		var inst: Node3D = Models.kenney("mini-characters", m)
		var counts := {}
		for part in ["head-mesh", "body-mesh"]:
			var mi: MeshInstance3D = inst.find_child(part, true, false)
			var am := CharacterModel.part_mesh(m, part, mi.mesh, mi.skin)
			for c in am.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				var code := int(round(c.r * 8.0))
				counts[part + str(code)] = int(counts.get(part + str(code), 0)) + 1
		inst.free()
		var ok: bool = not skin.is_empty() and counts.has("head-mesh1") and counts.has("body-mesh3") and counts.has("body-mesh4")
		if not ok:
			what += " %s %s" % [m, str(counts)]
		all_ok = all_ok and ok
	check(all_ok, "every character has skin on the face and a recolourable top and trousers" + what)


func test_basket_choice() -> void:
	var c := Carrier.new()
	check(c.add_item("dua", Carrier.BACK) == Carrier.BACK and c.add_item("banh_mi", Carrier.BACK) == Carrier.BACK, "R loads into the back basket even when it is heavier")
	check(c.add_item("trung", Carrier.FRONT) == Carrier.FRONT, "E loads into the front basket")
	check(c.shift_source() == Carrier.BACK, "Q moves goods out of the heavier basket")
	check(c.shift_item(Carrier.BACK) == "banh_mi" and c.baskets[0] == ["trung", "banh_mi"], "Q moves the top (last loaded) item across")
	c.perks.capacity = 2
	check(c.shift_item(Carrier.BACK) == "", "Q does nothing when the other basket is full")
	check(c.add_item("che", Carrier.FRONT) == Carrier.BACK, "a full basket overflows into the other one")


func test_weather_and_goods() -> void:
	check(Balance.weather_for(1, 5) == "sun" and Balance.weather_for(2, 5) == "sun", "the first two days are always sunny")
	var same := true
	var kinds := {}
	for d in range(3, 200):
		same = same and Balance.weather_for(d, 42) == Balance.weather_for(d, 42)
		kinds[Balance.weather_for(d, 42)] = int(kinds.get(Balance.weather_for(d, 42), 0)) + 1
	check(same, "weather is deterministic per (seed, day), so tomorrow can be forecast")
	check(kinds.size() == 3 and int(kinds["sun"]) > int(kinds["rain"]), "all three weathers occur, sun most often: %s" % str(kinds))
	check(approx(Balance.pay_mult({"banh_mi": 1}, "rain", false, false), 1.2, 0.001), "rain pays +20%")
	check(approx(Balance.pay_mult({"che": 1}, "hot", false, false), 1.25, 0.001) and approx(Balance.pay_mult({"banh_mi": 1}, "hot", false, false), 1.0, 0.001), "hot days boost only cold goods")
	check(approx(Balance.pay_mult({"banh_mi": 1}, "sun", true, true), 3.0, 0.001), "golden hour x VIP = x3")
	var c := Carrier.new()
	c.add_item("dua")
	c.add_item("banh_mi")
	check(approx(c.imbalance_kg(), 1.2, 0.001) and c.threshold_deg(1) < 44.0 - 5.0, "a coconut tips the pole: 1.2 kg imbalance lowers the other basket's spill angle")
	for id in Balance.STALL_CHARS.values():
		check(Balance.ITEMS.has(id), "stall letter maps to a known item: %s" % id)


func test_hub_map() -> void:
	var map: Array = Levels.HUB_MAP
	var w: int = map[0].length()
	var ok := true
	for row in map:
		ok = ok and row.length() == w
	check(ok and "".join(map).count("S") >= 4, "hub map is rectangular with 4 spawn tiles")
	var nav := GridNav.new()
	nav.build(map)
	var spawn := Vector3.ZERO
	for y in map.size():
		for x in map[y].length():
			if map[y][x] == "S" and spawn == Vector3.ZERO:
				spawn = Levels.tile_to_world(x, y)
	var found := []
	for y in map.size():
		for x in map[y].length():
			var ch: String = map[y][x]
			if not Levels.HUB_FIXTURES.has(ch):
				continue
			found.append(Levels.HUB_FIXTURES[ch])
			# a fixture is reachable if a walkable neighbour is
			var reach := false
			for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var n: Vector2i = Vector2i(x, y) + d
				if Levels.is_walkable(map[n.y][n.x]) and not nav.path_world(spawn, Levels.tile_to_world(n.x, n.y)).is_empty():
					reach = true
			check(reach, "hub %s reachable from spawn" % Levels.HUB_FIXTURES[ch])
	found.sort()
	check(found == ["bed", "board", "cau", "gate", "shop", "wardrobe"], "hub has one of each fixture: %s" % str(found))


# ---------------------------------------------------------------- levels
func test_levels_well_formed() -> void:
	for i in Levels.count():
		var cfg := Levels.get_level(i)
		var map: Array = cfg["map"]
		var w: int = map[0].length()
		var ok := true
		for row in map:
			ok = ok and row.length() == w
		check(ok, "level %d map is rectangular" % i)
		var text := "".join(map)
		check(text.count("S") >= 4, "level %d has spawn tiles for 4 players" % i)
		var stocked := true
		for id in cfg["items"]:
			stocked = stocked and text.contains(Balance.STALL_CHARS.find_key(id))
		check(stocked, "level %d has a stall for every ordered item" % i)
		for route in cfg["patrols"]:
			for wp in route:
				check(Levels.is_walkable(map[wp.y][wp.x]), "level %d patrol waypoint %s walkable" % [i, wp])


func test_levels_reachable() -> void:
	for i in Levels.count():
		var map: Array = Levels.get_level(i)["map"]
		var nav := GridNav.new()
		nav.build(map)
		var spawn := Vector3.ZERO
		var targets := []
		for y in map.size():
			for x in map[y].length():
				var ch: String = map[y][x]
				if ch == "S" and spawn == Vector3.ZERO:
					spawn = Levels.tile_to_world(x, y)
				elif ch in ["C", "m", "W", "g"] or Balance.STALL_CHARS.has(ch):
					targets.append([ch, Vector2i(x, y)])
		var all_ok := true
		for t in targets:
			var p := nav.path_world(spawn, Levels.tile_to_world(t[1].x, t[1].y))
			if p.is_empty():
				all_ok = false
				print("   unreachable %s at %s" % [t[0], t[1]])
		check(all_ok, "level %d: every stall/customer reachable from spawn (%d targets)" % [i, targets.size()])


# ---------------------------------------------------------------- FSM
class FsmProbe:
	var log := []
	func _enter_a() -> void: log.append("enter a")
	func _exit_a() -> void: log.append("exit a")
	func _enter_b() -> void: log.append("enter b")
	func _update_b(_dt: float) -> void: log.append("update b")


func test_state_machine() -> void:
	var o := FsmProbe.new()
	var f := StateMachine.new(o)
	f.start(&"a")
	f.go(&"b")
	f.update(0.5)
	f.go(&"b")
	check(o.log == ["enter a", "exit a", "enter b", "update b"], "FSM enter/exit/update order: %s" % str(o.log))
	check(approx(f.time_in_state, 0.5, 0.001) and f.is_in(&"b"), "FSM time_in_state")
