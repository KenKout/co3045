extends Control
## End-of-shift screen over the frozen world.

var result := {}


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
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var won: bool = result.get("won", false)
	var lvl := Levels.get_level(int(result.get("level", 0)))
	v.add_child(Palette.label("%s · %s" % [lvl["name"], result.get("reason", "")], 18, Palette.INK_SOFT, true))
	v.add_child(Palette.heading("Bán đắt hàng!" if won else "Chưa đủ chỉ tiêu", 60, Palette.LEAF if won else Palette.TERRACOTTA_DARK))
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
		["Chỉ tiêu", "%s  (2 sao %s · 3 sao %s)" % [Balance.format_money(int(result.get("target", 0))), Balance.format_money(int(result.get("target", 0) * 1.3)), Balance.format_money(int(result.get("target", 0) * 1.6))]],
		["Đơn đã giao", str(st.get("orders", 0))],
		["Hàng bị đổ", str(st.get("spilled", 0))],
		["Khách bỏ đi", str(st.get("lost_orders", 0))],
	]
	if not lvl["patrols"].is_empty():
		rows.append(["Bị dân phòng bắt", str(st.get("caught", 0))])
	for r in rows:
		grid.add_child(Palette.label(r[0], 19, Palette.INK_SOFT, true))
		grid.add_child(Palette.label(r[1], 19, Palette.INK, true))
	v.add_child(grid)
	var tip := Palette.label(_tip(won, st), 17, Palette.INK)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x = 470
	v.add_child(tip)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	v.add_child(buttons)
	var first: Button = null
	if Net.is_host():
		var has_next := won and int(result.get("level", 0)) + 1 < Levels.count()
		if has_next:
			first = _button(buttons, "Khu tiếp theo", Game.next_level)
		var again := _button(buttons, "Bán lại", Game.restart_level, has_next)
		if first == null:
			first = again
	else:
		buttons.add_child(Palette.label("Chờ chủ phòng chọn...", 18, Palette.INK_SOFT, true))
	var out := _button(buttons, "Về sảnh" if Net.online else "Menu", func():
		if Net.online and not Net.is_host():
			Net.leave()
			Game.show_menu()
		else:
			Game.back_from_level(), true)
	if first == null:
		first = out
	first.call_deferred("grab_focus")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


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
