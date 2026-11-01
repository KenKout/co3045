class_name SettingsPanel
extends VBoxContainer
## Volume sliders and the screen-shake toggle. Saved immediately.


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	for entry in [["master", "Âm lượng chung"], ["music", "Nhạc"], ["sfx", "Hiệu ứng"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var l := Palette.label(entry[1], 20, Palette.INK, true)
		l.custom_minimum_size.x = 190
		row.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = Save.setting(entry[0])
		s.custom_minimum_size = Vector2(220, 28)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var key: String = entry[0]
		s.value_changed.connect(func(v):
			Save.set_setting(key, v)
			Audio.apply_volumes())
		s.drag_ended.connect(func(_c): Audio.play("ui_click", 0.0))
		row.add_child(s)
		add_child(row)
	add_child(_toggle("Mũi tên chỉ đường dưới chân", "guide_arrow"))
	var shake := CheckButton.new()
	shake.text = "Rung màn hình"
	shake.button_pressed = Save.setting("shake")
	shake.add_theme_color_override("font_color", Palette.INK)
	shake.add_theme_color_override("font_pressed_color", Palette.INK)
	shake.add_theme_color_override("font_hover_color", Palette.INK)
	shake.add_theme_color_override("font_focus_color", Palette.INK)
	shake.add_theme_font_override("font", Palette.body_bold)
	shake.toggled.connect(func(on): Save.set_setting("shake", on))
	add_child(shake)


func _toggle(text: String, key: String) -> CheckButton:
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = Save.setting(key)
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, Palette.INK)
	b.add_theme_font_override("font", Palette.body_bold)
	b.toggled.connect(func(on): Save.set_setting(key, on))
	return b
