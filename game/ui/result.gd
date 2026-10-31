extends Control
## End-of-shift screen over the frozen world.

var result := {}
## True when reopened after the shop: skip the star sounds and keep the stars filled.
var replay := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	var dim := ColorRect.new()
	dim.color = Color(Palette.INK, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 28
	sb.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = 860
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var won: bool = result.get("won", false)
	var lvl := Levels.get_level(int(result.get("level", 0)))
	v.add_child(Palette.label("Ngày %d · %s · %s · %s" % [int(result.get("day", 1)), Balance.weekday(int(result.get("day", 1))), lvl["name"], result.get("reason", "")], 18, Palette.INK_SOFT, true))
	v.add_child(Palette.heading("Bán đắt hàng!" if won else "Chưa đủ chỉ tiêu", 52, Palette.LEAF if won else Palette.TERRACOTTA_DARK))
	var stars := HBoxContainer.new()
	stars.add_theme_constant_override("separation", 10)
	var star_nodes := []
	for k in 3:
		var s := Widgets.StarIcon.new(54, false)
		stars.add_child(s)
		star_nodes.append(s)
	v.add_child(stars)
	var n_stars := int(result.get("stars", 0))
	for k in n_stars:
		if replay:
			star_nodes[k].set_filled(true)
			continue
		var tw := create_tween()
		tw.tween_interval(0.35 + 0.3 * k)
		tw.tween_callback(func():
			star_nodes[k].set_filled(true)
			star_nodes[k].pivot_offset = Vector2(27, 27)
			star_nodes[k].scale = Vector2.ONE * 1.4
			Audio.play("pickup", 0.0)
			create_tween().tween_property(star_nodes[k], "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))

	var st: Dictionary = result.get("stats", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	var rows := [
		["Doanh thu", Balance.format_money(int(result.get("money", 0)))],
		["Chỉ tiêu", Balance.format_money(int(result.get("target", 0)))],
		["2 sao / 3 sao", "%s / %s" % [Balance.format_money(int(result.get("target", 0) * 1.3)), Balance.format_money(int(result.get("target", 0) * 1.6))]],
		["Tiền vốn hàng", "-" + Balance.format_money(int(st.get("goods_cost", 0)))],
		["Đơn đã giao", str(st.get("orders", 0))],
		["Hàng bị đổ", str(st.get("spilled", 0))],
		["Khách bỏ đi", str(st.get("lost_orders", 0))],
	]
	if not lvl["bikes"].is_empty():
		rows.append(["Bị xe quẹt", str(st.get("hits", 0))])
	if not lvl["patrols"].is_empty():
		rows.append(["Bị dân phòng bắt", str(st.get("caught", 0))])
	if "".join(lvl["map"]).contains("g"):
		rows.append(["Bị chó đớp", str(st.get("bitten", 0))])
	if int(st.get("burns", 0)) > 0:
		rows.append(["Bị phở làm bỏng", str(st.get("burns", 0))])
	var reg: Dictionary = result.get("regular", {})
	if not reg.is_empty():
		var rn: String = Regulars.LIST[String(reg["id"])]["name"]
		rows.append([rn, "♥ %d/%d%s" % [int(reg["hearts"]), Regulars.MAX_HEARTS, ("  (+%d)" % int(reg["served"])) if int(reg["served"]) > 0 else "  (chưa phục vụ)"]])
		if int(reg["gift"]) > 0:
			rows.append(["Quà của " + rn, "+" + Balance.format_money(int(reg["gift"]))])
	for r in rows:
		grid.add_child(Palette.label(r[0], 19, Palette.INK_SOFT, true))
		grid.add_child(Palette.label(r[1], 19, Palette.INK, true))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	cols.add_child(grid)
	cols.add_child(_challenges(lvl))
	v.add_child(cols)
	var gain := int(result.get("wallet_gain", 0))
	var bank := Palette.label("Lãi vào ví %s: +%s" % ["của bạn" if Net.is_host() else "chủ phòng", Balance.format_money(gain)], 22, Palette.LEAF, true)
	v.add_child(bank)
	if result.has("diary"):
		var diary := Palette.label("Nhật ký: " + String(result["diary"]), 18, Palette.TERRACOTTA_DARK, true)
		diary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		diary.custom_minimum_size.x = 760
		v.add_child(diary)
	var tip := Palette.label(_tip(won, st), 17, Palette.INK)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x = 760
	v.add_child(tip)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	v.add_child(buttons)
	var first: Button = null
	# One shift per day: after the result everybody goes back to the hub for the evening.
	if Net.is_host():
		first = _button(buttons, "Về xóm trọ", Game.enter_hub)
	else:
		buttons.add_child(Palette.label("Chờ chủ phòng về xóm...", 18, Palette.INK_SOFT, true))
		first = _button(buttons, "Rời phòng", Game.leave_session, true)
	first.call_deferred("grab_focus")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


## One line per side challenge: stamp, text, and "+40.000đ" when first completed this shift.
func _challenges(lvl: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(Palette.label("Thử thách", 19, Palette.TERRACOTTA_DARK, true))
	var met: Array = result.get("met", [])
	var fresh: Array = result.get("fresh", [])
	var before: Array = Save.challenges_done(int(result.get("level", 0)))
	for c in lvl.get("challenges", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ok := met.has(c["id"])
		row.add_child(Widgets.Stamp.new(22, ok))
		row.add_child(Palette.label(c["text"], 18, Palette.INK if ok else Palette.INK_SOFT, ok))
		if fresh.has(c["id"]):
			row.add_child(Palette.label("Mới! +%s" % Balance.format_money(Balance.CHALLENGE_BONUS), 18, Palette.LEAF, true))
		elif Net.is_host() and before.has(c["id"]):
			row.add_child(Palette.label("(đã đạt trước đó)", 16, Palette.INK_SOFT))
		box.add_child(row)
	return box


func _tip(won: bool, st: Dictionary) -> String:
	if int(st.get("spilled", 0)) >= 4:
		return "Mẹo: đổ nhiều hàng quá. Giữ Space khi rẽ hoặc dừng, và đừng chạy khi gánh chè hay trứng."
	if int(st.get("lost_orders", 0)) >= 3:
		return "Mẹo: nhiều khách bỏ đi. Lấy đủ hàng cho hai đơn gần nhau rồi giao một lượt."
	if int(st.get("caught", 0)) > 0:
		return "Mẹo: dân phòng chỉ đuổi người đang gánh hàng. Thấy vùng nhìn đỏ thì núp dưới mái hiên."
	return "Mẹo: khách trả thêm tới 40% khi được giao sớm." if won else "Mẹo: chọn đơn gần sạp trước, giao xong mới lấy tiếp."


func _button(parent: Control, text: String, cb: Callable, secondary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 52)
	if secondary:
		b.add_theme_stylebox_override("normal", Palette.box(Color.WHITE))
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	parent.add_child(b)
	return b
