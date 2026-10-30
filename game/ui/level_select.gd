extends Control
## Solo level select.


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
	v.add_theme_constant_override("separation", 26)
	add_child(v)
	var title := Palette.heading("Chọn khu bán", 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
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
		Game.show_menu())
	v.add_child(back)
	cards.call_deferred("focus_first")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Game.show_menu()
