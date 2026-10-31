class_name Carrier
extends RefCounted
## The shoulder pole (đòn gánh) with a front and back basket. Pure logic, no nodes,
## so it can be unit-tested and simulated identically on every peer.

signal spilled(basket: int, item_id: String, swing_dir: Vector2)

const FRONT := 0
const BACK := 1

var baskets: Array = [[], []]  # item ids
var swings: Array[SwingPendulum] = []
var bracing := false
var perks := Perks.new()

var _cooldown := [0.0, 0.0]
var _prev_offset := [Vector2.ZERO, Vector2.ZERO]
var _prev_offset_vel := [Vector2.ZERO, Vector2.ZERO]
var _has_prev := false


func _init() -> void:
	for _i in 2:
		swings.append(SwingPendulum.new(Balance.ROPE_LENGTH, Balance.DAMPING))


func set_perks(p: Perks) -> void:
	perks = p
	for s in swings:
		s.damping = p.damping


static func forward_2d(yaw: float) -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


## body_accel: acceleration of the carrier's body (x, z) after wall softening.
## Rotation of the pole adds centripetal/tangential acceleration at each pivot,
## obtained here by finite differences of the rotating pivot offset.
func tick(yaw: float, body_accel: Vector2, dt: float) -> void:
	var fwd := forward_2d(yaw)
	for i in 2:
		var offset: Vector2 = fwd * Balance.POLE_HALF * (1.0 if i == FRONT else -1.0)
		var rot_acc := Vector2.ZERO
		if _has_prev:
			var vel: Vector2 = (offset - _prev_offset[i]) / dt
			rot_acc = (vel - _prev_offset_vel[i]) / dt
			_prev_offset_vel[i] = vel
		_prev_offset[i] = offset
		var acc := body_accel + rot_acc * Balance.ROT_COUPLING
		swings[i].step(acc, dt, Balance.BRACE_DAMPING if bracing else -1.0)
		_cooldown[i] = maxf(0.0, _cooldown[i] - dt)
	if not _has_prev:
		_has_prev = true
		_prev_offset_vel = [Vector2.ZERO, Vector2.ZERO]
	_check_spills()


func _check_spills() -> void:
	for i in 2:
		var items: Array = baskets[i]
		if items.is_empty() or _cooldown[i] > 0.0:
			continue
		var s: SwingPendulum = swings[i]
		if s.angle_deg() > threshold_deg(i):
			var idx := _most_fragile_index(items)
			var id: String = items[idx]
			items.remove_at(idx)
			s.omega *= Balance.SPILL_OMEGA_KEEP
			_cooldown[i] = Balance.SPILL_COOLDOWN
			spilled.emit(i, id, s.theta.normalized())


func _most_fragile_index(items: Array) -> int:
	var best := 0
	for j in items.size():
		if Balance.ITEMS[items[j]]["spill_deg"] < Balance.ITEMS[items[best]]["spill_deg"]:
			best = j
	return best


func basket_mass(i: int) -> float:
	var m := 0.0
	for id in baskets[i]:
		m += Balance.ITEMS[id]["mass"]
	return m


func imbalance_kg() -> float:
	return basket_mass(FRONT) - basket_mass(BACK)


## Spill angle of a basket: its most fragile item, minus a penalty for an unbalanced pole.
func threshold_deg(i: int) -> float:
	var base := Balance.basket_threshold(baskets[i], perks.spill_bonus_deg)
	return base - Balance.IMBALANCE_PENALTY_DEG_PER_KG * absf(imbalance_kg())


func total_items() -> int:
	return baskets[0].size() + baskets[1].size()


func can_add() -> bool:
	return baskets[0].size() < perks.capacity or baskets[1].size() < perks.capacity


## Puts goods into `basket` (FRONT / BACK), or into the lighter one when -1. A full basket
## overflows into the other. Returns the basket index used, or -1 if both are full.
func add_item(id: String, basket := -1) -> int:
	var target := basket
	if target < 0:
		target = FRONT if basket_mass(FRONT) <= basket_mass(BACK) else BACK
	if baskets[target].size() >= perks.capacity:
		target = 1 - target
	if baskets[target].size() >= perks.capacity:
		return -1
	baskets[target].append(id)
	return target


## Basket that Q moves goods out of: the heavier one (front when level). -1 if empty.
func shift_source() -> int:
	if total_items() == 0:
		return -1
	var src := FRONT if basket_mass(FRONT) >= basket_mass(BACK) else BACK
	if baskets[src].is_empty():
		src = 1 - src
	return src


## Moves the top (last loaded) item of `from` into the other basket. Returns the item id
## or "" when there is nothing to move or no room.
func shift_item(from: int) -> String:
	var to := 1 - from
	if from < 0 or baskets[from].is_empty() or baskets[to].size() >= perks.capacity:
		return ""
	var id: String = baskets[from].pop_back()
	baskets[to].append(id)
	return id


## Pole moved to the other shoulder: the baskets (and their swing) trade places.
func swap_baskets() -> void:
	baskets = [baskets[BACK], baskets[FRONT]]
	var s0 := swings[0]
	swings[0] = swings[1]
	swings[1] = s0


func remove_item(id: String) -> bool:
	for i in 2:
		var idx: int = baskets[i].find(id)
		if idx >= 0:
			baskets[i].remove_at(idx)
			return true
	return false


func count(id: String) -> int:
	return baskets[0].count(id) + baskets[1].count(id)


func clear() -> void:
	baskets = [[], []]


func kick(dv: Vector2) -> void:
	for s in swings:
		s.apply_velocity_kick(dv)


func max_ratio() -> float:
	## Highest swing/threshold ratio across non-empty baskets (for the HUD danger meter).
	var r := 0.0
	for i in 2:
		if not baskets[i].is_empty():
			r = maxf(r, swings[i].angle_deg() / threshold_deg(i))
	return r
