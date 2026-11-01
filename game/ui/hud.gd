extends CanvasLayer
## In-shift HUD: clock and wallet, open orders, basket swing meters, interaction prompt,
## tutorial coach, toasts and a danger vignette.

var level: Node

var _clock: Label
var _money: Label
var _money_bar: Widgets.MoneyBar
var _catches: Label
var _orders_box: VBoxContainer
var _basket_icons: Array = [[], []]
var _meters: Array = []
var _tilt: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _coach: PanelContainer
var _coach_label: Label
var _coach_step: Label
var _toast: PanelContainer
var _toast_label: Label
var _vignette: ColorRect
var _hidden_chip: PanelContainer
var _tray_chip: PanelContainer
var _tray_label: Label
var _danger := 0.0
var _target_toasted := false
var _event_chip: PanelContainer
var _event_label: Label
var _banner: PanelContainer
var _banner_title: Label
var _banner_desc: Label
var _order_sig := ""
var _tl: PanelContainer
var guide: Guide
var _arrow: GuideArrow
var _tracker: PanelContainer
var _tr_title: Label
var _tr_step: Label
var _tr_tips: Label
var _tr_foot: Label
var _guide_cd := 0.0

const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.7, 0.13, 0.1, 1.0);
void fragment() {
	vec2 uv = UV - 0.5;
	float d = length(uv * vec2(1.0, 0.75));
	float v = smoothstep(0.32, 0.72, d) * strength;
	COLOR = vec4(tint.rgb, v);
}
"""


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Palette.theme
	add_child(root)

	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	sm.shader = sh
	_vignette.material = sm
	root.add_child(_vignette)

	# ---- top-left: level, clock, wallet
	var tl := _panel(root, Control.PRESET_TOP_LEFT, Vector2(20, 18))
	_tl = tl
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	tl.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_clock = Palette.heading("0:00", 40)
	row.add_child(_clock)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", -6)
	lv.add_child(Palette.label(level.cfg["name"], 20, Palette.INK, true))
	_catches = Palette.label("", 16, Palette.INK_SOFT)
	lv.add_child(_catches)
	row.add_child(lv)
	_money = Palette.label("", 20, Palette.INK, true)
	v.add_child(_money)
	if level.weather != "sun":
		var w: Dictionary = Balance.WEATHER[level.weather]
		v.add_child(Palette.label(w["name"], 16, Color("3d5a80") if level.weather == "rain" else Palette.TERRACOTTA_DARK, true))
	if level.festival != "":
		v.add_child(Palette.label(Balance.FESTIVALS[level.festival]["name"] + ": khách đông", 16, Color("c0392b"), true))
	_money_bar = Widgets.MoneyBar.new()
	v.add_child(_money_bar)

	# ---- top-right: orders
	var tr := _panel(root, Control.PRESET_TOP_RIGHT, Vector2(-20, 18))
	tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 6)
	tr.add_child(ov)
	ov.add_child(Palette.label("Đơn đang chờ", 18, Palette.INK_SOFT, true))
	_orders_box = VBoxContainer.new()
	_orders_box.add_theme_constant_override("separation", 6)
	ov.add_child(_orders_box)

	# ---- bottom-left: the shoulder pole
	var bl := _panel(root, Control.PRESET_BOTTOM_LEFT, Vector2(20, -18))
	bl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	bl.add_child(bv)
	var head := HBoxContainer.new()
	head.add_child(Palette.label("Đòn gánh", 18, Palette.INK_SOFT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_tilt = Palette.label("", 16, Palette.INK_SOFT)
	head.add_child(_tilt)
	bv.add_child(head)
	for i in 2:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		var name_l := Palette.label("Trước" if i == 0 else "Sau", 18, Palette.INK, true)
		name_l.custom_minimum_size.x = 52
		r.add_child(name_l)
		for _j in level.perks.capacity:
			var ic := Widgets.ItemIcon.new("", 28)
			r.add_child(ic)
			_basket_icons[i].append(ic)
		var m := Widgets.SwingMeter.new()
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(m)
		_meters.append(m)
		bv.add_child(r)

	# ---- bottom-centre: prompt
	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", Palette.box(Palette.TURMERIC))
	_prompt_label = Palette.label("", 22, Palette.INK, true)
	_prompt.add_child(_prompt_label)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.position.y = -36
	root.add_child(_prompt)

	_hidden_chip = _chip(root, "Đang núp dưới mái hiên: dân phòng không thấy bạn", Palette.LEAF_LIGHT)
	_tray_chip = _chip(root, "", Palette.CREAM)
	_tray_label = _tray_chip.get_child(0)

	# ---- top-centre: tutorial coach + toast
	_coach = PanelContainer.new()
	_coach.add_theme_stylebox_override("panel", Palette.box(Palette.INK, Palette.INK))
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 12)
	_coach_step = Palette.label("", 18, Palette.TURMERIC, true)
	ch.add_child(_coach_step)
	_coach_label = Palette.label("", 22, Palette.CREAM, true)
	ch.add_child(_coach_label)
	_coach.add_child(ch)
	_coach.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_coach.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_coach.position.y = 20
	_coach.visible = false
	root.add_child(_coach)

	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM))
	_toast_label = Palette.label("", 20, Palette.INK, true)
	_toast.add_child(_toast_label)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y = 96
	_toast.modulate.a = 0.0
	root.add_child(_toast)

	# ---- events: a big banner when one starts, then a small countdown chip
	_banner = PanelContainer.new()
	var bs := Palette.box(Palette.TURMERIC, Palette.INK, 20, 4)
	bs.content_margin_left = 40
	bs.content_margin_right = 40
	_banner.add_theme_stylebox_override("panel", bs)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", -4)
	_banner_title = Palette.heading("", 48, Palette.INK)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bvb.add_child(_banner_title)
	_banner_desc = Palette.label("", 20, Palette.INK, true)
	_banner_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bvb.add_child(_banner_desc)
	_banner.add_child(bvb)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.position.y = -120
	_banner.visible = false
	root.add_child(_banner)
	_event_chip = PanelContainer.new()
	_event_chip.add_theme_stylebox_override("panel", Palette.box(Color("ffd166"), Palette.INK, 14, 2))
	_event_label = Palette.label("", 18, Palette.INK, true)
	_event_chip.add_child(_event_label)
	_event_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_event_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_event_chip.position.y = 20
	_event_chip.visible = false
	root.add_child(_event_chip)

	var keys := PanelContainer.new()
	var ks := Palette.box(Color(Palette.INK, 0.72), Palette.INK, 12, 0, false)
	ks.content_margin_top = 4
	ks.content_margin_bottom = 6
	keys.add_theme_stylebox_override("panel", ks)
	keys.add_child(Palette.label("Esc  tạm dừng, xem phím tắt", 15, Palette.CREAM))
	keys.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.position += Vector2(-20, -14)
	root.add_child(keys)
	_build_tracker(root)


## Left-side objective tracker (click or Tab to track the next task).
func _build_tracker(root: Control) -> void:
	guide = Guide.new(level)
	_arrow = GuideArrow.new()
	_arrow.level = level
	level.entities.add_child(_arrow)
	_tracker = PanelContainer.new()
	var sb := Palette.box(Color(Palette.INK, 0.78), Palette.INK, 14, 0, false)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_tracker.add_theme_stylebox_override("panel", sb)
	_tracker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_tracker.position = Vector2(20, 190)
	_tracker.custom_minimum_size.x = 320
	_tracker.mouse_filter = Control.MOUSE_FILTER_STOP
	_tracker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tracker.tooltip_text = "Bấm (hoặc Tab) để theo dõi việc khác"
	_tracker.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_cycle_guide())
	_tracker.mouse_entered.connect(func(): sb.bg_color = Color(Palette.INK, 0.9))
	_tracker.mouse_exited.connect(func(): sb.bg_color = Color(Palette.INK, 0.78))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker.add_child(row)
	var mark := Widgets.Diamond.new()
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(mark)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_tr_title = Palette.label("", 19, Palette.TURMERIC_LIGHT, true)
	_tr_step = Palette.label("", 18, Palette.CREAM, true)
	_tr_tips = Palette.label("", 15, Color(Palette.CREAM, 0.8))
	_tr_foot = Palette.label("", 13, Color(Palette.CREAM, 0.6), true)
	for l in [_tr_title, _tr_step, _tr_tips, _tr_foot]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 280
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	root.add_child(_tracker)


func _cycle_guide() -> void:
	guide.cycle()
	Audio.play("ui_click", 0.0)
	_guide_cd = 0.0


func _input(event: InputEvent) -> void:
	# _input (not _unhandled_input) so Tab is not eaten by GUI focus navigation.
	if event.is_action_pressed("guide_next") and level.accepting_input():
		_cycle_guide()
		get_viewport().set_input_as_handled()


func _update_tracker(dt: float) -> void:
	_tracker.position.y = _tl.position.y + _tl.size.y + 14
	_guide_cd -= dt
	if _guide_cd <= 0.0:
		_guide_cd = 0.25
		guide.refresh()
	var o := guide.tracked()
	_tracker.visible = not o.is_empty() and level.accepting_input()
	if o.is_empty():
		_arrow.target = Guide.NO_TARGET
		return
	_tr_title.text = o["title"]
	var k: String = o.get("keys", "")
	_tr_step.text = o["step"] + ("   [%s]" % k if k != "" else "")
	_tr_tips.text = "\n".join(o["tips"])
	_tr_tips.visible = not o["tips"].is_empty()
	var foot := []
	var p: Player = level.local_player()
	var tgt: Vector3 = o["target"]
	if p and tgt != Guide.NO_TARGET:
		foot.append("%d m" % int(Guide._d2(p.global_position, tgt)))
	if guide.objectives.size() > 1:
		foot.append("Tab đổi việc  %d/%d" % [guide.tracked_index() + 1, guide.objectives.size()])
	_tr_foot.text = "  ·  ".join(foot)
	_tr_foot.visible = not foot.is_empty()
	_arrow.target = tgt


func _panel(root: Control, preset: int, offset: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Palette.box(Color(Palette.CREAM, 0.94)))
	p.set_anchors_preset(preset)
	p.position += offset
	root.add_child(p)
	return p


func _chip(root: Control, text: String, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Palette.box(bg, Palette.INK, 14, 2))
	p.add_child(Palette.label(text, 17, Palette.INK, true))
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.position.y = -100
	p.visible = false
	root.add_child(p)
	return p


func toast(text: String, color: Color = Palette.INK) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	var tw := create_tween()
	_toast.modulate.a = 1.0
	_toast.scale = Vector2.ONE
	tw.tween_interval(2.4)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


func event_banner(title: String, desc: String) -> void:
	_banner_title.text = title
	_banner_desc.text = desc
	_banner.visible = true
	_banner.modulate.a = 1.0
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2.ONE * 0.6
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): _banner.visible = false)


func flash_danger() -> void:
	_danger = 1.0


func _process(dt: float) -> void:
	var shift: Node = level.shift
	var t := int(ceil(shift.time_left))
	_clock.text = "%d:%02d" % [t / 60, t % 60]
	_clock.add_theme_color_override("font_color", Palette.DANGER if t <= 15 else Palette.INK)
	_money.text = "%s / %s" % [Balance.format_money(shift.money), Balance.format_money(shift.target)]
	if not _target_toasted and shift.target > 0 and shift.money >= shift.target and not level.cfg["tutorial"]:
		_target_toasted = true
		toast("Đạt chỉ tiêu! Bán tiếp lấy thêm sao, hoặc Esc → Dọn hàng về sớm" if Net.is_host() else "Đạt chỉ tiêu! Chủ phòng có thể cho dọn hàng về sớm", Palette.LEAF)
	_money_bar.set_values(shift.money, shift.target)
	_catches.text = ("Bị bắt %d/%d" % [shift.catches, Balance.MAX_CATCHES]) if not level.cfg["patrols"].is_empty() else (level.cfg["subtitle"])

	var p: Player = level.local_player()
	if p:
		for i in 2:
			var items: Array = p.carrier.baskets[i]
			for j in p.carrier.perks.capacity:
				_basket_icons[i][j].set_item(items[j] if j < items.size() else "")
			_meters[i].set_values(p.carrier.swings[i].angle_deg(), p.carrier.threshold_deg(i), not items.is_empty())
		var imb := p.carrier.imbalance_kg()
		_tilt.text = "Cân bằng" if absf(imb) < 0.05 else ("Lệch %s %.1f kg" % ["trước" if imb > 0 else "sau", absf(imb)])
		var it: Dictionary = level.best_interaction(p) if level.accepting_input() else {}
		if p.shifting > 0.0:
			it = {"kind": "none", "text": "Đang chuyển hàng sang thúng kia..." if p._shift_from >= 0 else ("Đang đổi vai..." if p._shift_from == -2 else "Mở nắp thúng...")}
		elif it.is_empty() and absf(imb) >= 0.6 and p.carrier.shift_source() >= 0 and p.carrier.baskets[1 - p.carrier.shift_source()].size() < p.carrier.perks.capacity:
			it = {"kind": "none", "text": "Q   Đứng lại, chuyển một món sang thúng nhẹ"}
		_prompt.visible = not it.is_empty()
		if _prompt.visible:
			var ptxt: String = it["text"]
			_prompt_label.text = ptxt if (it["kind"] in ["full", "none"] or ptxt.begins_with("Lấy")) else "E   " + ptxt
		_hidden_chip.visible = p.hidden_in_awning and not level.cfg["patrols"].is_empty()
		var ratio := p.carrier.max_ratio()
		_danger = maxf(_danger - dt * 2.0, clampf((ratio - 0.7) / 0.3, 0.0, 1.0) * 0.7)
		var tray: CoopTray = level.hazards.tray
		_tray_chip.visible = tray != null and tray.state == CoopTray.TrayState.CARRIED and tray.is_holder(p.peer_id)
		if _tray_chip.visible:
			_tray_label.text = "Mâm cỗ nghiêng %d° / %d°" % [int(tray.tilt_deg), int(Balance.ITEMS["mam"]["spill_deg"])]
	(_vignette.material as ShaderMaterial).set_shader_parameter("strength", _danger)

	var chips := []
	for id in shift.events:
		chips.append("%s %ds" % [Balance.EVENTS[id]["name"], int(ceil(float(shift.events[id])))])
	_event_chip.visible = not chips.is_empty() and not (level.tutorial and _coach.visible)
	_event_label.text = "  ·  ".join(chips)
	_refresh_orders()
	_update_tracker(dt)
	if level.tutorial:
		level.tutorial.update(dt)
		_coach.visible = level.tutorial.visible()
		_coach_label.text = level.tutorial.text()
		_coach_step.text = level.tutorial.progress()


func _refresh_orders() -> void:
	var sig := ""
	var list := []
	for c in level.customers:
		if c.has_order():
			list.append(c)
			sig += "%d:%s;" % [c.index, str(c.order)]
	if sig != _order_sig:
		_order_sig = sig
		for ch in _orders_box.get_children():
			ch.queue_free()
		for c in list:
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 4)
			r.set_meta("customer", c)
			for id in c.order:
				for _k in int(c.order[id]):
					r.add_child(Widgets.ItemIcon.new(id, 26))
			var sp := Control.new()
			sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sp.custom_minimum_size.x = 8
			r.add_child(sp)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(70, 10)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.max_value = 1.0
			bar.add_theme_stylebox_override("background", _bar_style(Color(Palette.INK, 0.14)))
			r.add_child(bar)
			_orders_box.add_child(r)
		if list.is_empty():
			_orders_box.add_child(Palette.label("Chưa có ai gọi hàng", 16, Palette.INK_SOFT))
	for r in _orders_box.get_children():
		if r.has_meta("customer"):
			var c: Customer = r.get_meta("customer")
			var bar: ProgressBar = r.get_child(r.get_child_count() - 1)
			var f := c.patience_left / c.patience_total
			bar.value = f
			bar.add_theme_stylebox_override("fill", _bar_style(Palette.LEAF if f > 0.5 else (Palette.TURMERIC if f > 0.25 else Palette.DANGER)))


var _bar_styles := {}


func _bar_style(c: Color) -> StyleBoxFlat:
	if _bar_styles.has(c):
		return _bar_styles[c]
	var sb := StyleBoxFlat.new()
	_bar_styles[c] = sb
	sb.bg_color = c
	sb.set_corner_radius_all(5)
	return sb
