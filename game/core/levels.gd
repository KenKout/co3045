class_name Levels
extends RefCounted
## Level data. Maps are ASCII grids, one tile = Balance.TILE metres.
##   #  building / wall          .  sidewalk           =  road (motorbikes)
##   S  player spawn             C  customer           a/b/c  stall: bánh mì / trứng / chè
##   H  awning (hideout)         T  tree               L  lantern post
##   m  mâm cỗ table (co-op)     W  wedding table (co-op drop-off)

const DATA := [
	{
		"name": "Hẻm Nhà",
		"subtitle": "Tập gánh",
		"blurb": "Làm quen với đòn gánh: lấy hàng, giao hàng, giữ thăng bằng.",
		"time": 180, "target": 100, "night": false, "tutorial": true,
		"items": ["banh_mi"], "patience": 120.0, "order_max": 2,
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
		"blurb": "Dân phòng tịch thu hàng của ai họ bắt được. Núp dưới mái hiên. Có người cùng chơi thì khiêng mâm cỗ tới tiệc cưới.",
		"time": 200, "target": 260, "night": true, "tutorial": false,
		"items": ["banh_mi", "trung", "che"], "patience": 55.0, "order_max": 3,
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


static func get_level(id: int) -> Dictionary:
	return DATA[clampi(id, 0, DATA.size() - 1)]


static func is_walkable(ch: String) -> bool:
	return ch in [".", "S", "H", "="]


## Tile centre in world space (y = 0 on the ground).
static func tile_to_world(x: int, y: int) -> Vector3:
	return Vector3((x + 0.5) * Balance.TILE, 0.0, (y + 0.5) * Balance.TILE)


static func world_to_tile(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / Balance.TILE), floori(p.z / Balance.TILE))
