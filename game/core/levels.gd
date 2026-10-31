class_name Levels
extends RefCounted
## Level data. Maps are ASCII grids, one tile = Balance.TILE metres.
##   #  building / wall          .  sidewalk           =  road (motorbikes)
##   S  player spawn             C  customer           a/b/c  stall: bánh mì / trứng / chè
##   d/p/n  stall: dừa / phở / nước mía                g  sleeping dog (walkable)
##   H  awning (hideout)         T  tree               L  lantern post
##   m  mâm cỗ table (co-op)     W  wedding table (co-op drop-off)
## "signals": traffic lights on the roads: crossings (world x of each zebra) and the
##   green / red durations in seconds. Bikes stop before a crossing on red.
## "price_mult": optional pay multiplier (Hẻm Nhà neighbours pay less, so the tutorial is not the best grind).
## "challenges": three optional goals per level, judged by challenges_met() at the end of a won shift.

const DATA := [
	{
		"name": "Hẻm Nhà",
		"subtitle": "Tập gánh",
		"blurb": "Làm quen với đòn gánh: lấy hàng, giao hàng, giữ thăng bằng. Hàng xóm mua giá quen (60%).",
		"time": 180, "target": 100, "night": false, "tutorial": true, "price_mult": 0.6,
		"items": ["banh_mi"], "patience": 120.0, "order_max": 2,
		"challenges": [{"id": "orders", "text": "Giao 12 đơn", "kind": "orders", "n": 12}, {"id": "no_spill", "text": "Không đổ món nào", "kind": "no_spill"}, {"id": "stars3", "text": "Đạt 3 sao", "kind": "stars", "n": 3}],
		"map": [
			"################",
			"#..............#",
			"#.SS.....T.....#",
			"#.SS...........#",
			"#.......####...#",
			"#..a....####.C.#",
			"#.......####...#",
			"#..T...........#",
			"#.........C....#",
			"################",
		],
		"bikes": [], "patrols": [],
	},
	{
		"name": "Chợ Sáng",
		"subtitle": "Bình minh ở chợ",
		"blurb": "Khách đông dần. Trứng vịt lộn dễ vỡ hơn bánh mì: đừng chạy khi gánh trứng.",
		"time": 150, "target": 150, "night": false, "tutorial": false,
		"items": ["banh_mi", "trung"], "patience": 50.0, "order_max": 3,
		"challenges": [{"id": "trung", "text": "Giao 8 trứng vịt lộn", "kind": "deliver", "item": "trung", "n": 8}, {"id": "no_lost", "text": "Không khách nào bỏ đi", "kind": "no_lost"}, {"id": "no_spill", "text": "Không đổ món nào", "kind": "no_spill"}],
		"map": [
			"########################",
			"#......................#",
			"#.SS..a.......T.....C..#",
			"#.SS...................#",
			"#....####......####....#",
			"#....####..C...####..C.#",
			"#....####......####....#",
			"#......................#",
			"#..C.......b.......T...#",
			"#......................#",
			"#....####......####....#",
			"#..T.####......####..C.#",
			"#....####..C...####....#",
			"########################",
		],
		"bikes": [], "patrols": [],
	},
	{
		"name": "Phố Cổ",
		"subtitle": "Giờ cao điểm",
		"blurb": "Xe máy chạy ngang hai con phố. Chè ba màu đổ ngay nếu bạn chạy.",
		"time": 180, "target": 200, "night": false, "tutorial": false,
		"items": ["banh_mi", "trung", "che"], "patience": 55.0, "order_max": 3,
		"challenges": [{"id": "che", "text": "Giao 5 chè ba màu", "kind": "deliver", "item": "che", "n": 5}, {"id": "no_hit", "text": "Không bị xe quẹt lần nào", "kind": "no_hit"}, {"id": "orders", "text": "Giao 10 đơn", "kind": "orders", "n": 10}],
		"map": [
			"########################",
			"#SS.....a.....b......C.#",
			"#SS.T.........C........#",
			"#..C......c.........T..#",
			"#......................#",
			"========================",
			"========================",
			"#....C.......C.........#",
			"#..T......a.......C....#",
			"#......................#",
			"========================",
			"========================",
			"#......................#",
			"#..C....b.....c.....C..#",
			"#..........T...........#",
			"########################",
		],
		# row, direction (+1 = east), speed m/s, bike count
		"bikes": [[5, 1, 7.0, 2], [6, -1, 6.0, 2], [10, 1, 6.5, 2], [11, -1, 7.5, 2]],
		"patrols": [],
	},
	{
		"name": "Chợ Đêm",
		"subtitle": "Dân phòng đi tuần",
		"blurb": "Dân phòng tịch thu hàng của người bị bắt. Núp dưới mái hiên. Chơi đông thì khiêng mâm cỗ tới tiệc cưới.",
		"time": 200, "target": 260, "night": true, "tutorial": false,
		"items": ["banh_mi", "trung", "che"], "patience": 55.0, "order_max": 3,
		"challenges": [{"id": "no_caught", "text": "Không bị dân phòng bắt", "kind": "no_caught"}, {"id": "che", "text": "Giao 4 chè ba màu", "kind": "deliver", "item": "che", "n": 4}, {"id": "trays", "text": "Giao 2 mâm cỗ (cần 2 người)", "kind": "trays", "n": 2}],
		"map": [
			"##########################",
			"#SS.....a.....H.....C....#",
			"#SS....................W.#",
			"#....###....###....###...#",
			"#.C..###.H..###.b..###...#",
			"#....###....###....###.C.#",
			"#........................#",
			"#.H.....m.......H......L.#",
			"#........................#",
			"#....###....###....###...#",
			"#.c..###.C..###..H.###.C.#",
			"#....###....###....###...#",
			"#.......H................#",
			"#..C......a.......C...H..#",
			"#L.......................#",
			"##########################",
		],
		"bikes": [],
		# waypoint loops in grid coordinates (x, y)
		"patrols": [
			[Vector2i(3, 6), Vector2i(23, 6), Vector2i(23, 8), Vector2i(3, 8)],
			[Vector2i(22, 12), Vector2i(3, 12), Vector2i(3, 14), Vector2i(22, 14)],
		],
	},
	{
		"name": "Ngã Tư",
		"subtitle": "Đèn xanh đèn đỏ",
		"blurb": "Xe đông và nhanh, nhưng dừng lại khi đèn đỏ. Canh đèn mà băng qua vạch sang đường. Dừa nặng: tự cân hai thúng.",
		"time": 180, "target": 330, "night": false, "tutorial": false,
		"items": ["banh_mi", "trung", "dua", "nuoc_mia"], "patience": 55.0, "order_max": 3,
		"challenges": [{"id": "dua", "text": "Giao 6 trái dừa", "kind": "deliver", "item": "dua", "n": 6}, {"id": "no_hit", "text": "Không bị xe quẹt lần nào", "kind": "no_hit"}, {"id": "nuoc_mia", "text": "Giao 6 ly nước mía", "kind": "deliver", "item": "nuoc_mia", "n": 6}],
		"map": [
			"########################",
			"#SS....d.....n.......C.#",
			"#SS..T.......C....b....#",
			"#..C.....a.........T...#",
			"#......................#",
			"========================",
			"========================",
			"#...C.....n......C.....#",
			"#..T....C.....d....a...#",
			"#......................#",
			"========================",
			"========================",
			"#......................#",
			"#.C...b......n....C..C.#",
			"#.........T.......L....#",
			"########################",
		],
		"bikes": [[5, 1, 8.5, 3], [6, -1, 7.5, 3], [10, 1, 8.0, 3], [11, -1, 9.0, 3]],
		"signals": {"crossings": [10.0, 30.0], "green": 7.0, "red": 5.0},
		"patrols": [],
	},
	{
		"name": "Hẻm Sâu",
		"subtitle": "Chó hẻm và tô phở",
		"blurb": "Hẻm khuya có chó nằm ngủ: đi rón rén (giữ Space) ngang qua. Chó sủa là dân phòng tới. Phở nóng đổ ra là bỏng.",
		"time": 200, "target": 280, "night": true, "tutorial": false,
		"items": ["banh_mi", "trung", "che", "pho"], "patience": 60.0, "order_max": 3,
		"challenges": [{"id": "no_bitten", "text": "Không bị chó đớp lần nào", "kind": "no_bitten"}, {"id": "pho", "text": "Giao 6 tô phở", "kind": "deliver", "item": "pho", "n": 6}, {"id": "no_caught", "text": "Không bị dân phòng bắt", "kind": "no_caught"}],
		"map": [
			"##########################",
			"#SS....p.....####....C...#",
			"#SS..........####........#",
			"#..C...g.....####..b...g.#",
			"#.....###...........###..#",
			"#.....###...H...C...###..#",
			"#..a..###...........###..#",
			"#........................#",
			"#.H.....C....####.....p..#",
			"#.......###..####..C.....#",
			"#..g....###..............#",
			"#.......###.......H......#",
			"#..C.........c.......g.C.#",
			"#....H....###............#",
			"#.p.......###.....C....L.#",
			"##########################",
		],
		"bikes": [],
		"patrols": [
			[Vector2i(2, 7), Vector2i(23, 7), Vector2i(23, 11), Vector2i(2, 11)],
		],
	},
]


static func count() -> int:
	return DATA.size()


## Xóm trọ: the hub between shifts. Same tiles as levels plus fixtures (HUB_FIXTURES):
##   G gate to the streets   K Tiệm Cô Tư   B chõng tre (sleep)   P tủ đồ (profile)   N bảng tin
##   Q sân đá cầu (mini-game)
const HUB_FIXTURES := {"G": "gate", "K": "shop", "B": "bed", "P": "wardrobe", "N": "board", "Q": "cau"}
const HUB_MAP := [
	"######################",
	"#.T..T.....######.T..#",
	"#..........######....#",
	"#.K....H...######..N.#",
	"#....................#",
	"#..SS......L......T..#",
	"#..SS..........Q.....#",
	"#.L......######..L...#",
	"#.T......######.B.P..#",
	"#........######......#",
	"#...T.....G....H...T.#",
	"#....................#",
	"######################",
]


## A copy of `map` with a festival pop-up stall `ch` on the first open sidewalk tile (all four
## neighbours walkable) at least 3 tiles from the start, searching outward from it.
static func with_popup_stall(map: Array, ch: String) -> Array:
	var out := map.duplicate()
	var start := Vector2i(-1, -1)
	for y in out.size():
		var x: int = String(out[y]).find("S")
		if x >= 0:
			start = Vector2i(x, y)
			break
	var best := Vector2i(-1, -1)
	var best_d := INF
	for y in range(1, out.size() - 1):
		for x in range(1, String(out[y]).length() - 1):
			if String(out[y])[x] != ".":
				continue
			var open := true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				open = open and is_walkable(String(out[y + d.y])[x + d.x])
			var dist := Vector2(x - start.x, y - start.y).length()
			if open and dist >= 3.0 and dist < best_d:
				best_d = dist
				best = Vector2i(x, y)
	if best.x >= 0:
		var row := String(out[best.y])
		out[best.y] = row.substr(0, best.x) + ch + row.substr(best.x + 1)
	return out


static func get_level(id: int) -> Dictionary:
	return DATA[clampi(id, 0, DATA.size() - 1)]


## Pedestrians (customers, passers-by) keep to the sidewalk: no roads, no dog beds.
static func is_sidewalk(ch: String) -> bool:
	return ch in [".", "S", "H", "C"]


static func is_walkable(ch: String) -> bool:
	return ch in [".", "S", "H", "=", "g"]


## Tile centre in world space (y = 0 on the ground).
static func tile_to_world(x: int, y: int) -> Vector3:
	return Vector3((x + 0.5) * Balance.TILE, 0.0, (y + 0.5) * Balance.TILE)


static func world_to_tile(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / Balance.TILE), floori(p.z / Balance.TILE))


## Ids of the level's challenges a shift satisfied. Every challenge requires a won shift,
## otherwise "no spill" would be met by standing still.
static func challenges_met(cfg: Dictionary, won: bool, stars: int, stats: Dictionary) -> Array:
	var met := []
	if not won:
		return met
	var delivered: Dictionary = stats.get("delivered", {})
	for c in cfg.get("challenges", []):
		var n := int(c.get("n", 0))
		var ok := false
		match c["kind"]:
			"orders": ok = int(stats.get("orders", 0)) >= n
			"deliver": ok = int(delivered.get(c["item"], 0)) >= n
			"trays": ok = int(stats.get("trays", 0)) >= n
			"stars": ok = stars >= n
			"no_spill": ok = int(stats.get("spilled", 0)) == 0
			"no_lost": ok = int(stats.get("lost_orders", 0)) == 0
			"no_hit": ok = int(stats.get("hits", 0)) == 0
			"no_caught": ok = int(stats.get("caught", 0)) == 0
			"no_bitten": ok = int(stats.get("bitten", 0)) == 0
		if ok:
			met.append(c["id"])
	return met
