extends Control
## Pause overlay. Solo play freezes the world; online play keeps running for everyone.

var level: Node
var _first: Button
var _close_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(Palette.INK, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 28
	sb.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 32)
	panel.add_child(cols)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cols.add_child(v)
	var rule := ColorRect.new()
	rule.color = Color(Palette.INK, 0.18)
	rule.custom_minimum_size.x = 2
	cols.add_child(rule)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	cols.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	var keys_page := _shortcuts()
	var settings_page := SettingsPanel.new()
	settings_page.visible = false
	right.add_child(keys_page)
	right.add_child(settings_page)
	var tab_keys := _tab(tabs, "Phím tắt", true)
	var tab_set := _tab(tabs, "Cài đặt", false)
	tab_keys.pressed.connect(func():
		keys_page.visible = true
		settings_page.visible = false
		tab_keys.button_pressed = true
		tab_set.button_pressed = false)
	tab_set.pressed.connect(func():
		keys_page.visible = false
		settings_page.visible = true
		tab_keys.button_pressed = false
		tab_set.button_pressed = true)
	v.add_child(Palette.heading("Tạm nghỉ", 52))
	if Net.online:
		v.add_child(Palette.label("Đang chơi mạng: ca bán vẫn tiếp tục.", 18, Palette.INK_SOFT))
	var done: Array = Save.challenges_done(level.level_id) if Net.is_host() else []
	for c in level.cfg.get("challenges", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(Widgets.Stamp.new(20, done.has(c["id"])))
		row.add_child(Palette.label(c["text"], 17, Palette.INK_SOFT, true))
		v.add_child(row)
	_first = _button(v, "Gánh tiếp", toggle)
	if Net.is_host() and not level.cfg["tutorial"]:
		_close_btn = _button(v, "Dọn hàng về sớm", func():
			toggle()
			level.shift.close_early())
	if Net.is_host():
		_button(v, "Bán lại từ đầu", func():
			toggle()
			Game.restart_level())
	_button(v, "Rời phiên chơi" if Net.online and not Net.is_host() else "Bỏ ca, về xóm", func():
		get_tree().paused = false
		if Net.online and not Net.is_host():
			Game.leave_session()
		else:
			Game.back_from_level())


## Shortcut table: action, keyboard key-caps, gamepad button.
func _shortcuts() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 7)
	for head in ["", "Bàn phím", "Tay cầm"]:
		grid.add_child(Palette.label(head, 15, Palette.INK_SOFT, true))
	for r in Controls.ROWS:
		var what := VBoxContainer.new()
		what.add_theme_constant_override("separation", -4)
		what.add_child(Palette.label(r[0], 17, Palette.INK, true))
		if r[3] != "":
			what.add_child(Palette.label(r[3], 13, Palette.INK_SOFT))
		grid.add_child(what)
		var keys := HBoxContainer.new()
		keys.add_theme_constant_override("separation", 4)
		keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for k in r[1]:
			keys.add_child(Controls.keycap(k))
		grid.add_child(keys)
		var pad := Palette.label(r[2], 15, Palette.INK_SOFT, true)
		pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(pad)
	box.add_child(grid)
	return box


func _tab(parent: Control, text: String, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(150, 44)
	b.add_theme_stylebox_override("normal", Palette.box(Color.WHITE))
	b.add_theme_stylebox_override("pressed", Palette.box(Palette.TURMERIC))
	b.add_theme_stylebox_override("hover_pressed", Palette.box(Palette.TURMERIC_LIGHT))
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(func(): Audio.play("ui_click", 0.0))
	parent.add_child(b)
	return b


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 54)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	parent.add_child(b)
	return b


func toggle() -> void:
	visible = not visible
	if not Net.online:
		get_tree().paused = visible
	if visible:
		if _close_btn:
			var met: bool = level.shift.money >= level.shift.target
			_close_btn.text = "Dọn hàng về sớm" + (" (đã đạt chỉ tiêu)" if met else " (chưa đạt: tính là thua)")
		_first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		toggle()
		get_viewport().set_input_as_handled()
