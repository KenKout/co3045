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
## Sidewalk-only grid for customers and passers-by (no roads).
var walk_nav := GridNav.new()
var peer_ids: Array = []
## Upgrade effects for this shift, derived from the host's upgrade tiers.
var perks := Perks.new()
## Today's weather from the host's calendar ("sun", "hot", "rain"); see Balance.WEATHER.
var weather := "sun"
## Today's festival (Balance.FESTIVALS id) or "".
var festival := ""
var _rain: GPUParticles3D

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


func setup(id: int, rng_seed: int, ids: Array, upgrade_tiers: Dictionary = {}, day_weather := "sun", day_festival := "") -> void:
	weather = day_weather if Balance.WEATHER.has(day_weather) else "sun"
	level_id = id
	cfg = Levels.get_level(id)
	rng.seed = rng_seed
	map = cfg["map"]
	festival = day_festival if Balance.FESTIVALS.has(day_festival) and not cfg["tutorial"] else ""
	if festival != "":
		var item: String = Balance.FESTIVALS[festival]["item"]
		cfg = cfg.duplicate(true)
		cfg["items"].append(item)
		map = Levels.with_popup_stall(map, Balance.STALL_CHARS.find_key(item))
	peer_ids = ids
	perks = Perks.from_tiers(upgrade_tiers)


func _ready() -> void:
	_build_environment()
	MapBuilder.build(self, map, cfg["night"], rng, not cfg["tutorial"])
	nav.build(map)
	walk_nav.build(map, Levels.is_sidewalk)
	entities = Node3D.new()
	entities.name = "Entities"
	add_child(entities)
	_spawn_fixtures()
	_spawn_players()
	if festival != "":
		_festival_decor()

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
	if Game.cli.has("camtarget"):
		camera.target = customers[int(Game.cli["camtarget"])]
		camera.bounds = Rect2(-100, -100, 400, 400)
	if not Game.cli.has("camtarget"):
		camera.bounds = Rect2(6, 6, map[0].length() * Balance.TILE - 12, map.size() * Balance.TILE - 14)
	add_child(camera)
	camera.make_current()

	hud = HudScript.new()
	hud.level = self
	add_child(hud)
	if Game.cli.has("nohud"):
		hud.visible = false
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
	if weather == "rain":
		_start_rain()
		Audio.music("music_rain")
		Audio.ambience("amb_rain")
	else:
		Audio.music("music_night" if cfg["night"] else "music_day")
		Audio.ambience("")
	shift.begin()


## Lanterns and strings of lights along the sidewalks in front of the houses.
func _festival_decor() -> void:
	var spots: Array[Vector2i] = []
	for y in range(1, map.size() - 1):
		for x in range(1, String(map[y]).length() - 1):
			if String(map[y])[x] == "." and (String(map[y - 1])[x] == "#" or String(map[y + 1])[x] == "#"):
				spots.append(Vector2i(x, y))
	var r := RandomNumberGenerator.new()
	r.seed = level_id * 31 + 7
	var n := mini(14, spots.size())
	for k in n:
		var cell: Vector2i = spots[r.randi_range(0, spots.size() - 1)]
		var model := "lantern-hanging" if festival == "trung_thu" or k % 2 == 0 else "lights-colored"
		var m := Models.fitted("holiday-kit", model, 0.9 if model == "lantern-hanging" else 2.0)
		m.position = Levels.tile_to_world(cell.x, cell.y) + Vector3(0, 2.3, 0)
		m.rotation.y = r.randf() * TAU
		entities.add_child(m)
		if model == "lantern-hanging" and cfg["night"]:
			var glow := OmniLight3D.new()
			glow.light_color = Color("ffb347")
			glow.light_energy = 1.2
			glow.omni_range = 3.5
			glow.position = m.position
			entities.add_child(glow)


## Rain gusts blow on rain days and during a shower event.
func gusty() -> bool:
	return weather == "rain" or shift.event_active("shower")


## Rain streaks that follow the camera.
func _start_rain() -> void:
	if _rain:
		_rain.emitting = true
		return
	_rain = GPUParticles3D.new()
	_rain.amount = 900 if RenderingServer.get_current_rendering_method() != "gl_compatibility" else 400
	_rain.lifetime = 0.9
	_rain.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 14)
	pm.direction = Vector3(0.15, -1, 0.05)
	pm.spread = 3.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3(0, -6, 0)
	_rain.process_material = pm
	var streak := QuadMesh.new()
	streak.size = Vector2(0.025, 0.55)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.8, 0.88, 1.0, 0.45)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = sm
	_rain.draw_pass_1 = streak
	add_child(_rain)


func set_shower(on: bool) -> void:
	if weather == "rain":
		return
	if on:
		_start_rain()
		Audio.ambience("amb_rain", -9.0)
	else:
		if _rain:
			_rain.emitting = false
		Audio.ambience("")


## Lighting differs per renderer: Forward+ (desktop default) gets SSAO, glow and physically
## brighter lights; the OpenGL fallback / Web build keeps the values tuned for it.
func _build_environment() -> void:
	var night: bool = cfg["night"]
	var rain := weather == "rain"
	var hot := weather == "hot"
	var forward := RenderingServer.get_current_rendering_method() != "gl_compatibility"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("141b2e") if night else Color("f6d8a8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a6aa8") if night else Color("c9d6ec")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("a8b8ff") if night else Color("ffe9c8")
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 45.0
	if forward:
		env.ambient_light_energy = 0.35 if night else 0.32
		sun.light_energy = 0.35 if night else 1.05
		env.tonemap_exposure = 1.0
		env.tonemap_white = 6.0
		env.ssao_enabled = true
		env.ssao_radius = 1.2
		env.ssao_intensity = 1.8
		env.ssao_power = 1.4
		env.glow_enabled = true
		env.glow_intensity = 0.6 if night else 0.25
		env.glow_bloom = 0.08 if night else 0.02
		env.glow_hdr_threshold = 0.9
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.12
		env.adjustment_contrast = 1.04
	else:
		env.ambient_light_energy = 0.2 if night else 0.12
		sun.light_energy = 0.18 if night else 0.4
		env.tonemap_exposure = 0.95
	if rain:
		# overcast: grey sky, soft weak sun, desaturated
		env.background_color = Color("39404d") if night else Color("9aa3ad")
		env.ambient_light_color = Color("8090a8")
		sun.light_color = Color("c8d0dc")
		sun.light_energy *= 0.55
		sun.shadow_blur = 3.0
		if forward:
			env.adjustment_saturation = 0.85
			env.fog_enabled = true
			env.fog_light_color = Color("9aa3ad")
			env.fog_density = 0.008
	elif hot and not night:
		env.background_color = Color("ffd59a")
		sun.light_color = Color("fff0c8")
		sun.light_energy *= 1.15
		if forward:
			env.adjustment_saturation = 1.2
	if Game.cli.has("amb"):
		env.ambient_light_energy = float(Game.cli["amb"])
	if Game.cli.has("sun"):
		sun.light_energy = float(Game.cli["sun"])
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)


func _spawn_fixtures() -> void:
	var stall_items := Balance.STALL_CHARS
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
	_spawn_passersby()
	for c in customers:
		c.nav = walk_nav
		c.level = self


## People on the street who are not shopping. Spawned from the shared rng, so every peer
## builds the same crowd.
func _spawn_passersby() -> void:
	if cfg["tutorial"]:
		return
	var spots: Array[Vector2i] = []
	for y in map.size():
		for x in map[y].length():
			if map[y][x] == ".":
				spots.append(Vector2i(x, y))
	var n := int(round(customers.size() * Balance.PASSERBY_RATIO))
	for _k in n:
		var cell := spots[rng.randi_range(0, spots.size() - 1)]
		var c := Customer.new()
		c.setup(customers.size(), Levels.tile_to_world(cell.x, cell.y), rng, false, true)
		entities.add_child(c)
		customers.append(c)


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
		p.setup(id, int(info["slot"]), info["name"], self, info)
		p.position = pts[int(info["slot"]) % pts.size()]
		entities.add_child(p)
		p.interact_pressed.connect(_on_interact_pressed)
		p.load_back_pressed.connect(_on_load_back_pressed)
		p.shift_requested.connect(_on_shift_requested)
		p.call_requested.connect(func(_pl): _req_call.rpc_id(1))
		p.swap_requested.connect(func(_pl): _req_swap.rpc_id(1))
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


func _process(_dt: float) -> void:
	if _rain and is_instance_valid(camera):
		_rain.global_position = camera.global_position + Vector3(0, 2.0, -10.0)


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
			# players choose: E front, R back. The bot lets the pole balance itself.
			_req_load.rpc_id(1, it["index"], -1 if p.bot else Carrier.FRONT)
		"deliver":
			shift.request_deliver(it["index"])
		"tray":
			hazards.request_tray()
		"full":
			Audio.play("bonk", 0.0, -8.0)


## R: at a stall, load into the back basket.
func _on_load_back_pressed(p: Player) -> void:
	var it := best_interaction(p)
	if it.get("kind", "") == "load":
		_req_load.rpc_id(1, it["index"], Carrier.BACK)
	elif it.get("kind", "") == "full":
		Audio.play("bonk", 0.0, -8.0)


func _on_shift_requested(_p: Player, from: int) -> void:
	_req_shift.rpc_id(1, from)


@rpc("any_peer", "call_local", "reliable")
func _req_shift(from: int) -> void:
	if not multiplayer.is_server():
		return
	var p: Player = players.get(_sender())
	if p == null or from < 0 or from > 1:
		return
	if p.carrier.shift_item(from) != "":
		broadcast_inventory(p)
		_shift_note.rpc_id(p.peer_id)
		_fx.rpc("hide", p.global_position + Vector3(0, 1.6, 0), "Trước → Sau" if from == Carrier.FRONT else "Sau → Trước", Palette.CREAM, p.peer_id)


@rpc("any_peer", "call_local", "reliable")
func _req_swap() -> void:
	if not multiplayer.is_server():
		return
	var p: Player = players.get(_sender())
	if p == null:
		return
	_swap_on.rpc(p.peer_id)


## The swing state swaps on the owner (it simulates the swing); inventory everywhere.
@rpc("authority", "call_local", "reliable")
func _swap_on(peer: int) -> void:
	var p: Player = players.get(peer)
	if p == null:
		return
	p.carrier.swap_baskets()
	p.refresh_basket_meshes()
	Fx.float_text(entities, "Đổi vai!", p.global_position + Vector3(0, 2.2, 0), Palette.CREAM, 40)
	if tutorial and p == local_player():
		tutorial.note("swapped")


## Rao hàng: nearby customers order soon; patrols on their round hear it too.
@rpc("any_peer", "call_local", "reliable")
func _req_call() -> void:
	if not multiplayer.is_server() or not shift.is_running():
		return
	var p: Player = players.get(_sender())
	if p == null:
		return
	var lured := 0
	for c in customers:
		if c.passerby or c.has_order() or _dist2d(c.global_position, p.global_position) > Balance.CALL_RADIUS:
			continue
		var t := rng.randf_range(Balance.CALL_ORDER_IN.x, Balance.CALL_ORDER_IN.y)
		if c.next_order_in > t:
			c.next_order_in = t
			lured += 1
	var heard := false
	for pt in hazards.patrols:
		heard = pt.hear(p.global_position, Balance.CALL_HEAR) or heard
	var item := ""
	for b in p.carrier.baskets:
		if not b.is_empty():
			item = b[0]
			break
	shift.stats["calls"] += 1
	_call_fx.rpc(p.peer_id, Balance.CALLS.get(item, Balance.CALLS[""]), lured, heard)


@rpc("authority", "call_local", "reliable")
func _call_fx(peer: int, text: String, lured: int, heard: bool) -> void:
	var p: Player = players.get(peer)
	if p == null:
		return
	Audio.play("call_bell", 0.05, -4.0)
	Fx.float_text(entities, text, p.global_position + Vector3(0, 2.5, 0), Color("fff3c4"), 44)
	if p == local_player() and hud:
		if heard:
			hud.toast("Dân phòng nghe tiếng rao, đang tới!", Palette.DANGER)
		elif lured > 0:
			hud.toast("%d khách gần đây sắp gọi hàng" % lured, Palette.LEAF)


@rpc("authority", "call_local", "reliable")
func _shift_note() -> void:
	if tutorial:
		tutorial.note("shifted")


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
func _req_load(stall_index: int, basket: int) -> void:
	if not multiplayer.is_server() or not shift.is_running():
		return
	var sid := _sender()
	var p: Player = players.get(sid)
	if p == null or stall_index < 0 or stall_index >= stalls.size():
		return
	var s := stalls[stall_index]
	if _dist2d(p.global_position, s.global_position) > Balance.INTERACT_RADIUS + 0.8:
		return
	if p.carrier.add_item(s.item_id, clampi(basket, -1, 1)) >= 0:
		shift.stats["goods_cost"] += Balance.item_cost(s.item_id)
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
	shift.credit(sid, "spilled")
	if Balance.ITEMS[item_id].get("hot", false):
		shift.stats["burns"] += 1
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
	if p.is_local and perks.lid_delay > 0.0 and p.shifting <= 0.0:
		p.shifting = perks.lid_delay
		p._shift_from = -3  # opening the lid: nothing happens when it ends
	if p == local_player() and tutorial:
		tutorial.note("inventory")


@rpc("authority", "call_local", "reliable")
func _spill_fx(item_id: String, pos: Vector3, dir: Vector2, peer: int) -> void:
	if Balance.ITEMS[item_id].get("hot", false):
		Audio.play("sizzle", 0.05)
		Fx.float_text(entities, "Bỏng!", pos + Vector3(0, 1.8, 0), Color("ff6b5b"), 54)
		var burnt: Player = players.get(peer)
		if burnt and burnt == local_player():
			burnt.stunned = maxf(burnt.stunned, Balance.BURN_STUN)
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
