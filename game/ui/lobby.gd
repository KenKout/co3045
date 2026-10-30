extends Control
## LAN lobby: open a room or join one by IP, see who is in, host picks the level.

var _body: VBoxContainer
var _status: Label
var _ip: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	var dim := ColorRect.new()
	dim.color = Color(Palette.CREAM, 0.42)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 18)
	center.add_child(_body)
	Net.roster_changed.connect(_rebuild)
	Net.join_succeeded.connect(_rebuild)
	Net.join_failed.connect(func(reason):
		_rebuild()
		_set_status(reason, true))
	_rebuild()


func _exit_tree() -> void:
	if Net.roster_changed.is_connected(_rebuild):
		Net.roster_changed.disconnect(_rebuild)
	if Net.join_succeeded.is_connected(_rebuild):
		Net.join_succeeded.disconnect(_rebuild)


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _set_status(text: String, bad := false) -> void:
	if is_instance_valid(_status):
		_status.text = text
		_status.add_theme_color_override("font_color", Palette.DANGER if bad else Palette.INK_SOFT)


func _rebuild() -> void:
	_clear()
	if Net.online and Net.roster.has(Net.local_id()):
		_room_view()
	else:
		_connect_view()


func _connect_view() -> void:
	var title := Palette.heading("Chơi cùng bạn", 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_body.add_child(row)

	var host_p := _card(row, "Mở phòng", "Bạn làm chủ phòng. Bạn bè cùng mạng LAN/Wi-Fi nhập IP của bạn để vào.")
	_button(host_p, "Mở phòng", func():
		var err := Net.host(Save.data["name"])
		if err != OK:
			_set_status("Không mở được phòng ở cổng %d (lỗi %d). Có thể cổng đang bị dùng." % [Net.PORT, err], true)
		else:
			Game.enter_hub())

	var join_p := _card(row, "Vào phòng", "Nhập địa chỉ IP mà chủ phòng thấy trên màn hình của họ.")
	_ip = LineEdit.new()
	_ip.text = Save.data["last_ip"]
	_ip.placeholder_text = "Ví dụ 192.168.1.20"
	_ip.custom_minimum_size = Vector2(300, 48)
	join_p.add_child(_ip)
	_button(join_p, "Vào phòng", func():
		var ip := _ip.text.strip_edges()
		if not ip.is_valid_ip_address():
			_set_status("Địa chỉ IP không hợp lệ.", true)
			return
		Save.data["last_ip"] = ip
		Save.save_data()
		var err := Net.join(ip, Save.data["name"])
		if err != OK:
			_set_status("Không tạo được kết nối (lỗi %d)." % err, true)
		else:
			_set_status("Đang kết nối tới %s..." % ip))

	_status = Palette.label("", 18, Palette.INK_SOFT, true)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(_status)
	var back := _button(_body, "Quay lại", func():
		Net.leave()
		Game.show_menu(), true)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _room_view() -> void:
	var title := Palette.heading("Phòng của %s" % Net.roster[1]["name"] if Net.roster.has(1) else "Phòng chơi", 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(title)
	if Net.is_host():
		var ips := []
		for a in IP.get_local_addresses():
			if a.is_valid_ip_address() and not ":" in a and not a.begins_with("127.") and not a.begins_with("169.254"):
				ips.append(a)
		# Home/school Wi-Fi ranges first; container/VPN bridges (172.x) last.
		ips.sort_custom(func(x, y): return (0 if x.begins_with("192.168.") or x.begins_with("10.") else 1) < (0 if y.begins_with("192.168.") or y.begins_with("10.") else 1))
		ips = ips.slice(0, 2)
		var info := Palette.label("Bạn bè nhập IP: %s   ·   cổng %d" % [", ".join(ips) if not ips.is_empty() else "127.0.0.1", Net.PORT], 20, Palette.INK, true)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(info)
	var people := HBoxContainer.new()
	people.alignment = BoxContainer.ALIGNMENT_CENTER
	people.add_theme_constant_override("separation", 12)
	for id in Net.sorted_ids():
		var r: Dictionary = Net.roster[id]
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Palette.box(Palette.PLAYER_COLORS[int(r["slot"]) % 4], Palette.INK, 14))
		chip.add_child(Palette.label(r["name"] + ("  (chủ phòng)" if id == 1 else "") + ("  · bạn" if id == Net.local_id() else ""), 19, Palette.INK, true))
		people.add_child(chip)
	_body.add_child(people)
	var count := Palette.label("%d/%d người · mâm cỗ ở Chợ Đêm cần ít nhất 2 người" % [Net.player_count(), Net.MAX_PLAYERS], 16, Palette.INK_SOFT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(count)
	if Net.is_host():
		var world_row := HBoxContainer.new()
		world_row.alignment = BoxContainer.ALIGNMENT_CENTER
		world_row.add_theme_constant_override("separation", 16)
		world_row.add_child(Widgets.world_chip())
		_button(world_row, "Tiệm Cô Tư", func(): Game.show_shop(Game.show_lobby))
		_body.add_child(world_row)
	var cards := LevelCards.new()
	cards.enabled = Net.is_host()
	cards.picked.connect(func(i): Game.host_start_level(i))
	_body.add_child(cards)
	if not Net.is_host():
		var wait := Palette.label("Đang chờ chủ phòng về xóm trọ...", 20, Palette.INK, true)
		wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(wait)
	_status = Palette.label("", 18, Palette.INK_SOFT, true)
	_body.add_child(_status)
	var leave := _button(_body, "Đóng phòng" if Net.is_host() else "Rời phòng", func():
		Net.leave()
		Game.show_menu(), true)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if Net.is_host():
		cards.call_deferred("focus_first")
	else:
		leave.call_deferred("grab_focus")


func _card(parent: Control, title: String, text: String) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 20
	sb.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(380, 250)
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Palette.heading(title, 34))
	var l := Palette.label(text, 18, Palette.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 320
	v.add_child(l)
	return v


func _button(parent: Control, text: String, cb: Callable, secondary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 52)
	if secondary:
		b.add_theme_stylebox_override("normal", Palette.box(Palette.CREAM))
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	parent.add_child(b)
	return b
