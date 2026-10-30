class_name LevelCards
extends GridContainer
## Grid of level tiles (3 per row). A tile shows time of day, name, goal, stars and lock state.

signal picked(level_id: int)

var enabled := true
var _first: Button


func _ready() -> void:
	columns = 3
	add_theme_constant_override("h_separation", 16)
	add_theme_constant_override("v_separation", 14)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in Levels.count():
		add_child(_tile(i))


func focus_first() -> void:
	if _first:
		_first.grab_focus()


func _tile(i: int) -> Button:
	var cfg := Levels.get_level(i)
	var unlocked := Game.world_unlocked(i) or Game.cli.has("unlock-all")
	var b := Button.new()
	b.custom_minimum_size = Vector2(330, 222)
	b.disabled = not unlocked or not enabled
	var normal := Palette.box(Palette.CREAM)
	normal.content_margin_left = 0
	normal.content_margin_right = 0
	normal.content_margin_top = 0
	b.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color.WHITE
	hover.border_color = Palette.TERRACOTTA
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var dis := normal.duplicate()
	dis.bg_color = Color("e6d3b3")
	dis.shadow_size = 0
	b.add_theme_stylebox_override("disabled", dis)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	b.add_child(v)
	var band := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Palette.NIGHT if cfg["night"] else (Palette.TURMERIC_LIGHT if i % 2 == 0 else Color("f29e6b"))
	bs.corner_radius_top_left = Palette.RADIUS - 3
	bs.corner_radius_top_right = Palette.RADIUS - 3
	bs.content_margin_left = 18
	bs.content_margin_top = 14
	bs.content_margin_bottom = 10
	band.add_theme_stylebox_override("panel", bs)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.custom_minimum_size.y = 72
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", -8)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := Palette.CREAM if cfg["night"] else Palette.INK
	bv.add_child(Palette.label("Màn %d" % i if i > 0 else "Hướng dẫn", 16, fg, true))
	bv.add_child(Palette.heading(cfg["name"], 30, fg))
	band.add_child(bv)
	v.add_child(band)
	var body := VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 6)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 18)
	m.add_child(body)
	v.add_child(m)
	var blurb := Palette.label(cfg["blurb"] if unlocked else "Đạt ít nhất 1 sao ở màn trước để mở.", 14, Palette.INK)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(294, 58)
	blurb.max_lines_visible = 3
	blurb.tooltip_text = cfg["blurb"]
	body.add_child(blurb)
	body.add_child(Palette.label("Chỉ tiêu %s · %d:%02d" % [Balance.format_money(Balance.scaled_target(cfg["target"], Net.player_count())), cfg["time"] / 60, cfg["time"] % 60], 15, Palette.INK_SOFT, true))
	var stars := HBoxContainer.new()
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 3:
		stars.add_child(Widgets.StarIcon.new(26, k < Game.world_stars(i)))
	var gap := Control.new()
	gap.custom_minimum_size.x = 14
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.add_child(gap)
	# Side challenges: one stamp each, the list itself is in the tooltip.
	var done := Game.world_challenges(i)
	var tips := ["Thử thách:"]
	for c in cfg.get("challenges", []):
		var st := Widgets.Stamp.new(22, done.has(c["id"]))
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stars.add_child(st)
		tips.append(("[x] " if done.has(c["id"]) else "[ ] ") + c["text"])
	if unlocked:
		b.tooltip_text = "\n".join(tips)
	body.add_child(stars)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		picked.emit(i))
	if _first == null and unlocked and enabled:
		_first = b
	return b
