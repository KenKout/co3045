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
const CATCH_FINE := 20

# Co-op tray (mâm cỗ)
const COOP_SNAP_DIST := 4.2
const COOP_SPRING := 9.0
const COOP_DAMP := 4.5
const COOP_JOIN_WINDOW := 3.0

const INTERACT_RADIUS := 2.3

## price and cost (stall price, paid when loading) in thousand VND (k), mass in kg,
## spill_deg = swing angle at which the item flies out.
const ITEMS := {
	"banh_mi": {"name": "Bánh mì", "price": 15, "cost": 4, "mass": 0.3, "spill_deg": 44.0, "color": Color("d9a05b")},
	"trung": {"name": "Trứng vịt lộn", "price": 20, "cost": 6, "mass": 0.5, "spill_deg": 37.0, "color": Color("efe6d2")},
	"che": {"name": "Chè ba màu", "price": 25, "cost": 7, "mass": 0.6, "spill_deg": 31.0, "color": Color("7bb662")},
	"mam": {"name": "Mâm cỗ", "price": 120, "cost": 35, "mass": 4.0, "spill_deg": 31.0, "color": Color("c0392b")},
}

# Progression (wallet, upgrades, side challenges)
## Upgrades bought with the wallet. Each tier adds per_tier to one Perks stat.
const UPGRADES := {
	"don_ganh": {"name": "Đòn gánh tre già", "desc": "Thúng hết lắc nhanh hơn (damping +0,3 mỗi cấp).", "stat": "damping", "per_tier": 0.3, "costs": [120, 280]},
	"nap_thung": {"name": "Thúng có nắp", "desc": "Hàng khó văng hơn (góc đổ +2° mỗi cấp).", "stat": "spill_bonus_deg", "per_tier": 2.0, "costs": [150, 320]},
	"dep": {"name": "Dép tổ ong", "desc": "Đi và chạy nhanh hơn 8%.", "stat": "speed_mult", "per_tier": 0.08, "costs": [140]},
	"thung_lon": {"name": "Thúng mây lớn", "desc": "Mỗi thúng chứa 4 món thay vì 3.", "stat": "capacity", "per_tier": 1, "costs": [300]},
	"loa": {"name": "Cái loa rao hàng", "desc": "Khách chờ lâu hơn 12% mỗi cấp.", "stat": "patience_mult", "per_tier": 0.12, "costs": [120, 260]},
	"non": {"name": "Nón lá rộng vành", "desc": "Dân phòng cần thêm 0,4 s mới nhận ra bạn.", "stat": "suspicion_time", "per_tier": 0.4, "costs": [180]},
}
## Wallet bonus for finishing a side challenge the first time.
const CHALLENGE_BONUS := 40
const WEEKDAYS := ["Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy", "Chủ Nhật"]


static func item_name(id: String) -> String:
	return ITEMS[id]["name"]


static func basket_threshold(items: Array, bonus_deg: float = 0.0) -> float:
	var t := EMPTY_SPILL_DEG
	for id in items:
		t = minf(t, ITEMS[id]["spill_deg"] + bonus_deg)
	return t


static func item_cost(id: String) -> int:
	return int(ITEMS[id]["cost"])


## Wallet gain for a shift: revenue minus what the goods cost at the stalls. Never negative,
## so a bad shift costs time but does not take money out of the wallet.
static func shift_profit(revenue: int, goods_cost: int) -> int:
	return maxi(0, revenue - goods_cost)


static func upgrade_cost(id: String, current_tier: int) -> int:
	var costs: Array = UPGRADES[id]["costs"]
	return int(costs[current_tier]) if current_tier < costs.size() else -1


static func weekday(day: int) -> String:
	return WEEKDAYS[(maxi(day, 1) - 1) % WEEKDAYS.size()]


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
