extends Node
## Game flow and scene management: menu -> (lobby) -> Xóm trọ hub -> shift (level) -> result -> hub.
## Screens are swapped inside the Main scene; the level lives under Main/World so that
## its node paths are identical on every peer (required for RPCs).

signal state_changed(state: State)

enum State { MENU, LOBBY, HUB, PLAYING, RESULT }

const LevelScript := preload("res://world/level.gd")
const MainMenuScript := preload("res://ui/main_menu.gd")
const LobbyScript := preload("res://ui/lobby.gd")
const LevelSelectScript := preload("res://ui/level_select.gd")
const ResultScript := preload("res://ui/result.gd")
const ShopScript := preload("res://ui/shop.gd")
const DioramaScript := preload("res://world/menu_diorama.gd")
const HubScript := preload("res://world/hub.gd")
const ProfileScript := preload("res://ui/profile_screen.gd")
const BoardScript := preload("res://ui/board.gd")
const HubMenuScript := preload("res://ui/hub_menu.gd")

var state := State.MENU
var main: Node  # set by scenes/main.gd
var level: Node3D
var diorama: Node3D
var hub: Node3D
## Online clients: the host's world as last broadcast (see world_view()).
var remote_world := {}
var current_level_id := 0
var last_result := {}
var cli := {}  # parsed "--key=value" user args (used by automated tests)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		cli[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Net.session_ended.connect(_on_session_ended)
	get_tree().auto_accept_quit = false
	Net.roster_changed.connect(_on_roster_changed)


func _register_inputs() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "brace": [KEY_SPACE], "interact": [KEY_E, KEY_ENTER], "load_back": [KEY_R], "shift_goods": [KEY_Q], "call_out": [KEY_F], "swap_shoulder": [KEY_C], "guide_next": [KEY_TAB],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	var pads := {
		"interact": [JOY_BUTTON_A], "brace": [JOY_BUTTON_B], "load_back": [JOY_BUTTON_X], "shift_goods": [JOY_BUTTON_Y], "call_out": [JOY_BUTTON_LEFT_SHOULDER], "swap_shoulder": [JOY_BUTTON_BACK], "run": [JOY_BUTTON_RIGHT_SHOULDER], "guide_next": [JOY_BUTTON_DPAD_UP],
		"pause": [JOY_BUTTON_START],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		for b in pads.get(action, []):
			var j := InputEventJoypadButton.new()
			j.button_index = b
			InputMap.action_add_event(action, j)
	for pair in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
			["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = pair[1]
		m.axis_value = pair[2]
		InputMap.action_add_event(pair[0], m)


func _set_state(s: State) -> void:
	state = s
	Net.accepting = s != State.PLAYING
	state_changed.emit(s)


# ---------------------------------------------------------------- screens
func _process(dt: float) -> void:
	if state != State.MENU and state != State.LOBBY:
		Save.add_play_time(dt)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save_data()
		get_tree().quit()


func quit_game() -> void:
	Save.save_data()
	get_tree().quit()


func show_menu() -> void:
	_free_level()
	_free_hub()
	_ensure_diorama()
	get_tree().paused = false
	_set_state(State.MENU)
	main.show_screen(MainMenuScript.new())
	Audio.music("music_menu")


func show_lobby() -> void:
	_free_level()
	_free_hub()
	_ensure_diorama()
	get_tree().paused = false
	_set_state(State.LOBBY)
	main.show_screen(LobbyScript.new())
	Audio.music("music_menu")


func show_level_select() -> void:
	_ensure_diorama()
	_set_state(State.MENU)
	main.show_screen(LevelSelectScript.new())


## Upgrade shop over the menu backdrop; `back` reopens the screen that called it.
func show_shop(back: Callable) -> void:
	if not is_instance_valid(level) and not is_instance_valid(hub):
		_ensure_diorama()
	var shop := ShopScript.new()
	shop.on_back = back
	main.show_screen(shop)


## Re-opens the result screen of the shift that just ended (after visiting the shop).
func show_last_result() -> void:
	var screen := ResultScript.new()
	screen.result = last_result
	screen.replay = true
	main.show_screen(screen)


func back_from_level() -> void:
	if Net.is_host():
		enter_hub()


# ---------------------------------------------------------------- world view (host-owned)
## The room's world for UI: the host reads its save; online clients use the host's broadcast.
func world_view() -> Dictionary:
	if Net.online and not Net.is_host():
		return remote_world
	var w := Save.world()
	var day := int(w["day"])
	var wseed := int(w.get("seed", 0))
	return {"day": day, "phase": Save.phase(), "weather": Balance.weather_for(day, wseed), "tomorrow": Balance.weather_for(day + 1, wseed),
		"festival": Balance.festival_for(day), "festival_tomorrow": Balance.festival_for(day + 1), "wallet": int(w["wallet"]), "upgrades": w["upgrades"].duplicate(),
		"challenges": w["challenges"].duplicate(true), "stars": Save.data["stars"].duplicate(),
		"friends": w.get("friends", {}).duplicate(), "diary": String(w.get("diary", ""))}


func world_stars(level_id: int) -> int:
	return int(world_view().get("stars", {}).get(str(level_id), 0))


func world_unlocked(level_id: int) -> bool:
	return level_id == 0 or world_stars(level_id - 1) > 0


func world_challenges(level_id: int) -> Array:
	return world_view().get("challenges", {}).get(str(level_id), [])


## Host: send the current world to everyone (after buying an upgrade, etc.).
func push_world() -> void:
	if Net.is_host():
		var v := world_view()
		_world_view.rpc(v)
		if is_instance_valid(hub):
			hub.set_view(v)


@rpc("authority", "call_remote", "reliable")
func _world_view(v: Dictionary) -> void:
	remote_world = v
	if is_instance_valid(hub):
		hub.set_view(v)


# ---------------------------------------------------------------- Xóm trọ hub
## Host (or solo player) brings the whole room to the hub.
func enter_hub() -> void:
	if Net.is_host():
		_enter_hub.rpc(world_view())


@rpc("authority", "call_local", "reliable")
func _enter_hub(v: Dictionary) -> void:
	if not Net.is_host():
		remote_world = v
	_free_level()
	_free_hub()
	_free_diorama()
	get_tree().paused = false
	_set_state(State.HUB)
	main.clear_screen()
	hub = HubScript.new()
	hub.name = "Hub"
	hub.setup(Net.sorted_ids(), v)
	main.world.add_child(hub)
	if not cli.is_empty():
		print("[auto] entered hub day=%d phase=%s players=%d" % [int(v.get("day", 1)), v.get("phase", ""), Net.player_count()])
	main.fade_in()


## Host: sleep on the cot. The world moves to the next morning for everybody.
func host_sleep() -> void:
	if not Net.is_host():
		return
	Save.sleep()
	enter_hub()


func show_hub_picker() -> void:
	var s := LevelSelectScript.new()
	s.in_hub = true
	main.show_screen(s)


func show_profile(back: Callable) -> void:
	var s := ProfileScript.new()
	s.on_back = back
	main.show_screen(s)


func show_board(back: Callable) -> void:
	var s := BoardScript.new()
	s.on_back = back
	main.show_screen(s)


func show_hub_menu() -> void:
	main.show_screen(HubMenuScript.new())


func leave_session() -> void:
	if Net.online:
		Net.leave()
	show_menu()


func _free_hub() -> void:
	if is_instance_valid(hub):
		hub.queue_free()
		main.world.remove_child(hub)
	hub = null


# ---------------------------------------------------------------- level flow
## Host (or solo player) starts a shift for everybody.
func host_start_level(level_id: int) -> void:
	if not Net.is_host():
		return
	var weather := String(cli.get("weather", world_view().get("weather", "sun")))
	var festival := String(cli.get("festival", world_view().get("festival", "")))
	if festival == "none":
		festival = ""
	_begin_level.rpc(level_id, randi(), _shift_upgrades(), weather, festival)


## Upgrade tiers the room plays with: the host's world (or all maxed with --max-upgrades).
func _shift_upgrades() -> Dictionary:
	if cli.has("max-upgrades"):
		var all := {}
		for id in Balance.UPGRADES:
			all[id] = Balance.UPGRADES[id]["costs"].size()
		return all
	return Save.upgrade_tiers().duplicate()


@rpc("authority", "call_local", "reliable")
func _begin_level(level_id: int, rng_seed: int, upgrade_tiers: Dictionary, weather: String, festival: String) -> void:
	_free_level()
	_free_hub()
	_free_diorama()
	get_tree().paused = false
	current_level_id = level_id
	_set_state(State.PLAYING)
	main.clear_screen()
	level = LevelScript.new()
	level.name = "Level"
	level.setup(level_id, rng_seed, Net.sorted_ids(), upgrade_tiers, weather, festival)
	main.world.add_child(level)
	level.finished.connect(_on_level_finished)
	if not cli.is_empty():
		print("[auto] shift started level=%d players=%d weather=%s festival=%s upgrades=%s" % [level_id, Net.player_count(), weather, festival, JSON.stringify(upgrade_tiers)])
	main.fade_in()


func _on_level_finished(result: Dictionary) -> void:
	last_result = result
	if not cli.has("bot"):
		if Net.is_host():
			if result.get("won", false):
				Save.record_stars(current_level_id, int(result.get("stars", 0)))
			var reg: Dictionary = result.get("regular", {})
			if not reg.is_empty():
				if not Save.world().has("friends"):
					Save.world()["friends"] = {}
				Save.world()["friends"][String(reg["id"])] = int(reg["hearts"])
			Save.world()["diary"] = String(result.get("diary", ""))
			Save.record_shift(current_level_id, int(result.get("wallet_gain", 0)), result.get("fresh", []))
		Save.record_profile_shift(_profile_entry(result))
	_set_state(State.RESULT)
	if is_instance_valid(level) and level.hud:
		level.hud.visible = false
	var screen := ResultScript.new()
	screen.result = result
	main.show_screen(screen)


## This machine's share of a finished shift, for its personal profile.
func _profile_entry(result: Dictionary) -> Dictionary:
	var me := multiplayer.get_unique_id()
	var mine: Dictionary = result.get("players", {}).get(me, {})
	var e := mine.duplicate(true)
	e["level"] = int(result.get("level", 0))
	e["won"] = result.get("won", false)
	e["stars"] = int(result.get("stars", 0))
	e["money"] = int(result.get("money", 0))
	var p: Player = level.local_player() if is_instance_valid(level) else null
	if p:
		e["distance"] = p.distance
		e["run_time"] = p.run_time
	return e


func restart_level() -> void:
	host_start_level(current_level_id)


func next_level() -> void:
	host_start_level(mini(current_level_id + 1, Levels.count() - 1))


func _free_level() -> void:
	if is_instance_valid(level):
		level.queue_free()
		main.world.remove_child(level)
	level = null


func _ensure_diorama() -> void:
	if not is_instance_valid(diorama):
		diorama = DioramaScript.new()
		diorama.name = "Diorama"
		main.world.add_child(diorama)


func _free_diorama() -> void:
	if is_instance_valid(diorama):
		diorama.queue_free()
	diorama = null


func _on_session_ended(reason: String) -> void:
	show_menu()
	main.toast(reason)


func _on_roster_changed() -> void:
	var ids := Net.sorted_ids()
	if is_instance_valid(level):
		level.sync_roster(ids)
	if is_instance_valid(hub):
		# Someone joined while the room is in the hub: bring them in, then show them here.
		if Net.is_host() and Net.online:
			for id in ids:
				if id != 1 and not hub.players.has(id):
					_enter_hub.rpc_id(id, world_view())
		hub.sync_roster(ids)
