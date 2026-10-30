extends SceneTree
## Headless balance simulation: peak basket swing for scripted manoeuvres.
## Run: godot --headless --path game -s res://tests/balance_sim.gd
## The table it prints is copied into docs/GDD.md (section 3.2).

const DT := 1.0 / 60.0


func _init() -> void:
	var scenarios := [
		["Đi bộ từ đứng yên", func(t): return [Vector2(0, -1), false, false]],
		["Chạy từ đứng yên", func(t): return [Vector2(0, -1), true, false]],
		["Đi bộ rồi dừng", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2.ZERO, false, false]],
		["Chạy rồi dừng", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2.ZERO, true, false]],
		["Đi bộ rẽ 90°", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2(1, 0), false, false]],
		["Chạy rẽ 90°", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2(1, 0), true, false]],
		["Đi bộ quay đầu 180°", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2(0, 1), false, false]],
		["Đi bộ zíc zắc mỗi 1 s", func(t): return [Vector2(1, -1).normalized() if t < 3.0 or int(t) % 2 == 0 else Vector2(-1, -1).normalized(), false, false]],
		["Chạy quay đầu 180°", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2(0, 1), true, false]],
		["Giữ thăng bằng, quay đầu", func(t): return [Vector2(0, -1) if t < 3.0 else Vector2(0, 1), false, true]],
	]
	print("| Tình huống | Góc lắc đỉnh (°) | Bánh mì 44° | Trứng 37° | Chè 31° |")
	print("|---|---|---|---|---|")
	for sc in scenarios:
		var peak := run(sc[1], 6.0, 0.0 if sc[0].contains("từ đứng yên") else 3.0)
		var marks := []
		for th in [44.0, 37.0, 31.0]:
			marks.append("đổ" if peak > th else "an toàn")
		print("| %s | %.1f | %s | %s | %s |" % [sc[0], peak, marks[0], marks[1], marks[2]])
	var wall_walk := wall_hit(Balance.WALK_SPEED)
	var wall_run := wall_hit(Balance.RUN_SPEED)
	print("| Đâm tường khi đi bộ | %.1f | | | |" % wall_walk)
	print("| Đâm tường khi chạy | %.1f | | | |" % wall_run)
	# Same manoeuvres with every upgrade maxed (damping, lid, sandals), thresholds include the lid.
	var all := {}
	for id in Balance.UPGRADES:
		all[id] = Balance.UPGRADES[id]["costs"].size()
	var perks := Perks.from_tiers(all)
	var b := perks.spill_bonus_deg
	print("")
	print("| Nâng cấp tối đa | Góc lắc đỉnh (°) | Bánh mì %d° | Trứng %d° | Chè %d° |" % [44 + b, 37 + b, 31 + b])
	print("|---|---|---|---|---|")
	for sc in scenarios:
		var peak := run(sc[1], 6.0, 0.0 if sc[0].contains("từ đứng yên") else 3.0, perks)
		var marks := []
		for th in [44.0 + b, 37.0 + b, 31.0 + b]:
			marks.append("đổ" if peak > th else "an toàn")
		print("| %s | %.1f | %s | %s | %s |" % [sc[0], peak, marks[0], marks[1], marks[2]])
	quit()


func run(input: Callable, duration: float, measure_from: float, perks: Perks = Perks.new()) -> float:
	var c := Carrier.new()
	c.set_perks(perks)
	var v := Vector2.ZERO
	var yaw := 0.0
	var t := 0.0
	var peak := 0.0
	while t < duration:
		var cmd: Array = input.call(t)
		var nv := Locomotion.step_velocity(v, cmd[0], cmd[1], cmd[2], DT, perks.speed_mult)
		c.bracing = cmd[2]
		var a := (nv - v) / DT
		v = nv
		yaw = Locomotion.step_yaw(yaw, v, DT, cmd[2])
		c.tick(yaw, a, DT)
		if t >= measure_from:
			peak = maxf(peak, maxf(c.swings[0].angle_deg(), c.swings[1].angle_deg()))
		t += DT
	return peak


func wall_hit(speed: float) -> float:
	var c := Carrier.new()
	var peak := 0.0
	# Steady walk, then velocity drops to zero in one frame; the arms absorb (1 - WALL_SOFTEN).
	var a_wall := Vector2(0, speed / DT * Balance.WALL_SOFTEN)
	c.tick(0.0, a_wall, DT)
	for _i in 180:
		c.tick(0.0, Vector2.ZERO, DT)
		peak = maxf(peak, c.swings[0].angle_deg())
	return peak
