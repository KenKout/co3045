extends Control
## Esc menu inside the hub. The hub keeps running (also solo: nothing is timed here).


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
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 24
	sb.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	v.add_child(Palette.heading("Xóm trọ", 48))
	var first := _button(v, "Đi tiếp", Game.main.clear_screen)
	_button(v, "Hồ sơ của bạn", func(): Game.show_profile(Game.show_hub_menu))
	_button(v, "Bảng tin", func(): Game.show_board(Game.show_hub_menu))
	v.add_child(SettingsPanel.new())
	var leave_text := "Về menu chính"
	if Net.online:
		leave_text = "Đóng phòng, về menu" if Net.is_host() else "Rời phòng"
	_button(v, leave_text, Game.leave_session)
	first.call_deferred("grab_focus")


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 52)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	parent.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Game.main.clear_screen()
