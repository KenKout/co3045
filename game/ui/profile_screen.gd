extends Control
## Hồ sơ: the player's own profile. Tabs: look (3D preview, name, hat), lifetime stats and
## per-level bests, badges. Everything here is personal (Save.profile()), also in co-op.

var on_back: Callable

var _tab := 0
var _body: VBoxContainer
var _tabs: Array[Button] = []
var _content: Control
var _preview_root: Node3D
var _preview_model: Node3D
var _look_rows: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Palette.theme
	var dim := ColorRect.new()
	dim.color = Color(Palette.INK, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 20
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(1000, 600)
	center.add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	panel.add_child(_body)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(Palette.heading("Hồ sơ", 48))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	for t in ["Nhân vật", "Thống kê", "Huy hiệu"]:
		var b := Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(150, 46)
		b.add_theme_font_size_override("font_size", 19)
		var idx := _tabs.size()
		b.pressed.connect(func():
			Audio.play("ui_click", 0.0)
			_show(idx))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(b)
		_tabs.append(b)
	_body.add_child(head)
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_content)
	var back := Button.new()
	back.text = "Xong"
	back.custom_minimum_size = Vector2(220, 50)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_back)
	_body.add_child(back)
	_show(int(Game.cli.get("profile-tab", "0")))


func _show(i: int) -> void:
	_tab = i
	for k in _tabs.size():
		var active := k == i
		_tabs[k].add_theme_stylebox_override("normal", Palette.box(Palette.TURMERIC if active else Palette.CREAM, Palette.INK, 14))
	for c in _content.get_children():
		c.queue_free()
	_preview_root = null
	match i:
		0: _look_tab()
		1: _stats_tab()
		2: _badges_tab()
	_tabs[i].call_deferred("grab_focus")


# ---------------------------------------------------------------- look
func _look_tab() -> void:
	var p: Dictionary = Save.profile()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	_content.add_child(row)

	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(300, 380)
	svc.stretch = true
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, Palette.INK, 16, 3, false))
	frame.add_child(svc)
	row.add_child(frame)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	_preview_root = Node3D.new()
	vp.add_child(_preview_root)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8dcc8")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_preview_root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.1
	_preview_root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.35, 6.4)
	_preview_root.add_child(cam)
	cam.look_at(Vector3(0, 0.85, 0), Vector3.UP)
	_rebuild_preview()

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(Palette.heading(Profile.title(p, Levels.count()), 34, Palette.TERRACOTTA_DARK))
	var st: Dictionary = p["stats"]
	v.add_child(Palette.label("%d huy hiệu · %d ca đã bán · chơi %s" % [Profile.badge_count(p, Levels.count()), int(st.get("shifts", 0)), _duration(float(p.get("play_time", 0.0)))], 18, Palette.INK_SOFT, true))

	v.add_child(Palette.label("Tên", 19, Palette.INK, true))
	var name_edit := LineEdit.new()
	name_edit.text = Save.data["name"]
	name_edit.placeholder_text = "Người bán"
	name_edit.max_length = 14
	name_edit.custom_minimum_size = Vector2(320, 46)
	name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_edit.text_changed.connect(func(t):
		Save.data["name"] = t
		Save.save_data())
	name_edit.focus_exited.connect(Net.update_look)
	v.add_child(name_edit)

	_look_rows = VBoxContainer.new()
	_look_rows.add_theme_constant_override("separation", 6)
	v.add_child(_look_rows)
	_fill_look_rows()


## One row per look option: steppers for face and outfit, swatches for colours.
func _fill_look_rows() -> void:
	for c in _look_rows.get_children():
		c.queue_free()
	var look := Save.look()
	for key in ["head", "body", "skin", "hair", "top", "bottom", "shoes", "hat"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var lbl := Palette.label(PlayerLook.SLOT_NAMES[key], 16, Palette.INK, true)
		lbl.custom_minimum_size.x = 168
		row.add_child(lbl)
		if key in ["head", "body"]:
			var prev := _small_button("‹", func(): _set_look_key(key, wrapi(int(look[key]) - 1, 0, PlayerLook.size_of(key))))
			prev.custom_minimum_size = Vector2(48, 34)
			row.add_child(prev)
			var n := Palette.label("Kiểu %d / %d" % [int(look[key]) + 1, PlayerLook.size_of(key)], 16, Palette.INK, true)
			n.custom_minimum_size.x = 96
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(n)
			var nxt := _small_button("›", func(): _set_look_key(key, wrapi(int(look[key]) + 1, 0, PlayerLook.size_of(key))))
			nxt.custom_minimum_size = Vector2(48, 34)
			row.add_child(nxt)
		else:
			for k in PlayerLook.size_of(key):
				var value := k if not (key == "hat" and k == Profile.HAT_COLORS.size()) else -1
				row.add_child(_swatch(PlayerLook.swatch(key, k), int(look[key]) == value, func(): _set_look_key(key, value),
					(Profile.HAT_NAMES[k] if k < Profile.HAT_NAMES.size() else "Không đội nón") if key == "hat" else ""))
		_look_rows.add_child(row)
	var dice := _small_button("Ngẫu nhiên", func():
		var r := RandomNumberGenerator.new()
		r.randomize()
		var v := PlayerLook.random(r)
		v["hat"] = int(Save.look()["hat"])
		_apply_look(v))
	dice.custom_minimum_size.x = 150
	dice.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_look_rows.add_child(dice)


func _swatch(c: Color, selected: bool, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(30, 30)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_ALL
	var none := c.a < 0.01
	var fill := Palette.PAPER if none else c
	b.add_theme_stylebox_override("normal", Palette.box(fill, Palette.TERRACOTTA if selected else Palette.INK, 8, 4 if selected else 2, false))
	b.add_theme_stylebox_override("hover", Palette.box(fill.lightened(0.15), Palette.INK, 8, 3, false))
	b.add_theme_stylebox_override("focus", Palette.box(fill, Palette.TURMERIC, 8, 4, false))
	if none:
		b.text = "×"
		b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	return b


func _set_look_key(key: String, value: int) -> void:
	var v := Save.look()
	v[key] = value
	_apply_look(v)


func _apply_look(v: Dictionary) -> void:
	Save.set_look(v)
	Net.update_look()
	_rebuild_preview()
	_fill_look_rows.call_deferred()


func _small_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(90, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	return b


func _rebuild_preview() -> void:
	if _preview_model:
		_preview_model.queue_free()
	_preview_model = Node3D.new()
	_preview_root.add_child(_preview_model)
	var look := Save.look()
	var cm := CharacterModel.from_look(look, 1.45)
	_preview_model.add_child(cm)
	Player.add_hat(_preview_model, int(look["hat"]))
	var pole := PoleRig.new(Balance.POLE_HALF)
	pole.position = Vector3(0.24, Player.SHOULDER_Y, 0)
	_preview_model.add_child(pole)
	pole.bend(0.03)


func _process(dt: float) -> void:
	if is_instance_valid(_preview_model):
		_preview_model.rotation.y += dt * 0.6


# ---------------------------------------------------------------- stats
func _stats_tab() -> void:
	var p: Dictionary = Save.profile()
	var s: Dictionary = p["stats"]
	var dl: Dictionary = s.get("delivered", {})
	var items := 0
	for id in dl:
		items += int(dl[id])
	var spilled := int(s.get("spilled", 0))
	var spill_rate := 100.0 * spilled / maxf(1.0, items + spilled)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	_content.add_child(row)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	left.add_child(Palette.label("Cả đời gánh hàng", 21, Palette.TERRACOTTA_DARK, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 3)
	left.add_child(grid)
	var rows := [
		["Ca đã bán", "%d (thắng %d)" % [int(s.get("shifts", 0)), int(s.get("wins", 0))]],
		["Đơn đã giao", str(int(s.get("orders", 0)))],
		["Bánh mì / Trứng / Chè", "%d / %d / %d" % [int(dl.get("banh_mi", 0)), int(dl.get("trung", 0)), int(dl.get("che", 0))]],
		["Dừa / Phở / Nước mía", "%d / %d / %d" % [int(dl.get("dua", 0)), int(dl.get("pho", 0)), int(dl.get("nuoc_mia", 0))]],
		["Mâm cỗ đã khiêng", str(int(s.get("trays", 0)))],
		["Doanh thu bạn mang về", Balance.format_money(int(s.get("earned", 0)))],
		["Hàng bị đổ", "%d (%.0f%% số món)" % [spilled, spill_rate]],
		["Ca thắng không đổ món nào", str(int(s.get("clean_wins", 0)))],
		["Bị xe quẹt", str(int(s.get("hits", 0)))],
		["Bị dân phòng bắt / chó đớp", "%d / %d" % [int(s.get("caught", 0)), int(s.get("bitten", 0))]],
		["Quãng đường gánh", "%.2f km" % (float(s.get("distance", 0.0)) / 1000.0)],
		["Thời gian chạy", _duration(float(s.get("run_time", 0.0)))],
		["Thời gian chơi", _duration(float(p.get("play_time", 0.0)))],
	]
	for r in rows:
		grid.add_child(Palette.label(r[0], 18, Palette.INK_SOFT, true))
		grid.add_child(Palette.label(r[1], 18, Palette.INK, true))

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	right.add_child(Palette.label("Từng khu bán", 21, Palette.TERRACOTTA_DARK, true))
	var lv := GridContainer.new()
	lv.columns = 4
	lv.add_theme_constant_override("h_separation", 22)
	lv.add_theme_constant_override("v_separation", 6)
	right.add_child(lv)
	for h in ["Khu", "Sao", "Cao nhất", "Số ca"]:
		lv.add_child(Palette.label(h, 16, Palette.INK_SOFT, true))
	for i in Levels.count():
		var d: Dictionary = p["levels"].get(str(i), {})
		lv.add_child(Palette.label(Levels.get_level(i)["name"], 18, Palette.INK, true))
		var stars := HBoxContainer.new()
		for k in 3:
			stars.add_child(Widgets.StarIcon.new(20, k < int(d.get("stars", 0))))
		lv.add_child(stars)
		lv.add_child(Palette.label(Balance.format_money(int(d.get("best", 0))) if d.has("best") else "—", 18, Palette.INK))
		lv.add_child(Palette.label(str(int(d.get("plays", 0))), 18, Palette.INK))
	var note := Palette.label("Số liệu tính phần của riêng bạn, kể cả khi chơi cùng bạn bè.", 15, Palette.INK_SOFT)
	right.add_child(note)


# ---------------------------------------------------------------- badges
func _badges_tab() -> void:
	var list := Profile.badges(Save.profile(), Levels.count())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_content.add_child(grid)
	for b in list:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Palette.box(Color.WHITE if b["done"] else Palette.PAPER, Palette.INK, 12, 2, false))
		card.custom_minimum_size = Vector2(226, 0)
		grid.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		card.add_child(h)
		var stamp := Widgets.Stamp.new(30, b["done"])
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(stamp)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(Palette.label(b["name"], 17, Palette.INK if b["done"] else Palette.INK_SOFT, true))
		var dsc := Palette.label(b["desc"], 13, Palette.INK_SOFT)
		dsc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(dsc)
		if not b["done"]:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.value = b["progress"]
			bar.custom_minimum_size = Vector2(0, 8)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(Palette.INK, 0.14)
			bg.set_corner_radius_all(4)
			var fg := bg.duplicate()
			fg.bg_color = Palette.TURMERIC
			bar.add_theme_stylebox_override("background", bg)
			bar.add_theme_stylebox_override("fill", fg)
			v.add_child(bar)


static func _duration(sec: float) -> String:
	var m := int(sec) / 60
	if m >= 60:
		return "%d giờ %02d phút" % [m / 60, m % 60]
	return "%d phút %02d giây" % [m, int(sec) % 60]


func _back() -> void:
	Audio.play("ui_click", 0.0)
	Net.update_look()
	if on_back.is_valid():
		on_back.call()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
