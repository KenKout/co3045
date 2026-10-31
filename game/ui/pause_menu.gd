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
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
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
	v.add_child(SettingsPanel.new())
	_button(v, "Rời phiên chơi" if Net.online and not Net.is_host() else "Bỏ ca, về xóm", func():
		get_tree().paused = false
		if Net.online and not Net.is_host():
			Game.leave_session()
		else:
			Game.back_from_level())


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
