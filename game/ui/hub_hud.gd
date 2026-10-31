extends CanvasLayer
## Hub HUD: day and wallet chip, today's hint, interaction prompt, toasts, and the
## "Ngày N" banner shown when a new day starts.

var hub: Node

var _chip_box: Control
var _hint: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _toast: PanelContainer
var _toast_label: Label
var _people: Label


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Palette.theme
	add_child(root)

	var tl := PanelContainer.new()
	tl.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM, Palette.INK, 16))
	tl.position = Vector2(20, 18)
	root.add_child(tl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	tl.add_child(v)
	_chip_box = VBoxContainer.new()
	v.add_child(_chip_box)
	_hint = Palette.label("", 17, Palette.INK_SOFT, true)
	v.add_child(_hint)
	_people = Palette.label("", 15, Palette.INK_SOFT)
	v.add_child(_people)

	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", Palette.box(Palette.TURMERIC))
	_prompt_label = Palette.label("", 22, Palette.INK, true)
	_prompt.add_child(_prompt_label)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.position.y = -36
	root.add_child(_prompt)

	var keys := PanelContainer.new()
	keys.add_theme_stylebox_override("panel", Palette.box(Color(Palette.INK, 0.8), Color(0, 0, 0, 0), 12, 0, false))
	keys.add_child(Palette.label("WASD đi  ·  E tương tác  ·  Esc menu", 15, Palette.CREAM, true))
	keys.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.position += Vector2(-20, -18)
	root.add_child(keys)

	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM))
	_toast_label = Palette.label("", 20, Palette.INK, true)
	_toast.add_child(_toast_label)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y = 24
	_toast.modulate.a = 0.0
	root.add_child(_toast)

	hub.view_changed.connect(_refresh)
	_refresh()
	_banner(root)


func _refresh() -> void:
	for c in _chip_box.get_children():
		c.queue_free()
	_chip_box.add_child(Widgets.world_row(" · Tối" if hub.is_evening() else " · Sáng"))
	var wname: String = Balance.WEATHER[String(hub.view.get("weather", "sun"))]["name"]
	if String(hub.view.get("festival", "")) != "":
		wname = Balance.FESTIVALS[String(hub.view["festival"])]["name"] + " · " + wname
	_hint.text = ("Tối nay: về chõng tre ngủ · mai %s" % Balance.WEATHER[String(hub.view.get("tomorrow", "sun"))]["name"].to_lower()) if hub.is_evening() else ("%s · ra cổng xóm để đi bán" % wname)


## "Ngày 7 · Chủ Nhật" card that fades out, Stardew style.
func _banner(root: Control) -> void:
	var day := int(hub.view.get("day", 1))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var card := PanelContainer.new()
	var sb := Palette.box(Palette.CREAM)
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v := VBoxContainer.new()
	card.add_child(v)
	var t := Palette.heading("Ngày %d" % day, 64)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := Palette.label("%s · %s" % [Balance.weekday(day), "Chiều tối ở xóm trọ" if hub.is_evening() else "Buổi sáng ở xóm trọ"], 22, Palette.INK_SOFT, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(center, "modulate:a", 0.0, 0.6)
	tw.tween_callback(center.queue_free)


func toast(text: String) -> void:
	_toast_label.text = text
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _process(_dt: float) -> void:
	var p: Player = hub.local_player()
	var it: Dictionary = hub.best_interaction(p) if hub.accepting_input() else {}
	_prompt.visible = not it.is_empty()
	if _prompt.visible:
		_prompt_label.text = "E   " + it["text"]
	if Net.online:
		var names := []
		for id in Net.sorted_ids():
			names.append(Net.roster[id]["name"])
		_people.text = "Trong xóm: " + ", ".join(names)
	_people.visible = Net.online
