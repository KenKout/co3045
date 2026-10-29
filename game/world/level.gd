extends Node3D
## One shift in one level. Builds the world from level data, owns the players and routes
## gameplay requests to the host. Rules live in Shift (timer, money, orders) and Hazards
## (motorbikes, patrols, co-op tray).

signal finished(result: Dictionary)

const ShiftScript := preload("res://world/shift.gd")
const HazardsScript := preload("res://world/hazards.gd")
const HudScript := preload("res://ui/hud.gd")
const PauseScript := preload("res://ui/pause_menu.gd")
const TutorialScript := preload("res://world/tutorial.gd")
const BotScript := preload("res://world/bot.gd")

var level_id := 0
var cfg := {}
var rng := RandomNumberGenerator.new()
var map: Array = []
var nav := GridNav.new()
var peer_ids: Array = []

var players := {}  # peer id -> Player
var stalls: Array[Stall] = []
var customers: Array[Customer] = []
var wedding: Customer = null
var shift: Node
var hazards: Node
var camera: FollowCamera
var hud: CanvasLayer
var pause_menu: Control
var tutorial: RefCounted = null
var entities: Node3D


func setup(id: int, rng_seed: int, ids: Array) -> void:
	level_id = id
	cfg = Levels.get_level(id)
	rng.seed = rng_seed
	map = cfg["map"]
	peer_ids = ids


func _ready() -> void:
	_build_environment()
	MapBuilder.build(self, map, cfg["night"], rng)
	nav.build(map)
	entities = Node3D.new()
	entities.name = "Entities"
	add_child(entities)
	_spawn_fixtures()
	_spawn_players()

	shift = ShiftScript.new()
	shift.name = "Shift"
	shift.level = self
	add_child(shift)
	hazards = HazardsScript.new()
	hazards.name = "Hazards"
	hazards.level = self
	add_child(hazards)

	camera = FollowCamera.new()
	camera.target = local_player()
	camera.bounds = Rect2(6, 6, map[0].length() * Balance.TILE - 12, map.size() * Balance.TILE - 14)
	add_child(camera)
	camera.make_current()

	hud = HudScript.new()
	hud.level = self
	add_child(hud)
	pause_menu = PauseScript.new()
	pause_menu.level = self
	hud.add_child(pause_menu)
	if cfg["tutorial"]:
		tutorial = TutorialScript.new(self)
	if Game.cli.has("bot") and local_player():
		var b := BotScript.new()
		b.level = self
		add_child(b)
		local_player().bot = b
	Audio.music("music_night" if cfg["night"] else "music_day")
	shift.begin()


func _build_environment() -> void:
	var env := Environment.new()
	var night: bool = cfg["night"]
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("141b2e") if night else Color("f6d8a8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6f7fb0") if night else Color("c9d6ec")
	env.ambient_light_energy = 0.2 if night else 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if not Game.cli.has("linear") else Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.95
	if Game.cli.has("amb"):
		env.ambient_light_energy = float(Game.cli["amb"])
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("9fb3ff") if night else Color("fff0d8")
	sun.light_energy = 0.18 if night else 0.4
	if Game.cli.has("sun"):
		sun.light_energy = float(Game.cli["sun"])
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _spawn_fixtures() -> void:
	var stall_items := {"a": "banh_mi", "b": "trung", "c": "che"}
	for y in map.size():
		for x in map[y].length():
			var ch: String = map[y][x]
			var p := Levels.tile_to_world(x, y)
			if stall_items.has(ch):
				var s := Stall.new()
				s.setup(stalls.size(), stall_items[ch], p, cfg["night"])
				entities.add_child(s)
				stalls.append(s)
			elif ch == "C":
				var c := Customer.new()
				c.setup(customers.size(), p, rng)
				entities.add_child(c)
				customers.append(c)
			elif ch == "W":
				wedding = Customer.new()
				wedding.setup(99, p, rng, true)
				wedding.rotation.y = 0
				entities.add_child(wedding)


func spawn_points() -> Array:
	var pts := []
	for y in map.size():
		for x in map[y].length():
			if map[y][x] == "S":
				pts.append(Levels.tile_to_world(x, y))
	return pts


func _spawn_players() -> void:
	var pts := spawn_points()
	for i in peer_ids.size():
		var id: int = peer_ids[i]
		var info: Dictionary = Net.roster.get(id, {"name": "Người bán", "slot": i})
		var p := Player.new()
		p.setup(id, int(info["slot"]), info["name"], self)
		p.position = pts[int(info["slot"]) % pts.size()]
		entities.add_child(p)
		p.interact_pressed.connect(_on_interact_pressed)
		players[id] = p


## Called by Game when the roster changes (someone left mid-shift).
func sync_roster(ids: Array) -> void:
	for id in players.keys():
		if not ids.has(id):
			var p: Player = players[id]
			players.erase(id)
			p.queue_free()
			if hud:
				hud.toast("%s đã rời phòng" % p.display_name, Palette.INK_SOFT)


func local_player() -> Player:
	return players.get(multiplayer.get_unique_id())


func get_player(id: int) -> Player:
	return players.get(id)


func players_list() -> Array:
	return players.values()


func accepting_input() -> bool:
	return shift != null and shift.is_running() and not pause_menu.visible


func is_carrying_goods(p: Player) -> bool:
	return p.carrier.total_items() > 0 or hazards.tray_holds(p.peer_id)


func _physics_process(_dt: float) -> void:
	for p in players.values():
		var c := Levels.world_to_tile(p.global_position)
		var was_hidden: bool = p.hidden_in_awning
		p.hidden_in_awning = c.y >= 0 and c.y < map.size() and c.x >= 0 and c.x < map[0].length() and map[c.y][c.x] == "H"
		if p == local_player() and p.hidden_in_awning and not was_hidden:
			Audio.play("hide", 0.1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and shift.is_running():
		pause_menu.toggle()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- interactions
## What the interact button would do right now: {"kind", "index", "text"} or {}.
func best_interaction(p: Player) -> Dictionary:
	if p == null:
		return {}
	var pos := p.global_position
	var r := Balance.INTERACT_RADIUS
	var best := {}
	var best_d := INF
	for c in customers:
		if c.has_order() and _player_has_any(p, c):
			var d := _dist2d(pos, c.global_position)
			if d < r and d < best_d:
				best_d = d
				best = {"kind": "deliver", "index": c.index, "text": "Giao hàng"}
	if not best.is_empty():
		return best
	var tray_hint: Dictionary = hazards.tray_interaction(p)
	if not tray_hint.is_empty():
		return tray_hint
	for s in stalls:
		var d := _dist2d(pos, s.global_position)
		if d < r and d < best_d:
			best_d = d
			if p.carrier.can_add():
				best = {"kind": "load", "index": s.index, "text": s.prompt()}
			else:
				best = {"kind": "full", "index": s.index, "text": "Hai thúng đã đầy"}
	return best


func _player_has_any(p: Player, c: Customer) -> bool:
	for id in c.order:
		if p.carrier.count(id) > 0:
			return true
	return false


static func _dist2d(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_interact_pressed(p: Player) -> void:
	var it := best_interaction(p)
	match it.get("kind", ""):
		"load":
			_req_load.rpc_id(1, it["index"])
		"deliver":
			shift.request_deliver(it["index"])
		"tray":
			hazards.request_tray()
		"full":
			Audio.play("bonk", 0.0, -8.0)


## Owner detected a spill in its own carrier (already removed locally).
func on_local_spill(p: Player, basket: int, item_id: String, dir: Vector2) -> void:
	var pos := p.basket_world_pos(basket)
	_report_spill.rpc_id(1, basket, item_id, pos, dir)
	camera.add_trauma(0.35)
	if tutorial:
		tutorial.note("spill")


func _sender() -> int:
	var sid := multiplayer.get_remote_sender_id()
	return sid if sid != 0 else multiplayer.get_unique_id()


@rpc("any_peer", "call_local", "reliable")
func _req_load(stall_index: int) -> void:
	if not multiplayer.is_server() or not shift.is_running():
		return
	var sid := _sender()
	var p: Player = players.get(sid)
	if p == null or stall_index < 0 or stall_index >= stalls.size():
		return
	var s := stalls[stall_index]
	if _dist2d(p.global_position, s.global_position) > Balance.INTERACT_RADIUS + 0.8:
		return
	if p.carrier.add_item(s.item_id) >= 0:
		broadcast_inventory(p)
		_fx.rpc("pickup", s.global_position + Vector3(0, 1.5, 0), "+1 " + Balance.item_name(s.item_id), Palette.CREAM, sid)


@rpc("any_peer", "call_local", "reliable")
func _report_spill(basket: int, item_id: String, pos: Vector3, dir: Vector2) -> void:
	if not multiplayer.is_server():
		return
	var sid := _sender()
	var p: Player = players.get(sid)
	if p == null or basket < 0 or basket > 1 or not Balance.ITEMS.has(item_id):
		return
	if sid != multiplayer.get_unique_id():
		var idx: int = p.carrier.baskets[basket].find(item_id)
		if idx < 0:
			return
		p.carrier.baskets[basket].remove_at(idx)
	shift.stats["spilled"] += 1
	broadcast_inventory(p)
	_spill_fx.rpc(item_id, pos, dir, sid)


func broadcast_inventory(p: Player) -> void:
	_set_inventory.rpc(p.peer_id, p.carrier.baskets[0], p.carrier.baskets[1])


@rpc("authority", "call_local", "reliable")
func _set_inventory(peer: int, front: Array, back: Array) -> void:
	var p: Player = players.get(peer)
	if p == null:
		return
	p.carrier.baskets = [front.duplicate(), back.duplicate()]
	p.refresh_basket_meshes()
	if p == local_player() and tutorial:
		tutorial.note("inventory")


@rpc("authority", "call_local", "reliable")
func _spill_fx(item_id: String, pos: Vector3, dir: Vector2, peer: int) -> void:
	var launch := Vector3(dir.x, 0, dir.y) * 3.2 + Vector3(randf_range(-0.6, 0.6), 3.0, randf_range(-0.6, 0.6))
	Debris.spawn(entities, item_id, pos, launch)
	Audio.play("spill")
	var who: Player = players.get(peer)
	Fx.float_text(entities, "Đổ %s!" % Balance.item_name(item_id).to_lower(), pos + Vector3(0, 1.2, 0), Color("ff8a65"))
	if who and who == local_player():
		hud.flash_danger()


## Generic one-shot effect broadcast: sound + floating text.
@rpc("authority", "call_local", "reliable")
func _fx(sfx: String, pos: Vector3, text: String, color: Color, _peer: int) -> void:
	if sfx != "":
		Audio.play(sfx)
	if text != "":
		Fx.float_text(entities, text, pos, color)


func fx_all(sfx: String, pos: Vector3, text: String, color: Color, peer := 0) -> void:
	_fx.rpc(sfx, pos, text, color, peer)


func end_with(result: Dictionary) -> void:
	for p in players.values():
		p.bot = null
	finished.emit(result)
