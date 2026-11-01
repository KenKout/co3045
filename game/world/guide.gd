class_name Guide
extends RefCounted
## Works out what the local vendor should do next, for the HUD tracker and the ground arrow.
## Runs on every peer from replicated state only (orders, inventories, patrol states).
##
## An objective is {key, title, step, tips: Array[String], target: Vector3 or INF, keys: String}.
## Order: hide from a patrol (forced while it lasts) > co-op tray in progress > open orders
## (least patience first) > optional tray > idle hint.

const NO_TARGET := Vector3.INF

var level: Node
var objectives: Array = []
var tracked_key := ""
var manual := false  # the player picked an objective with Tab / click


func _init(owner_level: Node) -> void:
	level = owner_level


func tracked() -> Dictionary:
	for o in objectives:
		if o["key"] == tracked_key:
			return o
	return objectives[0] if not objectives.is_empty() else {}


func tracked_index() -> int:
	for i in objectives.size():
		if objectives[i]["key"] == tracked_key:
			return i
	return 0


## Tab / click: track the next objective in the list.
func cycle() -> void:
	if objectives.size() < 2:
		return
	var i := (tracked_index() + 1) % objectives.size()
	tracked_key = objectives[i]["key"]
	manual = true


func refresh() -> void:
	var p: Player = level.local_player()
	objectives = []
	if p == null:
		return
	var hide := _hide_objective(p)
	if not hide.is_empty():
		objectives.append(hide)
	var tray_now := _tray_objective(p, true)
	if not tray_now.is_empty():
		objectives.append(tray_now)
	objectives.append_array(_order_objectives(p))
	var tray_opt := _tray_objective(p, false)
	if not tray_opt.is_empty():
		objectives.append(tray_opt)
	if objectives.is_empty():
		objectives.append({"key": "idle", "title": "Chờ khách gọi hàng", "step": "Đi lại gần chỗ khách đứng",
			"tips": ["Bấm F để rao: khách gần đó sẽ gọi hàng sớm hơn."], "target": NO_TARGET, "keys": "F"})
	var keys := objectives.map(func(o): return o["key"])
	# Safety first: being chased always takes over the tracker.
	if not hide.is_empty() and hide["key"] != tracked_key and not (manual and keys.has(tracked_key)):
		tracked_key = hide["key"]
		manual = false
	if not keys.has(tracked_key) or not manual:
		tracked_key = objectives[0]["key"]
		manual = false
	_add_tips(p, tracked())


# ---------------------------------------------------------------- sources
func _hide_objective(p: Player) -> Dictionary:
	if not level.is_carrying_goods(p):
		return {}
	var chased := false
	for pt in level.hazards.patrols:
		var s: StringName = pt.current_state()
		if (s == &"chase" or s == &"suspicious") and _d2(pt.global_position, p.global_position) < Balance.PATROL_VIEW_RANGE + 3.0:
			chased = true
	if not chased:
		return {}
	if p.hidden_in_awning:
		return {"key": "hide", "title": "Đang núp dưới mái hiên", "step": "Đứng yên tới khi dân phòng đi qua",
			"tips": [], "target": NO_TARGET, "keys": ""}
	return {"key": "hide", "title": "Dân phòng đang để ý bạn!", "step": "Chạy vào mái hiên sọc gần nhất",
		"tips": ["Dân phòng chỉ đuổi người đang gánh hàng. Dưới mái hiên họ không thấy bạn."],
		"target": _nearest_tile(p.global_position, "H"), "keys": "Shift"}


func _tray_objective(p: Player, in_progress: bool) -> Dictionary:
	var tray: CoopTray = level.hazards.tray
	if tray == null or level.players.size() < 2:
		return {}
	match tray.state:
		CoopTray.TrayState.CARRIED:
			if in_progress and tray.is_holder(p.peer_id) and level.wedding:
				return {"key": "tray", "title": "Khiêng mâm cỗ tới tiệc cưới", "step": "Đi chậm, cùng nhịp với bạn",
					"tips": ["Mâm đổ nếu nghiêng quá %d° hoặc hai người cách nhau quá %.0f m." % [int(Balance.ITEMS["mam"]["spill_deg"]), Balance.COOP_SNAP_DIST]],
					"target": level.wedding.global_position, "keys": ""}
		CoopTray.TrayState.WAITING:
			if in_progress and tray.holder_a == p.peer_id:
				return {"key": "tray", "title": "Chờ bạn cùng khiêng mâm", "step": "Bạn kia đứng cạnh mâm và bấm E",
					"tips": [], "target": NO_TARGET, "keys": ""}
			if in_progress:
				return {"key": "tray", "title": "Bạn đang chờ khiêng mâm cỗ", "step": "Tới cạnh mâm, bấm E",
					"tips": [], "target": tray.global_position, "keys": "E"}
		CoopTray.TrayState.ON_TABLE:
			if not in_progress:
				return {"key": "tray", "title": "Mâm cỗ: +%s" % Balance.format_money(int(Balance.ITEMS["mam"]["price"])),
					"step": "Hai người cùng bấm E ở bàn mâm", "tips": [], "target": tray.home, "keys": "E"}
	return {}


func _order_objectives(p: Player) -> Array:
	var open := []
	for c in level.customers:
		if c.has_order() and not c.wedding and not c.passerby:
			open.append(c)
	open.sort_custom(func(a, b): return a.patience_left / a.patience_total < b.patience_left / b.patience_total)
	# Share what the vendor carries among orders, most urgent first.
	var spare := {}
	for b in p.carrier.baskets:
		for id in b:
			spare[id] = int(spare.get(id, 0)) + 1
	var out := []
	for c in open:
		var deliverable := 0
		var missing := []
		for id in c.order:
			var need := int(c.order[id])
			var have := mini(need, int(spare.get(id, 0)))
			spare[id] = int(spare.get(id, 0)) - have
			deliverable += have
			for _k in need - have:
				missing.append(id)
		var title := "Khách cần " + _order_text(c.order)
		var o := {"key": "order:%d" % c.index, "title": title, "tips": [], "customer": c}
		var frac: float = c.patience_left / c.patience_total
		if frac < 0.25:
			o["tips"].append("Khách sắp bỏ đi!")
		if missing.is_empty():
			o["step"] = "Mang hàng tới khách, bấm E để giao"
			o["target"] = c.global_position
			o["keys"] = "E"
		elif not p.carrier.can_add():
			o["step"] = "Hai thúng đã đầy: giao bớt trước"
			o["target"] = c.global_position if deliverable > 0 else NO_TARGET
			o["keys"] = "E" if deliverable > 0 else ""
		else:
			var item: String = missing[0]
			var stall := _nearest_stall(p.global_position, item)
			o["step"] = "Lấy %s ở sạp%s" % [Balance.item_name(item), " (còn thiếu %d món)" % missing.size() if missing.size() > 1 else ""]
			o["target"] = stall.global_position if stall else NO_TARGET
			o["keys"] = "E / R"
			if deliverable > 0:
				o["tips"].append("Bạn đã có %d món cho khách này." % deliverable)
		out.append(o)
	return out


func _add_tips(p: Player, o: Dictionary) -> void:
	if o.is_empty():
		return
	var tips: Array = o["tips"]
	var fragile := ""
	for b in p.carrier.baskets:
		for id in b:
			if fragile == "" or Balance.ITEMS[id]["spill_deg"] < Balance.ITEMS[fragile]["spill_deg"]:
				fragile = id
	if fragile in ["che", "trung"]:
		tips.append("Đang gánh %s: đừng chạy, giữ Space khi rẽ hoặc dừng." % Balance.item_name(fragile).to_lower())
	if absf(p.carrier.imbalance_kg()) >= 0.6:
		tips.append("Đòn gánh lệch: đứng lại bấm Q để chuyển bớt hàng.")


# ---------------------------------------------------------------- helpers
static func _order_text(order: Dictionary) -> String:
	var parts := []
	for id in order:
		parts.append("%d× %s" % [order[id], Balance.item_name(id)])
	return ", ".join(parts)


func _nearest_stall(from: Vector3, item: String) -> Stall:
	var best: Stall = null
	for s in level.stalls:
		if s.item_id == item and (best == null or _d2(from, s.global_position) < _d2(from, best.global_position)):
			best = s
	return best


func _nearest_tile(from: Vector3, ch: String) -> Vector3:
	var best := NO_TARGET
	var map: Array = level.map
	for y in map.size():
		for x in map[y].length():
			if map[y][x] == ch:
				var p := Levels.tile_to_world(x, y)
				if best == NO_TARGET or _d2(from, p) < _d2(from, best):
					best = p
	return best


static func _d2(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
