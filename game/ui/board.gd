extends Control
## Bảng tin in the hub: today's news, every area's stars and side challenges in one place.

var on_back: Callable

## One line of alley news per weekday (Monday first). Later phases add weather and festivals.
const NEWS := [
	"Đầu tuần, chợ sáng đông người đi làm mua bánh mì.",
	"Bà Sáu đầu hẻm khen trứng vịt lộn của xóm mình ngon.",
	"Nghe nói dân phòng tối nay đi tuần sớm. Coi chừng!",
	"Phố cổ đang sửa đường, xe máy chạy ẩu hơn mọi ngày.",
	"Cuối tuần có đám cưới ở chợ đêm, cần người khiêng mâm cỗ.",
	"Thứ Bảy, khách đi chơi đông, ai cũng thèm chè ba màu.",
	"Chủ Nhật, cả xóm nghỉ ngơi. Ra chợ vẫn có khách quen.",
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	var dim := ColorRect.new()
	dim.color = Color(Palette.INK, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := Palette.box(Color("e8c99a"))
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 20
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var w: Dictionary = Game.world_view()
	var day := int(w.get("day", 1))
	var head := HBoxContainer.new()
	head.add_child(Palette.heading("Bảng tin", 48))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var chip := Widgets.world_chip()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	v.add_child(head)
	var news := PanelContainer.new()
	news.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM, Palette.INK, 10, 2, false))
	news.rotation_degrees = -0.6
	var nv0 := VBoxContainer.new()
	nv0.add_theme_constant_override("separation", 2)
	nv0.add_child(Palette.label("Tin trong xóm: " + NEWS[(day - 1) % NEWS.size()], 19, Palette.INK, true))
	var today: Dictionary = Balance.WEATHER[String(w.get("weather", "sun"))]
	var tomorrow: Dictionary = Balance.WEATHER[String(w.get("tomorrow", "sun"))]
	nv0.add_child(Palette.label("Hôm nay: %s. %s" % [today["name"], today["desc"]], 17, Palette.INK_SOFT, true))
	nv0.add_child(Palette.label("Dự báo ngày mai: %s" % tomorrow["name"], 17, Color("3d5a80"), true))
	var fest := String(w.get("festival", ""))
	var fest_next := String(w.get("festival_tomorrow", ""))
	if fest != "":
		nv0.add_child(Palette.label("Hôm nay là %s! %s" % [Balance.FESTIVALS[fest]["name"], Balance.FESTIVALS[fest]["desc"]], 18, Color("c0392b"), true))
	elif fest_next != "":
		nv0.add_child(Palette.label("Ngày mai là %s, nhớ ra phố sớm!" % Balance.FESTIVALS[fest_next]["name"], 17, Color("c0392b"), true))
	if String(w.get("diary", "")) != "":
		nv0.add_child(Palette.label("Ca gần nhất: " + String(w["diary"]), 17, Palette.TERRACOTTA_DARK, true))
	var fr: Dictionary = w.get("friends", {})
	var hearts := []
	for id in Regulars.LIST:
		hearts.append("%s ♥%d" % [Regulars.LIST[id]["name"], Regulars.hearts(fr, id)])
	nv0.add_child(Palette.label("Khách quen: " + "  ·  ".join(hearts), 17, Color("a23b5a"), true))
	news.add_child(nv0)
	v.add_child(news)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for i in Levels.count():
		var cfg := Levels.get_level(i)
		var note := PanelContainer.new()
		note.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM, Palette.INK, 10, 2, false))
		note.custom_minimum_size.x = 420
		note.rotation_degrees = [0.5, -0.4, -0.3, 0.6][i % 4]
		grid.add_child(note)
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", 2)
		note.add_child(nv)
		var top := HBoxContainer.new()
		top.add_child(Palette.label(cfg["name"], 20, Palette.TERRACOTTA_DARK, true))
		var s2 := Control.new()
		s2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(s2)
		for k in 3:
			top.add_child(Widgets.StarIcon.new(20, k < Game.world_stars(i)))
		nv.add_child(top)
		if not Game.world_unlocked(i) and not Game.cli.has("unlock-all"):
			nv.add_child(Palette.label("Chưa mở: đạt 1 sao ở khu trước.", 16, Palette.INK_SOFT))
			continue
		var done := Game.world_challenges(i)
		for c in cfg.get("challenges", []):
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 8)
			r.add_child(Widgets.Stamp.new(18, done.has(c["id"])))
			r.add_child(Palette.label(c["text"], 16, Palette.INK if done.has(c["id"]) else Palette.INK_SOFT))
			nv.add_child(r)

	var back := Button.new()
	back.text = "Đóng"
	back.custom_minimum_size = Vector2(200, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_back)
	v.add_child(back)
	back.call_deferred("grab_focus")


func _back() -> void:
	Audio.play("ui_click", 0.0)
	if on_back.is_valid():
		on_back.call()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
