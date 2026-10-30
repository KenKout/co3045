extends Control
## Level select: from the hub gate (in_hub) or the --screen=levels shortcut.

## Opened at the hub gate: going back closes the overlay instead of returning to the menu.
var in_hub := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	var dim := ColorRect.new()
	dim.color = Color(Palette.CREAM, 0.42)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	var title := Palette.heading("Chọn khu bán", 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	if in_hub:
		var sub := Palette.label("Mỗi ngày bán một ca. Bán xong về xóm nghỉ, sáng mai đi tiếp.", 20, Palette.INK, true)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 16)
	top.add_child(Widgets.world_chip())
	var shop := Button.new()
	shop.text = "Tiệm Cô Tư"
	shop.custom_minimum_size = Vector2(200, 48)
	shop.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		Game.show_shop(Game.show_level_select))
	if not in_hub:
		top.add_child(shop)
	v.add_child(top)
	var cards := LevelCards.new()
	cards.picked.connect(func(i): Game.host_start_level(i))
	v.add_child(cards)
	var back := Button.new()
	back.text = "Quay lại"
	back.custom_minimum_size = Vector2(220, 50)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.add_theme_stylebox_override("normal", Palette.box(Palette.CREAM))
	back.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		_back())
	v.add_child(back)
	cards.call_deferred("focus_first")


func _back() -> void:
	if in_hub:
		Game.main.clear_screen()
	else:
		Game.show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
