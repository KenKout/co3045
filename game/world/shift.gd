extends Node
## Shift rules: clock, team wallet, customer orders, win/lose. The host decides; peers
## mirror the values for the HUD.

var level: Node
var time_left := 0.0
var money := 0
var target := 0
var catches := 0
var running := false
var stats := {"orders": 0, "spilled": 0, "lost_orders": 0, "caught": 0, "trays": 0, "hits": 0, "goods_cost": 0, "delivered": {}}
## Host only: each vendor's share of the stats, for personal profiles. peer id -> counters.
var pstats := {}

var _sync_acc := 0.0
var _last_tick := -1


func begin() -> void:
	var cfg: Dictionary = level.cfg
	time_left = float(Game.cli.get("time", cfg["time"]))
	target = Balance.scaled_target(int(cfg["target"]), level.players.size())
	running = true
	if multiplayer.is_server():
		for c in level.customers:
			c.next_order_in = level.rng.randf_range(0.5, 4.0) + c.index * 0.8


func is_running() -> bool:
	return running


func _physics_process(dt: float) -> void:
	if not running:
		return
	time_left = maxf(0.0, time_left - dt)
	var whole := int(ceil(time_left))
	if whole != _last_tick and whole <= 10 and whole > 0:
		Audio.play("tick", 0.0, -2.0)
	_last_tick = whole
	if not multiplayer.is_server():
		return
	_update_orders(dt)
	_sync_acc += dt
	if _sync_acc > 0.25:
		_sync_acc = 0.0
		_sync_state.rpc(time_left, money, catches, target)
	if time_left <= 0.0:
		_finish(money >= target, "Hết ca")


func _active_orders() -> int:
	var n := 0
	for c in level.customers:
		if c.has_order():
			n += 1
	return n


func _update_orders(dt: float) -> void:
	var cap: int = 2 + level.players.size()
	for c in level.customers:
		if c.has_order():
			if c.patience_left <= 0.0:
				stats["lost_orders"] += 1
				_clear_order.rpc(c.index, false)
				c.next_order_in = level.rng.randf_range(3.0, 7.0)
		else:
			c.next_order_in -= dt
			if c.next_order_in <= 0.0 and _active_orders() < cap:
				var order := _roll_order()
				var p: float = float(level.cfg["patience"]) * level.perks.patience_mult
				_set_order.rpc(c.index, order, order, p, p)


func _roll_order() -> Dictionary:
	var items: Array = level.cfg["items"]
	var total: int = level.rng.randi_range(1, int(level.cfg["order_max"]))
	var order := {}
	for _i in total:
		# Later (more fragile) items in the list are slightly rarer.
		var idx := mini(int(floor(pow(level.rng.randf(), 1.3) * items.size())), items.size() - 1)
		var id: String = items[idx]
		order[id] = int(order.get(id, 0)) + 1
	return order


## Called on the requesting peer.
func request_deliver(customer_index: int) -> void:
	_req_deliver.rpc_id(1, customer_index)


@rpc("any_peer", "call_local", "reliable")
func _req_deliver(customer_index: int) -> void:
	if not multiplayer.is_server() or not running:
		return
	var sid: int = level._sender()
	var p: Player = level.players.get(sid)
	if p == null or customer_index < 0 or customer_index >= level.customers.size():
		return
	var c: Customer = level.customers[customer_index]
	if not c.has_order() or level._dist2d(p.global_position, c.global_position) > Balance.INTERACT_RADIUS + 0.8:
		return
	var remaining := c.order.duplicate()
	var given := 0
	for id in remaining.keys():
		while remaining[id] > 0 and p.carrier.remove_item(id):
			remaining[id] -= 1
			given += 1
			stats["delivered"][id] = int(stats["delivered"].get(id, 0)) + 1
			var mine: Dictionary = player_stats(sid)["delivered"]
			mine[id] = int(mine.get(id, 0)) + 1
		if remaining[id] == 0:
			remaining.erase(id)
	if given == 0:
		return
	level.broadcast_inventory(p)
	if remaining.is_empty():
		var pay := int(round(Balance.order_pay(c.original, c.patience_left / c.patience_total) * float(level.cfg.get("price_mult", 1.0))))
		money += pay
		stats["orders"] += 1
		credit(sid, "orders")
		credit(sid, "earned", pay)
		_clear_order.rpc(c.index, true)
		c.next_order_in = level.rng.randf_range(2.0, 6.0)
		level.fx_all("deliver", c.global_position + Vector3(0, 2.0, 0), "+" + Balance.format_money(pay), Palette.LEAF_LIGHT, sid)
		_sync_state.rpc(time_left, money, catches, target)
		_delivered_note.rpc_id(sid)
	else:
		_set_order.rpc(c.index, remaining, c.original, c.patience_left, c.patience_total)
		level.fx_all("pickup", c.global_position + Vector3(0, 2.0, 0), "Còn thiếu...", Palette.CREAM, sid)


@rpc("authority", "call_local", "reliable")
func _delivered_note() -> void:
	if level.tutorial:
		level.tutorial.note("delivered")


func player_stats(peer: int) -> Dictionary:
	if not pstats.has(peer):
		pstats[peer] = {"orders": 0, "spilled": 0, "hits": 0, "caught": 0, "trays": 0, "earned": 0, "delivered": {}}
	return pstats[peer]


func credit(peer: int, key: String, amount := 1) -> void:
	var d := player_stats(peer)
	d[key] = int(d[key]) + amount


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	_sync_state.rpc(time_left, money, catches, target)


func register_catch() -> void:
	catches += 1
	stats["caught"] += 1
	_sync_state.rpc(time_left, money, catches, target)
	if catches >= Balance.MAX_CATCHES:
		_finish(false, "Bị bắt %d lần" % catches)


@rpc("authority", "call_local", "reliable")
func _set_order(idx: int, remaining: Dictionary, orig: Dictionary, left: float, total: float) -> void:
	var c: Customer = level.customers[idx]
	var was_empty := not c.has_order()
	c.set_order(remaining, orig, left, total)
	if was_empty:
		Audio.play("order", 0.08, -6.0)


@rpc("authority", "call_local", "reliable")
func _clear_order(idx: int, happy: bool) -> void:
	var c: Customer = level.customers[idx]
	if not happy:
		Fx.float_text(level.entities, "Bỏ đi rồi...", c.global_position + Vector3(0, 2.2, 0), Color("ffab91"), 44)
	c.clear_order(happy)


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync_state(t: float, m: int, k: int, tgt: int) -> void:
	time_left = t
	money = m
	catches = k
	target = tgt


func _finish(won: bool, reason: String) -> void:
	if not running:
		return
	var stars := Balance.stars_for(money, target) if won else 0
	# Host's world decides which challenges are new and what the wallet gains.
	var met := Levels.challenges_met(level.cfg, won, stars, stats)
	var fresh := Save.new_challenges(Save.world(), level.level_id, met)
	var profit := Balance.shift_profit(money, int(stats["goods_cost"]))
	var result := {"won": won, "reason": reason, "money": money, "target": target, "stars": stars,
		"level": level.level_id, "stats": stats, "time_left": time_left,
		"profit": profit, "met": met, "fresh": fresh, "day": Save.day(),
		"wallet_gain": profit + fresh.size() * Balance.CHALLENGE_BONUS, "players": pstats}
	_end.rpc(result)


@rpc("authority", "call_local", "reliable")
func _end(result: Dictionary) -> void:
	running = false
	money = result["money"]
	Audio.play("win" if result["won"] else "lose", 0.0)
	level.end_with(result)
