class_name Balance
extends RefCounted
## Single source of truth for every tunable number. Values mirror the balance tables in docs/GDD.md.

const TILE := 2.0

# Movement (m/s, m/s^2, rad/s)
const WALK_SPEED := 3.2
const RUN_SPEED := 5.4
const BRACE_SPEED := 1.8
const WALK_ACCEL := 2.5
const RUN_ACCEL := 4.0
const DECEL := 3.25
const RUN_DECEL := 6.0
const TURN_RATE := 4.0
const BRACE_TURN_RATE := 2.5
## Share of the pole's rotational (centripetal/tangential) acceleration felt by the baskets.
const ROT_COUPLING := 0.25
## Share of a wall impact that reaches the baskets (the carrier's arms absorb the rest).
const WALL_SOFTEN := 0.35

# Shoulder pole and baskets
const POLE_HALF := 0.85
const ROPE_LENGTH := 0.6
const DAMPING := 1.9
const BRACE_DAMPING := 5.0
const BASKET_CAPACITY := 3
const SPILL_COOLDOWN := 0.5
## Fraction of angular velocity kept after an item flies out (the swing loses energy).
const SPILL_OMEGA_KEEP := 0.5
const EMPTY_SPILL_DEG := 999.0
const IMBALANCE_PENALTY_DEG_PER_KG := 5.0

# Hazards
const BIKE_HIT_RADIUS := 0.95
const BIKE_HIT_MIN_SPEED := 1.5
const BIKE_KNOCK_SPEED := 3.0
const BIKE_BRAKE_DECEL := 9.0
const BIKE_ACCEL := 3.0
const BIKE_HONK_COOLDOWN := 2.0
const STUN_HIT := 0.6
const PATROL_SPEED := 4.4
const PATROL_WALK_SPEED := 1.8
const PATROL_VIEW_RANGE := 9.0
const PATROL_VIEW_HALF_ANGLE_DEG := 50.0
const PATROL_SUSPICION_TIME := 0.7
const PATROL_LOSE_SIGHT_TIME := 1.5
const PATROL_SEARCH_TIME := 3.0
const PATROL_CATCH_RADIUS := 1.1
const PATROL_COOLDOWN := 3.0
const STUN_CAUGHT := 1.5
const MAX_CATCHES := 3

# Co-op tray (mâm cỗ)
const COOP_REST_DIST := 2.4
const COOP_SNAP_DIST := 4.2
const COOP_SPRING := 6.0
const COOP_DAMP := 2.5
const COOP_JOIN_WINDOW := 3.0
const COOP_ORDER_INTERVAL := 55.0

const INTERACT_RADIUS := 2.3

## price in thousand VND (k), mass in kg, spill_deg = swing angle at which the item flies out.
const ITEMS := {
	"banh_mi": {"name": "Bánh mì", "price": 15, "mass": 0.3, "spill_deg": 44.0, "color": Color("d9a05b")},
	"trung": {"name": "Trứng vịt lộn", "price": 20, "mass": 0.5, "spill_deg": 37.0, "color": Color("efe6d2")},
	"che": {"name": "Chè ba màu", "price": 25, "mass": 0.6, "spill_deg": 31.0, "color": Color("7bb662")},
	"mam": {"name": "Mâm cỗ", "price": 120, "mass": 4.0, "spill_deg": 31.0, "color": Color("c0392b")},
}


static func item_name(id: String) -> String:
	return ITEMS[id]["name"]


static func basket_threshold(items: Array) -> float:
	var t := EMPTY_SPILL_DEG
	for id in items:
		t = minf(t, ITEMS[id]["spill_deg"])
	return t


## Pay for a finished order: base price scaled by how fresh it still is (0.6 .. 1.0).
static func order_pay(items: Dictionary, patience_frac: float) -> int:
	var base := 0
	for id in items:
		base += int(ITEMS[id]["price"]) * int(items[id])
	return int(round(base * (0.6 + 0.4 * clampf(patience_frac, 0.0, 1.0))))


## Money target grows with the number of players so co-op stays challenging.
static func scaled_target(base_target: int, players: int) -> int:
	return int(round(base_target * (1.0 + 0.6 * float(maxi(players, 1) - 1)) / 5.0)) * 5


static func stars_for(money: int, target: int) -> int:
	if money >= int(target * 1.6):
		return 3
	if money >= int(target * 1.3):
		return 2
	if money >= target:
		return 1
	return 0


static func format_money(k: int) -> String:
	# 125 (thousand) -> "125.000đ"
	var s := str(absi(k))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if k < 0 else "") + s + out + ".000đ"
