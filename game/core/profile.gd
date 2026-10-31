class_name Profile
extends RefCounted
## Personal player profile: look, lifetime stats, per-level bests and badges. Unlike the
## world (wallet, upgrades), the profile belongs to each machine, also in co-op.

const HAT_COLORS := [Color("ecd9a0"), Color("e76f51"), Color("2a9d8f"), Color("8e6cc0"), Color("f2f2f2")]
const HAT_NAMES := ["Nón lá", "Nón đỏ", "Nón xanh", "Nón tím", "Nón trắng"]

## Lifetime counters; "delivered" is per item id.
const COUNTERS := ["shifts", "wins", "orders", "spilled", "hits", "caught", "trays", "earned", "clean_wins", "distance", "run_time", "bitten"]

## Badges: stat path, threshold, name, description. "stars_all" is a special rule.
const BADGES := [
	{"id": "first", "name": "Mở hàng", "desc": "Giao đơn đầu tiên", "stat": "orders", "n": 1},
	{"id": "orders100", "name": "Khách quen phố", "desc": "Giao 100 đơn", "stat": "orders", "n": 100},
	{"id": "banh_mi", "name": "Trăm ổ bánh mì", "desc": "Giao 100 ổ bánh mì", "stat": "delivered.banh_mi", "n": 100},
	{"id": "trung", "name": "Trứng không vỡ", "desc": "Giao 60 trứng vịt lộn", "stat": "delivered.trung", "n": 60},
	{"id": "che", "name": "Vua chè", "desc": "Giao 40 chè ba màu", "stat": "delivered.che", "n": 40},
	{"id": "clean", "name": "Tay vững", "desc": "Thắng 3 ca không đổ món nào", "stat": "clean_wins", "n": 3},
	{"id": "walker", "name": "Chân cứng đá mềm", "desc": "Gánh bộ 5 km", "stat": "distance", "n": 5000},
	{"id": "shifts", "name": "Siêng năng", "desc": "Bán 20 ca", "stat": "shifts", "n": 20},
	{"id": "earned", "name": "Đại gia hẻm", "desc": "Kiếm tổng 3.000.000đ doanh thu", "stat": "earned", "n": 3000},
	{"id": "trays", "name": "Đôi bạn cùng tiến", "desc": "Giao 5 mâm cỗ", "stat": "trays", "n": 5},
	{"id": "caught", "name": "Chạy trời không khỏi nắng", "desc": "Bị dân phòng bắt 10 lần", "stat": "caught", "n": 10},
	{"id": "spilled", "name": "Đổ là chuyện thường", "desc": "Làm đổ 100 món", "stat": "spilled", "n": 100},
	{"id": "dua", "name": "Gánh dừa", "desc": "Giao 30 trái dừa", "stat": "delivered.dua", "n": 30},
	{"id": "pho", "name": "Phở nóng đây", "desc": "Giao 30 tô phở", "stat": "delivered.pho", "n": 30},
	{"id": "bitten", "name": "Kẻ thù của chó hẻm", "desc": "Bị chó đớp 5 lần", "stat": "bitten", "n": 5},
	{"id": "cau", "name": "Chân dẻo", "desc": "Đá cầu 20 cú liên tiếp", "stat": "cau_best", "n": 20},
	{"id": "stars_all", "name": "Ba sao Sài Gòn", "desc": "Đạt 3 sao ở mọi khu", "stat": "", "n": 0},
]

const TITLES := [[0, "Người bán mới"], [3, "Người bán quen mặt"], [6, "Gánh hàng có tiếng"], [10, "Huyền thoại vỉa hè"]]


static func new_profile() -> Dictionary:
	var stats := {"delivered": {}}
	for k in COUNTERS:
		stats[k] = 0
	return {"look": PlayerLook.DEFAULT.duplicate(), "stats": stats, "levels": {}, "play_time": 0.0}


## entry: this player's share of one shift.
##   {"level", "won", "stars", "money" (team revenue), "orders", "delivered", "spilled", "hits",
##    "caught", "trays", "earned" (revenue this player delivered), "distance", "run_time"}
static func record_shift(p: Dictionary, entry: Dictionary) -> void:
	var s: Dictionary = p["stats"]
	s["shifts"] = int(s.get("shifts", 0)) + 1
	var won: bool = entry.get("won", false)
	if won:
		s["wins"] = int(s.get("wins", 0)) + 1
		if int(entry.get("spilled", 0)) == 0:
			s["clean_wins"] = int(s.get("clean_wins", 0)) + 1
	for k in ["orders", "spilled", "hits", "caught", "trays", "earned", "bitten"]:
		s[k] = int(s.get(k, 0)) + int(entry.get(k, 0))
	for k in ["distance", "run_time"]:
		s[k] = float(s.get(k, 0.0)) + float(entry.get(k, 0.0))
	var dl: Dictionary = s.get("delivered", {})
	s["delivered"] = dl
	var got: Dictionary = entry.get("delivered", {})
	for id in got:
		dl[id] = int(dl.get(id, 0)) + int(got[id])
	var key := str(entry.get("level", 0))
	var lv: Dictionary = p["levels"].get(key, {"best": 0, "stars": 0, "plays": 0})
	lv["plays"] = int(lv["plays"]) + 1
	lv["best"] = maxi(int(lv["best"]), int(entry.get("money", 0)))
	if won:
		lv["stars"] = maxi(int(lv["stars"]), int(entry.get("stars", 0)))
	p["levels"][key] = lv


static func stat_value(p: Dictionary, path: String) -> float:
	var s: Dictionary = p["stats"]
	if path.begins_with("delivered."):
		return float(s.get("delivered", {}).get(path.trim_prefix("delivered."), 0))
	return float(s.get(path, 0))


## [{id, name, desc, done, progress 0..1, value, n}] for every badge.
static func badges(p: Dictionary, level_count: int) -> Array:
	var out := []
	for b in BADGES:
		var value := 0.0
		var n := float(b["n"])
		if b["id"] == "stars_all":
			n = float(level_count)
			for i in level_count:
				if int(p["levels"].get(str(i), {}).get("stars", 0)) >= 3:
					value += 1.0
		else:
			value = stat_value(p, b["stat"])
		out.append({"id": b["id"], "name": b["name"], "desc": b["desc"], "done": value >= n,
			"progress": clampf(value / maxf(n, 1.0), 0.0, 1.0), "value": value, "n": n})
	return out


static func badge_count(p: Dictionary, level_count: int) -> int:
	var k := 0
	for b in badges(p, level_count):
		if b["done"]:
			k += 1
	return k


static func title(p: Dictionary, level_count: int) -> String:
	var n := badge_count(p, level_count)
	var t: String = TITLES[0][1]
	for row in TITLES:
		if n >= int(row[0]):
			t = row[1]
	return t
