extends Node
## Root of the running game: holds the 3D world, the screen layer and the fade/toast overlay.
## Also hosts the command-line automation used by the headless test scripts:
##   --solo=<level>            start a solo shift immediately
##   --hub                     go straight to the Xóm trọ hub (solo, or as host with --host)
##   --host[=<players>]        open a LAN room; start level --level when <players> joined
##   --join=<ip>               join a room
##   --bot[=run]               autopilot the local vendor
##   --quit-after=<seconds>    print a summary and quit
##   --press=<action>@<s>[,...] inject an input action at a time
##   --shot=<path>[,<path>]    save screenshots at --shot-at=<s>[,<s>] seconds

var world: Node3D
var screen_layer: CanvasLayer
var overlay: CanvasLayer
var _current: Control
var _fade: ColorRect
var _toast: PanelContainer
var _toast_label: Label
var _t := 0.0
var _shots := []
var _presses := []  # [time, action]
var _closed_frame := -100


func _ready() -> void:
	Game.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS  # automation and fades keep running while paused
	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	screen_layer = CanvasLayer.new()
	screen_layer.layer = 10
	add_child(screen_layer)
	overlay = CanvasLayer.new()
	overlay.layer = 20
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	_fade = ColorRect.new()
	_fade.color = Palette.INK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_fade)
	_toast = PanelContainer.new()
	_toast.theme = Palette.theme
	_toast.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM))
	_toast_label = Palette.label("", 20, Palette.INK, true)
	_toast.add_child(_toast_label)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.position.y = -40
	_toast.modulate.a = 0.0
	overlay.add_child(_toast)
	Game.show_menu()
	fade_in()
	_setup_automation()


func show_screen(c: Control) -> void:
	clear_screen()
	_current = c
	screen_layer.add_child(c)


func clear_screen() -> void:
	if is_instance_valid(_current):
		_current.queue_free()
		_closed_frame = Engine.get_process_frames()
	_current = null


## True while a screen is open, and for a few frames after it closes so the key that
## closed it does not also reach the world (E / Enter re-opening the same screen).
func has_screen() -> bool:
	return is_instance_valid(_current) or Engine.get_process_frames() - _closed_frame < 4


func fade_in() -> void:
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)


func toast(text: String) -> void:
	_toast_label.text = text
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- automation
func _setup_automation() -> void:
	var cli: Dictionary = Game.cli
	if cli.has("shot"):
		var paths: PackedStringArray = cli["shot"].split(",")
		var times: PackedStringArray = cli.get("shot-at", "2").split(",")
		for i in paths.size():
			_shots.append([float(times[mini(i, times.size() - 1)]), paths[i]])
	if cli.has("press"):
		for item in cli["press"].split(","):
			var parts: PackedStringArray = item.split("@")
			_presses.append([float(parts[1]), parts[0]])
	if cli.has("solo"):
		Net.start_solo(cli.get("name", "Bot"))
		Game.host_start_level(int(cli["solo"]))
	elif cli.has("hub") and not cli.has("host"):
		Net.start_solo(cli.get("name", Save.data["name"]))
		Game.enter_hub()
	elif cli.has("host") and cli.has("hub"):
		Net.host(cli.get("name", "Host"))
		Game.enter_hub()
	elif cli.has("host"):
		Net.host(cli.get("name", "Host"))
		var need := int(cli["host"]) if cli["host"] != "1" else 2
		Net.roster_changed.connect(func():
			if Net.player_count() >= need and Game.state != Game.State.PLAYING:
				print("[auto] %d players in room, starting level" % Net.player_count())
				Game.host_start_level(int(cli.get("level", "1"))))
	elif cli.has("join"):
		Net.join(cli["join"], cli.get("name", "Client"))
	if cli.has("screen"):
		match cli["screen"]:
			"levels": Game.show_level_select()
			"shop": Game.show_shop(Game.show_level_select)
			"profile": Game.show_profile(Game.show_menu)
			"board": Game.show_board(Game.show_menu)
			"cau": show_screen(load("res://ui/da_cau_screen.gd").new())
			"lobby": Game.show_lobby()
			"howto": _current.call("_show_howto")
			"lobby-host":
				Net.host(cli.get("name", "Host"))
				Game.show_lobby()


func _process(dt: float) -> void:
	_t += dt
	for pr in _presses.duplicate():
		if _t >= pr[0]:
			_presses.erase(pr)
			var ev := InputEventAction.new()
			ev.action = pr[1]
			ev.pressed = true
			Input.parse_input_event(ev)
			var up := InputEventAction.new()
			up.action = pr[1]
			up.pressed = false
			Input.call_deferred("parse_input_event", up)
	for s in _shots.duplicate():
		if _t >= s[0]:
			_shots.erase(s)
			var img := get_viewport().get_texture().get_image()
			img.save_png(s[1])
			print("[auto] screenshot ", s[1])
	if Game.cli.has("quit-after") and _t >= float(Game.cli["quit-after"]):
		_print_summary()
		get_tree().quit()


func _print_summary() -> void:
	var lvl: Node = Game.level
	var info := {"state": Game.State.keys()[Game.state], "peer": multiplayer.get_unique_id(), "roster": Net.player_count(), "fps": Engine.get_frames_per_second(), "draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
	if is_instance_valid(Game.hub):
		info["hub_players"] = Game.hub.players.size()
		info["hub_day"] = int(Game.hub.view.get("day", 0))
	if is_instance_valid(lvl):
		info["money"] = lvl.shift.money
		info["target"] = lvl.shift.target
		info["time_left"] = snappedf(lvl.shift.time_left, 0.1)
		info["stats"] = lvl.shift.stats
		info["players"] = []
		for p in lvl.players_list():
			info["players"].append({"id": p.peer_id, "pos": p.global_position.snappedf(0.1), "items": p.carrier.total_items(), "dist": snappedf(p.distance, 0.1)})
		var orders := 0
		for c in lvl.customers:
			if c.has_order():
				orders += 1
		info["open_orders"] = orders
	if not Game.last_result.is_empty():
		info["result"] = Game.last_result
	print("[auto] SUMMARY ", JSON.stringify(info))
