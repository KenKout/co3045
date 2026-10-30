extends Control
## Tiệm Cô Tư: spend the host's wallet on upgrades between shifts.

## Called when the player leaves the shop (returns to the screen that opened it).
var on_back: Callable

var _body: VBoxContainer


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
	var panel := PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 22
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = 860
	center.add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	panel.add_child(_body)
	_rebuild()


func _rebuild(focus_id := "") -> void:
	for c in _body.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_child(Palette.heading("Tiệm Cô Tư", 52))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var chip := Widgets.world_chip()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	_body.add_child(head)
	_body.add_child(Palette.label("Đồ nghề tốt giúp gánh xa, gánh nhiều. Tiền lấy từ ví (lãi sau mỗi ca).", 18, Palette.INK_SOFT))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var first: Button = null
	var focus: Button = null
	for id in Balance.UPGRADES:
		var b := _row(grid, id)
		if first == null and not b.disabled:
			first = b
		if id == focus_id:
			focus = b

	var back := Button.new()
	back.text = "Quay lại"
	back.custom_minimum_size = Vector2(220, 50)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.add_theme_stylebox_override("normal", Palette.box(Palette.CREAM))
	back.pressed.connect(_back)
	_body.add_child(back)
	var f: Button = focus if focus and not focus.disabled else (first if first else back)
	f.call_deferred("grab_focus")


func _row(parent: Control, id: String) -> Button:
	var up: Dictionary = Balance.UPGRADES[id]
	var tier := Save.upgrade_tier(id)
	var max_tier: int = up["costs"].size()
	var cost := Balance.upgrade_cost(id, tier)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Palette.box(Color.WHITE if cost >= 0 else Palette.PAPER, Palette.INK, 14, 2, false))
	card.custom_minimum_size.x = 384
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var top := HBoxContainer.new()
	top.add_child(Palette.label(up["name"], 20, Palette.INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	for k in max_tier:
		var pip := Widgets.Stamp.new(18, k < tier)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(pip)
	v.add_child(top)
	var desc := Palette.label(up["desc"], 16, Palette.INK_SOFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 340
	v.add_child(desc)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 18)
	if cost < 0:
		b.text = "Đã nâng tối đa"
		b.disabled = true
	else:
		b.text = "Mua · %s" % Balance.format_money(cost)
		b.disabled = Save.wallet() < cost
	b.pressed.connect(func():
		if Save.buy_upgrade(id):
			Game.push_world()
			Audio.play("deliver", 0.0)
			Game.main.toast("Đã mua %s. Cô Tư: \"%s\"" % [up["name"], ["Dùng bền nha con!", "Đồ tốt đó, gánh cho vững!", "Cô bớt cho con chút rồi đó."][randi() % 3]])
			_rebuild(id))
	v.add_child(b)
	return b


func _back() -> void:
	Audio.play("ui_click", 0.0)
	if on_back.is_valid():
		on_back.call()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
