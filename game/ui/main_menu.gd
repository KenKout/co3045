extends Control
## Title screen: name entry, solo / co-op entry points, how-to-play and settings.

var _name: LineEdit
var _content: VBoxContainer
var _side: PanelContainer
var _first: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	# left-side cream scrim so the title and buttons read over the 3D street
	var scrim := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(Palette.CREAM, 0.94))
	grad.set_color(1, Color(Palette.CREAM, 0.0))
	grad.add_point(0.55, Color(Palette.CREAM, 0.8))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 512
	gt.height = 4
	scrim.texture = gt
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.anchor_right = 0.62
	scrim.anchor_bottom = 1.0
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, {"left": 64, "right": 48, "top": 36, "bottom": 28}[side])
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	margin.add_child(row)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size.x = 420
	row.add_child(col)
	var title := Palette.heading("GÁNH!", 100, Palette.INK)
	title.add_theme_constant_override("line_spacing", -30)
	col.add_child(title)
	var tag := Palette.label("Gánh hàng rong qua phố, đừng để đổ.", 24, Palette.INK, true)
	col.add_child(tag)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	col.add_child(gap)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	var nl := Palette.label("Tên bạn", 20, Palette.INK, true)
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(nl)
	_name = LineEdit.new()
	_name.placeholder_text = "Người bán"
	_name.text = Save.data["name"]
	_name.max_length = 14
	_name.custom_minimum_size = Vector2(250, 48)
	_name.text_changed.connect(func(t):
		Save.data["name"] = t
		Save.save_data())
	name_row.add_child(_name)
	col.add_child(name_row)

	_first = _btn(col, "Chơi một mình", func():
		Net.start_solo(_name.text)
		Game.enter_hub())
	if not OS.has_feature("web"):  # ENet (UDP) is not available in browsers
		_btn(col, "Chơi cùng bạn (mạng LAN)", func():
			Game.show_lobby())
	_btn(col, "Hồ sơ của bạn", func(): Game.show_profile(Game.show_menu), true)
	_btn(col, "Cách chơi", _show_howto, true)
	_btn(col, "Cài đặt", _show_settings, true)
	if OS.get_name() != "Web":
		_btn(col, "Thoát", Game.quit_game, true)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_side = PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 24
	sb.content_margin_bottom = 28
	_side.add_theme_stylebox_override("panel", sb)
	_side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_side.custom_minimum_size.x = 520
	_side.visible = false
	row.add_child(_side)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	_side.add_child(_content)

	var ver := Palette.label("v%s · Godot %s" % [ProjectSettings.get_setting("application/config/version"), Engine.get_version_info()["string"]], 14, Palette.INK_SOFT)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.position += Vector2(-16, -10)
	add_child(ver)
	_first.call_deferred("grab_focus")


func _btn(parent: Control, text: String, cb: Callable, secondary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 54 if not secondary else 44)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if secondary:
		b.add_theme_stylebox_override("normal", Palette.box(Palette.CREAM))
		b.add_theme_stylebox_override("hover", Palette.box(Color.WHITE))
		b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	parent.add_child(b)
	return b


func _open_side(title: String) -> void:
	for c in _content.get_children():
		c.queue_free()
	_side.visible = true
	_content.add_child(Palette.heading(title, 40))


func _show_howto() -> void:
	_open_side("Cách chơi")
	var rows := [
		["Mục tiêu", "Giao đủ đơn để kiếm chỉ tiêu tiền trước khi hết ca. Càng giao nhanh, khách trả càng nhiều."],
		["Gánh hàng", "Ở sạp, E bỏ hàng vào thúng trước, R vào thúng sau. Hai thúng lệch cân thì thúng nhẹ dễ đổ hơn. Đứng lại bấm Q để chuyển một món từ thúng nặng sang thúng nhẹ (mất 0,6 giây, thúng hơi lắc). Bấm C để đổi đòn sang vai kia: thúng trước và thúng sau đổi chỗ. Thúng lắc theo mọi cú tăng tốc, phanh và rẽ."],
		["Rao hàng", "Bấm F để rao: khách gần đó (9 m) sẽ gọi hàng ngay. Nhưng dân phòng trong 12 m cũng nghe thấy và tới xem. Rao xong phải chờ 8 giây mới rao tiếp."],
		["Đổ hàng", "Khi góc lắc vượt vạch đỏ, món dễ vỡ nhất văng ra. Chè %d°, trứng %d°, bánh mì %d°. Giữ Space để thúng hết lắc." % [Balance.ITEMS["che"]["spill_deg"], Balance.ITEMS["trung"]["spill_deg"], Balance.ITEMS["banh_mi"]["spill_deg"]]],
		["Xóm trọ", "Mỗi ngày bán một ca. Sáng ra cổng xóm chọn khu; tối về mua đồ ở Tiệm Cô Tư rồi ngủ trên chõng tre. Tủ đồ mở hồ sơ, thống kê và huy hiệu."],
		["Thời tiết, chó", "Mưa có gió giật làm thúng lắc nhưng khách trả thêm. Bảng tin trong xóm báo trước thời tiết ngày mai. Chó hẻm ngủ: đi rón rén (giữ Space) qua thì không sao, chạy qua là bị rượt, và tiếng sủa gọi dân phòng tới."],
		["Phố xá", "Xe máy bóp còi rồi phanh, nhưng không kịp nếu bạn bước ra sát đầu xe. Dân phòng bắt ai đang gánh hàng: núp dưới mái hiên."],
		["Điều khiển", "W A S D đi · Shift chạy · Space giữ thăng bằng · E lấy / giao · Esc tạm dừng. Có hỗ trợ tay cầm."],
	]
	for r in rows:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.add_child(Palette.label(r[0], 19, Palette.TERRACOTTA_DARK, true))
		var body := Palette.label(r[1], 18, Palette.INK)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 450
		v.add_child(body)
		_content.add_child(v)


func _show_settings() -> void:
	_open_side("Cài đặt")
	_content.add_child(SettingsPanel.new())
