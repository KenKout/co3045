class_name Levels
extends RefCounted
## Level data. Maps are ASCII grids, one tile = Balance.TILE metres.
##   #  building / wall          .  sidewalk           =  road (motorbikes)
##   S  player spawn             C  customer           a/b/c  stall: bánh mì / trứng / chè
##   H  awning (hideout)         T  tree               L  lantern post
##   m  mâm cỗ table (co-op)     W  wedding table (co-op drop-off)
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
]


static func count() -> int:
	return DATA.size()


## Xóm trọ: the hub between shifts. Same tiles as levels plus fixtures (HUB_FIXTURES):
##   G gate to the streets   K Tiệm Cô Tư   B chõng tre (sleep)   P tủ đồ (profile)   N bảng tin
const HUB_FIXTURES := {"G": "gate", "K": "shop", "B": "bed", "P": "wardrobe", "N": "board"}
const HUB_MAP := [
	"######################",
	"#.T..T.....######.T..#",
	"#..........######....#",
	"#.K....H...######..N.#",
	"#....................#",
	"#..SS......L......T..#",
	"#..SS................#",
	"#.L......######..L...#",
	"#.T......######.B.P..#",
	"#........######......#",
	"#...T.....G....H...T.#",
	"#....................#",
	"######################",
]


static func get_level(id: int) -> Dictionary:
	return DATA[clampi(id, 0, DATA.size() - 1)]


static func is_walkable(ch: String) -> bool:
	return ch in [".", "S", "H", "="]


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
		if ok:
			met.append(c["id"])
	return met
