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
	cam.position = Vector3(0, 1.25, 4.4)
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

	v.add_child(Palette.label("Nhân vật", 19, Palette.INK, true))
	var chars := HBoxContainer.new()
	chars.add_theme_constant_override("separation", 10)
	var prev := _small_button("Trước", func(): _step_char(-1))
	chars.add_child(prev)
	var idx := Models.CHARACTERS.find(String(p.get("char", ""))) + 1
	chars.add_child(Palette.label("Kiểu %d / %d" % [maxi(idx, 1), Models.CHARACTERS.size()], 19, Palette.INK, true))
	chars.add_child(_small_button("Sau", func(): _step_char(1)))
	for c in chars.get_children():
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(chars)

	v.add_child(Palette.label("Nón", 19, Palette.INK, true))
	var hats := HBoxContainer.new()
	hats.add_theme_constant_override("separation", 10)
	for k in Profile.HAT_COLORS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(54, 46)
		b.tooltip_text = Profile.HAT_NAMES[k]
		var selected := int(p.get("hat", 0)) == k
		b.add_theme_stylebox_override("normal", Palette.box(Profile.HAT_COLORS[k], Palette.TERRACOTTA if selected else Palette.INK, 12, 5 if selected else 3, false))
		b.add_theme_stylebox_override("hover", Palette.box((Profile.HAT_COLORS[k] as Color).lightened(0.2), Palette.INK, 12, 3, false))
		b.pressed.connect(func():
			Audio.play("ui_click", 0.0)
			Save.set_look(String(Save.profile()["char"]), k)
			Net.update_look()
			_show(0))
		hats.add_child(b)
	v.add_child(hats)
	v.add_child(Palette.label("Màu vòng dưới chân do thứ tự vào phòng quyết định.", 15, Palette.INK_SOFT))


func _small_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(90, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func():
		Audio.play("ui_click", 0.0)
		cb.call())
	return b


func _step_char(d: int) -> void:
	var list: Array = Models.CHARACTERS
	var i := list.find(String(Save.profile().get("char", "")))
	i = wrapi(i + d, 0, list.size())
	Save.set_look(list[i], int(Save.profile().get("hat", 0)))
	Net.update_look()
	_show(0)


func _rebuild_preview() -> void:
	if _preview_model:
		_preview_model.queue_free()
	_preview_model = Node3D.new()
	_preview_root.add_child(_preview_model)
	var p: Dictionary = Save.profile()
	var cm := CharacterModel.new(String(p.get("char", "character-female-c")), 1.45)
	_preview_model.add_child(cm)
	Player.add_hat(_preview_model, int(p.get("hat", 0)))
	var pole := Mat.cyl(0.035, 0.035, 1.86, Color("c8a165"), Vector3(0.24, 0.92, 0), 6)
	pole.rotation.x = PI / 2
	_preview_model.add_child(pole)
	for z in [-0.85, 0.85]:
		var b := Models.fitted("food-kit", "steamer", 0.46)
		b.position = Vector3(0.24, 0.2, z)
		_preview_model.add_child(b)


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
