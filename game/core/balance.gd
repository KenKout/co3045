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
## Q (chuyển hàng): seconds standing still to move one item to the other basket, the
## largest speed allowed while doing it, and the jolt it gives both baskets (m/s).
const SHIFT_TIME := 0.6
const SHIFT_MAX_SPEED := 0.6
const SHIFT_KICK := 0.5
## F (rao hàng): customers without an order within CALL_RADIUS m order within CALL_ORDER_IN s;
## patrols on their round within CALL_HEAR m come to look. Cooldown CALL_COOLDOWN s.
const CALL_RADIUS := 9.0
const CALL_ORDER_IN := Vector2(0.4, 1.6)
const CALL_HEAR := 12.0
const CALL_COOLDOWN := 8.0
## C (đổi vai): moving the pole to the other shoulder swaps front and back baskets.
const SWAP_TIME := 0.45
## With the lid upgrade, every load / delivery stops the vendor this long (opening the lid).
const LID_DELAY := 0.25
const SWAP_KICK := 0.7
## Vendor cries, by the goods in the baskets (any for an empty pole).
const CALLS := {"banh_mi": "Bánh mì nóng giòn đâyyy!", "trung": "Ai hột vịt lộn hônnn!", "che": "Chè ba màu đâyyy!",
	"dua": "Dừa tươi mát lạnh đâyyy!", "pho": "Phở nóng đâyyy!", "nuoc_mia": "Nước mía mát rượi đâyyy!",
	"": "Hàng ngon đâyyy, mua đi bà con ơi!"}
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
	# Phase 3 goods. dừa is heavy (tips the pole), phở is hot (spilling it burns), nước mía melts
	# (its orders wait less). See GDD 3.9.
	"dua": {"name": "Dừa tươi", "price": 30, "cost": 9, "mass": 1.5, "spill_deg": 50.0, "color": Color("6a994e")},
	"pho": {"name": "Phở", "price": 35, "cost": 10, "mass": 0.9, "spill_deg": 33.0, "color": Color("e9c46a"), "hot": true},
	"nuoc_mia": {"name": "Nước mía", "price": 18, "cost": 4, "mass": 0.5, "spill_deg": 39.0, "color": Color("b5d99c"), "melts": true},
	# Festival goods, only sold on festival days (a pop-up stall near the start). See GDD 3.11.
	"banh_tt": {"name": "Bánh trung thu", "price": 40, "cost": 12, "mass": 0.5, "spill_deg": 37.0, "color": Color("c08a3e")},
	"dua_hau": {"name": "Dưa hấu", "price": 45, "cost": 14, "mass": 2.2, "spill_deg": 55.0, "color": Color("3d8b3d")},
}
## Stall letter in level maps for each item.
const STALL_CHARS := {"a": "banh_mi", "b": "trung", "c": "che", "d": "dua", "p": "pho", "n": "nuoc_mia",
	"t": "banh_tt", "w": "dua_hau"}

## Festivals on the day calendar: a festival good, lanterns, busier streets.
const FESTIVALS := {
	"tet": {"name": "Chợ Tết", "item": "dua_hau", "desc": "Cả phố sắm Tết: khách đông, có sạp dưa hấu (nặng 2,2 kg)."},
	"trung_thu": {"name": "Tết Trung thu", "item": "banh_tt", "desc": "Phố treo lồng đèn: khách đông, có sạp bánh trung thu."},
}
## Festival days: once a week, alternating: Chợ Tết on day 7, 21, 35..., Trung thu on 14, 28...
const FESTIVAL_EVERY := 14
## Festival streets: customers come back this much sooner and one more order can be open.
const FESTIVAL_ORDER_RATE := 0.65
const FESTIVAL_EXTRA_ORDERS := 1
## Spilling hot phở burns the carrier: stun (s).
const BURN_STUN := 0.8
## Orders that include nước mía wait this fraction of the level's patience (the ice melts).
const MELT_PATIENCE := 0.7

# Pedestrians: customers stroll between orders, passers-by never order.
const STROLL_SPEED := 1.1
const STROLL_RADIUS := 3  # tiles from the customer's home spot (passers-by: 3x)
const STROLL_PAUSE := Vector2(1.5, 5.0)  # idle seconds between strolls
## Passers-by per level: this fraction of the customer spots (rounded), none in the tutorial.
const PASSERBY_RATIO := 0.6

# Dogs (chó): sleep in a corner, wake on running / hurrying vendors with goods, chase and nip.
const DOG_WAKE_RADIUS := 4.5
## A vendor moving slower than this (bracing, 1.8 m/s) can tiptoe past a sleeping dog.
const DOG_TIPTOE_SPEED := 2.2
const DOG_SPEED := 4.9
const DOG_CHASE_TIME := 4.0
const DOG_BITE_RADIUS := 0.9
const DOG_BITE_KICK := 2.4
const DOG_BITE_STUN := 0.4
const DOG_LEASH := 9.0
const DOG_REST := 5.0
## Patrols within this distance hear a bark and come to look.
const DOG_BARK_HEAR := 14.0

# Weather (one per day, from the calendar) and in-shift events
const WEATHER := {
	"sun": {"name": "Nắng đẹp", "desc": "Trời đẹp, bán bình thường."},
	"hot": {"name": "Nắng gắt", "desc": "Khách mau sốt ruột (kiên nhẫn ×0,85), nhưng chè và nước mía bán thêm 25%."},
	"rain": {"name": "Mưa chiều", "desc": "Gió giật làm thúng lắc. Ít người bán nên khách trả thêm 20%."},
}
const HOT_PATIENCE := 0.85
const HOT_COLD_BONUS := 1.25
const RAIN_PAY := 1.2
## Rain gusts: every GUST_EVERY s (± 40%) the wind kicks every carrier's baskets by GUST_KICK m/s.
const GUST_EVERY := 7.0
const GUST_KICK := 1.1
const EVENTS := {
	"golden": {"name": "Giờ vàng", "desc": "Khách trả gấp rưỡi", "time": 20.0},
	"vip": {"name": "Khách sộp", "desc": "Một khách trả gấp đôi, nhưng không chờ lâu", "time": 0.0},
	"shower": {"name": "Mưa rào", "desc": "Gió giật bất chợt", "time": 18.0},
}
const GOLDEN_PAY := 1.5
const VIP_PAY := 2.0
const VIP_PATIENCE := 0.6

# Progression (wallet, upgrades, side challenges)
## Upgrades bought with the wallet. Each tier adds per_tier to one Perks stat.
const UPGRADES := {
	"don_ganh": {"name": "Đòn gánh tre già", "desc": "Thúng hết lắc nhanh hơn (damping +0,3 mỗi cấp).", "stat": "damping", "per_tier": 0.3, "costs": [120, 280]},
	"nap_thung": {"name": "Thúng có nắp", "desc": "Hàng khó văng hơn (góc đổ +4° mỗi cấp), nhưng mỗi lần lấy hay giao phải mở nắp (đứng lại 0,25 s).", "stat": "spill_bonus_deg", "per_tier": 4.0, "costs": [150, 320]},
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


## Weather of a calendar day. Deterministic per (world seed, day) so the board can forecast
## tomorrow and every peer agrees. Day 1-2 are always sunny (first impressions).
static func weather_for(day: int, world_seed: int = 0) -> String:
	if day <= 2:
		return "sun"
	var r := RandomNumberGenerator.new()
	r.seed = hash([world_seed, day])
	var x := r.randf()
	if x < 0.25:
		return "rain"
	if x < 0.42:
		return "hot"
	return "sun"


static func festival_for(day: int) -> String:
	if day <= 3:
		return ""
	match day % FESTIVAL_EVERY:
		7: return "tet"
		0: return "trung_thu"
	return ""


## Pay multiplier for one order under the day's weather and active events.
static func pay_mult(items: Dictionary, weather: String, golden: bool, vip: bool) -> float:
	var m := 1.0
	if weather == "rain":
		m *= RAIN_PAY
	elif weather == "hot" and (items.has("che") or items.has("nuoc_mia")):
		m *= HOT_COLD_BONUS
	if golden:
		m *= GOLDEN_PAY
	if vip:
		m *= VIP_PAY
	return m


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
