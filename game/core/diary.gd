class_name Diary
extends RefCounted
## Nhật ký ngày: one funny line summing up a shift, picked from what actually happened.
## Shown on the result screen and kept in the host's world so the board can recall yesterday.

## Candidate lines: [stat key, minimum, template]. %s = vendor's name, %d = the count.
const LINES := [
	["bitten", 3, "Chó hẻm đã tha mất %d ổ bánh mì của %s. Chó mập, %s gầy."],
	["caught", 2, "%s bị dân phòng hỏi thăm %d lần. Giờ ai trong phường cũng biết mặt."],
	["burns", 2, "%s làm đổ phở %d lần, phỏng tay mà vẫn cười."],
	["hits", 3, "%s bị xe quẹt %d lần. Xe ôm đầu hẻm đề nghị đưa đón."],
	["spilled", 6, "%s làm rơi %d món. Kiến cả phố cảm ơn."],
	["calls", 8, "%s rao %d lần, khản cả cổ, cả xóm nghe thuộc lòng."],
	["trays", 2, "%s và bạn bưng %d mâm cỗ mà không đổ, cô dâu khen nức nở."],
	["orders", 15, "%s giao %d đơn trong một ca. Tin đồn \"người gánh nhanh nhất phố\" lan khắp chợ."],
]
const QUIET := ["Một ngày bình yên: %s gánh hàng, nắng đẹp, không ai bị chó rượt.",
	"%s về xóm, đếm tiền, ngủ một giấc ngon.", "Hôm nay %s bán đều tay, không có gì để kể."]
const LOST := "%s về sớm với gánh hàng còn nặng. Mai làm lại!"


## The line for a finished shift. Picks the most striking stat (count over its minimum).
static func line(result: Dictionary, vendor: String) -> String:
	var st: Dictionary = result.get("stats", {})
	var best := ""
	var best_score := 0.0
	for l in LINES:
		var n := int(st.get(l[0], 0))
		var score := float(n) / float(l[1])
		if n >= int(l[1]) and score > best_score:
			best_score = score
			best = _fill(l[2], vendor, n)
	if best != "":
		return best
	if not bool(result.get("won", false)):
		return LOST % vendor
	return QUIET[int(result.get("day", 1)) % QUIET.size()] % vendor


static func _fill(t: String, vendor: String, n: int) -> String:
	return t.replace("%d", str(n)).replace("%s", vendor)
