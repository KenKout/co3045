extends Control
## Đá cầu overlay in the hub: the cầu rises and falls over a vendor's foot; Space / E kicks.
## Esc closes. The host's first round of the day pays DaCau.reward() into the wallet.

var game: DaCau
var _canvas: Control
var _score: Label
var _msg: Label
var _again: Button
var _started := false
var _flash := 0.0
var _waiting := false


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
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 18
	sb.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(Palette.heading("Đá cầu", 46))
	var how := Palette.label("Bấm Space (hoặc E) khi cầu rơi xuống vùng xanh dưới chân. Đá sớm là hụt.", 17, Palette.INK_SOFT, true)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size.x = 420
	v.add_child(how)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(420, 300)
	_canvas.draw.connect(_draw_court)
	v.add_child(_canvas)
	_score = Palette.heading("0", 40, Palette.TERRACOTTA_DARK)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_score)
	_msg = Palette.label(_reward_hint(), 18, Palette.INK, true)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.custom_minimum_size.x = 420
	v.add_child(_msg)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_again = Button.new()
	_again.text = "Đá lại"
	_again.custom_minimum_size = Vector2(150, 48)
	_again.visible = false
	_again.pressed.connect(_start)
	row.add_child(_again)
	var close := Button.new()
	close.text = "Thôi"
	close.custom_minimum_size = Vector2(150, 48)
	close.pressed.connect(_close)
	row.add_child(close)
	v.add_child(row)
	_start()


func _reward_hint() -> String:
	if not Net.is_host():
		return "Thưởng đá cầu vào ví của chủ phòng."
	if int(Save.world().get("cau_day", 0)) == Save.day():
		return "Hôm nay đã lĩnh thưởng rồi, đá cho vui thôi."
	return "Lần đá đầu tiên trong ngày: %s mỗi cú, tối đa %s." % [Balance.format_money(DaCau.REWARD_PER_KICK), Balance.format_money(DaCau.REWARD_CAP)]


## A fresh round waits on the foot until the first press tosses the cầu.
func _start() -> void:
	game = DaCau.new(randi())
	_started = false
	_waiting = true
	_again.visible = false
	_score.text = "0"
	_msg.text = _reward_hint() + "\nBấm Space để tung cầu."


func _process(dt: float) -> void:
	if game and _started:
		game.step(dt)
		_score.text = str(game.kicks)
		if game.over:
			_finish()
	_flash = maxf(0.0, _flash - dt * 3.0)
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
	elif _waiting and (event.is_action_pressed("brace") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		_waiting = false
		_started = true
		_msg.text = _reward_hint()
	elif _started and (event.is_action_pressed("brace") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		if game.kick():
			Audio.play("bonk", 0.08, -6.0)
			_flash = 1.0
		else:
			_finish()


func _finish() -> void:
	if not _started:
		return
	_started = false
	_again.visible = true
	_again.call_deferred("grab_focus")
	Audio.play("lose" if game.kicks < 5 else "win", 0.0, -6.0)
	var p := Save.profile()
	var best := int(p["stats"].get("cau_best", 0))
	var text := "%s %d cú." % [game.reason, game.kicks]
	if game.kicks > best:
		p["stats"]["cau_best"] = game.kicks
		text += " Kỷ lục mới!"
	if Net.is_host() and int(Save.world().get("cau_day", 0)) != Save.day() and game.kicks > 0:
		var gain := DaCau.reward(game.kicks)
		Save.world()["cau_day"] = Save.day()
		Save.world()["wallet"] = int(Save.world()["wallet"]) + gain
		Game.push_world()
		text += " Hàng xóm thưởng %s." % Balance.format_money(gain)
	Save.save_data()
	_msg.text = text


func _close() -> void:
	Audio.play("ui_click", 0.0)
	Game.main.clear_screen()


func _draw_court() -> void:
	var s := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color("f6e3c4"))
	var zone_h := s.y * DaCau.ZONE
	_canvas.draw_rect(Rect2(Vector2(0, s.y - zone_h), Vector2(s.x, zone_h)), Color(Palette.LEAF, 0.35 + 0.4 * _flash))
	# the vendor's foot
	var foot := Vector2(s.x * 0.5, s.y - 10)
	_canvas.draw_rect(Rect2(foot + Vector2(-40, -18), Vector2(80, 18)), Color("7a5232"))
	if game == null:
		return
	var c := Vector2(s.x * 0.5, s.y - 30 - game.height * (s.y - 60))
	# cầu: a weighted base and four feathers pointing up
	for k in 4:
		var a := -PI / 2 + (k - 1.5) * 0.28
		_canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * 34, [Palette.TERRACOTTA, Palette.TURMERIC, Palette.LEAF, Color("3d5a80")][k], 6.0, true)
	_canvas.draw_circle(c, 10, Palette.INK)
	_canvas.draw_circle(c, 6, Color("e8d3a8"))
