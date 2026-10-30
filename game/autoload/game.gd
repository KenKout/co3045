extends Node
## Game flow and scene management: menu -> lobby -> shift (level) -> result.
## Screens are swapped inside the Main scene; the level lives under Main/World so that
## its node paths are identical on every peer (required for RPCs).

signal state_changed(state: State)

enum State { MENU, LOBBY, PLAYING, RESULT }

const LevelScript := preload("res://world/level.gd")
const MainMenuScript := preload("res://ui/main_menu.gd")
const LobbyScript := preload("res://ui/lobby.gd")
const LevelSelectScript := preload("res://ui/level_select.gd")
const ResultScript := preload("res://ui/result.gd")
const ShopScript := preload("res://ui/shop.gd")
const DioramaScript := preload("res://world/menu_diorama.gd")

var state := State.MENU
var main: Node  # set by scenes/main.gd
var level: Node3D
var diorama: Node3D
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
	Net.roster_changed.connect(_on_roster_changed)


func _register_inputs() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "brace": [KEY_SPACE], "interact": [KEY_E, KEY_ENTER],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	var pads := {
		"interact": [JOY_BUTTON_A], "brace": [JOY_BUTTON_B], "run": [JOY_BUTTON_RIGHT_SHOULDER],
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
func show_menu() -> void:
	_free_level()
	_ensure_diorama()
	get_tree().paused = false
	_set_state(State.MENU)
	main.show_screen(MainMenuScript.new())
	Audio.music("music_menu")


func show_lobby() -> void:
	_free_level()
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
	if not is_instance_valid(level):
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
	if Net.online:
		show_lobby()
	else:
		show_menu()


# ---------------------------------------------------------------- level flow
## Host (or solo player) starts a shift for everybody.
func host_start_level(level_id: int) -> void:
	if not Net.is_host():
		return
	_begin_level.rpc(level_id, randi(), _shift_upgrades())


## Upgrade tiers the room plays with: the host's world (or all maxed with --max-upgrades).
func _shift_upgrades() -> Dictionary:
	if cli.has("max-upgrades"):
		var all := {}
		for id in Balance.UPGRADES:
			all[id] = Balance.UPGRADES[id]["costs"].size()
		return all
	return Save.upgrade_tiers().duplicate()


@rpc("authority", "call_local", "reliable")
func _begin_level(level_id: int, rng_seed: int, upgrade_tiers: Dictionary) -> void:
	_free_level()
	_free_diorama()
	get_tree().paused = false
	current_level_id = level_id
	_set_state(State.PLAYING)
	main.clear_screen()
	level = LevelScript.new()
	level.name = "Level"
	level.setup(level_id, rng_seed, Net.sorted_ids(), upgrade_tiers)
	main.world.add_child(level)
	level.finished.connect(_on_level_finished)
	if not cli.is_empty():
		print("[auto] shift started level=%d players=%d upgrades=%s" % [level_id, Net.player_count(), JSON.stringify(upgrade_tiers)])
	main.fade_in()


func _on_level_finished(result: Dictionary) -> void:
	last_result = result
	if result.get("won", false) and not cli.has("bot"):
		Save.record_stars(current_level_id, int(result.get("stars", 0)))
	if Net.is_host() and not cli.has("bot"):
		Save.record_shift(current_level_id, int(result.get("wallet_gain", 0)), result.get("fresh", []))
	_set_state(State.RESULT)
	if is_instance_valid(level) and level.hud:
		level.hud.visible = false
	var screen := ResultScript.new()
	screen.result = result
	main.show_screen(screen)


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
	if is_instance_valid(level):
		level.sync_roster(Net.sorted_ids())
