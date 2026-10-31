class_name Regulars
extends RefCounted
## Khách quen: named neighbours from the Xóm trọ who also shop on the street. One of them shows
## up in each shift (if the level sells their favourite); serving them raises friendship (♥),
## which is part of the host's world. Milestones pay a gift into the wallet, and from
## TIP_HEARTS on they tip. Pure data and rules; Shift, Hub and the result screen use it.

const MAX_HEARTS := 10
## Hearts at which the regular gives a gift (wallet bonus, k).
const GIFTS := {3: 50, 6: 100, 10: 200}
const TIP_HEARTS := 6
const TIP_MULT := 1.3

const LIST := {
	"ba_sau": {"name": "Bà Sáu", "likes": "trung", "hub": Vector2i(6, 4), "sit": true,
		"look": {"head": 3, "body": 3, "skin": 2, "hair": 5, "top": 9, "bottom": 1, "shoes": 1, "hat": -1},
		"lines": ["Hột vịt lộn phải có rau răm nghe con.", "Con bán hột vịt có tâm ghê. Bà dặn cả xóm mua của con.",
			"Bữa nay bà trả thêm, con cầm đi, đừng cãi.", "Con như cháu ruột của bà rồi đó. Nhớ ăn cơm đúng bữa!"]},
	"chu_tu": {"name": "Chú Tư xe ôm", "likes": "banh_mi", "hub": Vector2i(14, 4), "sit": false,
		"look": {"head": 7, "body": 7, "skin": 3, "hair": 0, "top": 3, "bottom": 2, "shoes": 1, "hat": -1},
		"lines": ["Ổ bánh mì cho chú, nhanh nhanh còn chạy cuốc.", "Bánh mì con giòn hơn tiệm đầu hẻm đó nha.",
			"Chú chở khách ngang qua là chỉ chỗ con bán liền.", "Mai mốt con mở tiệm, chú chở hàng miễn phí!"]},
	"be_na": {"name": "Bé Na", "likes": "che", "hub": Vector2i(5, 10), "sit": false,
		"look": {"head": 5, "body": 1, "skin": 1, "hair": 2, "top": 7, "bottom": 10, "shoes": 7, "hat": -1},
		"lines": ["Chè ba màu! Nhiều đá nha cô!", "Con để dành tiền ăn sáng để mua chè của cô đó.",
			"Con vẽ cô gánh hàng nè, treo ở lớp luôn!", "Lớn lên con cũng đi bán chè như cô!"]},
}


static func hearts(friends: Dictionary, id: String) -> int:
	return clampi(int(friends.get(id, 0)), 0, MAX_HEARTS)


## Which line the regular says at this friendship (0-3).
static func line(id: String, h: int) -> String:
	var lines: Array = LIST[id]["lines"]
	var tier := 0
	if h >= 10:
		tier = 3
	elif h >= 6:
		tier = 2
	elif h >= 3:
		tier = 1
	return lines[tier]


## The regular who comes to this shift: one whose favourite the level sells, picked by rng.
## "" if nobody fits (or the tutorial).
static func pick(cfg: Dictionary, rng: RandomNumberGenerator) -> String:
	if cfg.get("tutorial", false):
		return ""
	var fits: Array = []
	for id in LIST:
		if cfg["items"].has(LIST[id]["likes"]):
			fits.append(id)
	if fits.is_empty():
		return ""
	return fits[rng.randi_range(0, fits.size() - 1)]


## Adds `served` hearts; returns {"hearts": new, "gift": wallet k earned by crossing milestones}.
static func befriend(friends: Dictionary, id: String, served: int) -> Dictionary:
	var before := hearts(friends, id)
	var after := mini(MAX_HEARTS, before + served)
	friends[id] = after
	var gift := 0
	for m in GIFTS:
		if before < m and after >= m:
			gift += int(GIFTS[m])
	return {"hearts": after, "gift": gift}
