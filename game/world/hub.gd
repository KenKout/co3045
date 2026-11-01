extends Node3D
## Xóm trọ: the walkable hub between shifts. Everyone in the room walks around together;
## the host's world (day, phase, wallet) decides what the gate and the cot do.
## Implements the same small interface Player expects from a level.

const HudScript := preload("res://ui/hub_hud.gd")

signal view_changed

var map: Array = Levels.HUB_MAP
var view := {}  # Game.world_view() at entry (updated by Game.on_world_view)
var peer_ids: Array = []
var players := {}  # peer id -> Player
var fixtures: Array[HubFixture] = []
## Khách quen in the alley: {"id", "pos", "model", "tag"}.
var neighbours: Array = []
var perks := Perks.new()
var camera: FollowCamera
var hud: CanvasLayer
var entities: Node3D
var rng := RandomNumberGenerator.new()


func setup(ids: Array, world_view: Dictionary) -> void:
	peer_ids = ids
	view = world_view
	perks = Perks.from_tiers(view.get("upgrades", {}))
	rng.seed = 11


func is_evening() -> bool:
	return String(view.get("phase", "morning")) == "evening"


func _ready() -> void:
	_build_environment()
	MapBuilder.build(self, map, is_evening(), rng, false)
	entities = Node3D.new()
	entities.name = "Entities"
	add_child(entities)
	for y in map.size():
		for x in map[y].length():
			var ch: String = map[y][x]
			if HubFixture.KINDS.has(ch):
				var f := HubFixture.new()
				f.setup(HubFixture.KINDS[ch], Levels.tile_to_world(x, y), is_evening())
				entities.add_child(f)
				fixtures.append(f)
	_spawn_neighbours()
	sync_roster(peer_ids)
	camera = FollowCamera.new()
	camera.target = local_player()
	camera.bounds = Rect2(6, 6, map[0].length() * Balance.TILE - 12, map.size() * Balance.TILE - 14)
	add_child(camera)
	camera.make_current()
	hud = HudScript.new()
	hud.hub = self
	add_child(hud)
	if Game.cli.has("nohud"):
		hud.visible = false
	var rain := String(view.get("weather", "sun")) == "rain" and not is_evening()
	Audio.music("music_night" if is_evening() else ("music_rain" if rain else "music_day"))
	Audio.ambience("amb_rain" if rain else "")


func _build_environment() -> void:
	var evening := is_evening()
	var forward := RenderingServer.get_current_rendering_method() != "gl_compatibility"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a2440") if evening else Color("f6d8a8")
	var rainy := String(view.get("weather", "sun")) == "rain" and not evening
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a6aa8") if evening else Color("c9d6ec")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -60, 0) if evening else Vector3(-52, -38, 0)
	sun.light_color = Color("ff9a6a") if evening else Color("ffe9c8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	if forward:
		env.ambient_light_energy = 0.35 if evening else 0.32
		sun.light_energy = 0.55 if evening else 1.05
		env.ssao_enabled = true
		env.ssao_intensity = 1.6
		env.glow_enabled = true
		env.glow_intensity = 0.5 if evening else 0.25
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.12
	else:
		env.ambient_light_energy = 0.2 if evening else 0.12
		sun.light_energy = 0.25 if evening else 0.4
	if rainy:
		env.background_color = Color("9aa3ad")
		env.ambient_light_color = Color("8090a8")
		sun.light_color = Color("c8d0dc")
		sun.light_energy *= 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)


## The khách quen live here: each idles at their spot, and E near them starts a chat.
func _spawn_neighbours() -> void:
	for id in Regulars.LIST:
		var r: Dictionary = Regulars.LIST[id]
		var c := CharacterModel.from_look(r["look"], 1.35)
		c.position = Levels.tile_to_world(r["hub"].x, r["hub"].y)
		c.rotation.y = PI + rng.randf_range(-0.5, 0.5)
		entities.add_child(c)
		var tag := Mat.label3d("", 44, Color("ffd1dc"), Color("5a2030"))
		tag.position = c.position + Vector3(0, 1.75, 0)
		entities.add_child(tag)
		neighbours.append({"id": id, "pos": c.position, "model": c, "tag": tag})
		if r["sit"]:
			var stool := Models.fitted("furniture-kit", "stoolBar", 0.32)
			stool.position = c.position
			entities.add_child(stool)
			c.position.y = 0.05
			c.call_deferred("play", "sit")
	_refresh_tags()


func _refresh_tags() -> void:
	var friends: Dictionary = view.get("friends", {})
	for n in neighbours:
		var r: Dictionary = Regulars.LIST[n["id"]]
		n["tag"].text = "%s  ♥%d/%d" % [r["name"], Regulars.hearts(friends, n["id"]), Regulars.MAX_HEARTS]


func spawn_points() -> Array:
	var pts := []
	for y in map.size():
		for x in map[y].length():
			if map[y][x] == "S":
				pts.append(Levels.tile_to_world(x, y))
	return pts


## Spawns vendors that joined and removes those who left (called on roster changes).
func sync_roster(ids: Array) -> void:
	for id in players.keys():
		if not ids.has(id):
			var gone: Player = players[id]
			players.erase(id)
			gone.queue_free()
			if hud:
				hud.toast("%s đã rời xóm" % gone.display_name)
	var pts := spawn_points()
	for id in ids:
		if players.has(id):
			players[id].set_look(Net.roster.get(id, {}))
			continue
		var info: Dictionary = Net.roster.get(id, {"name": "Người bán", "slot": 0})
		var p := Player.new()
		p.setup(id, int(info["slot"]), info["name"], self, info)
		p.position = pts[int(info["slot"]) % pts.size()]
		entities.add_child(p)
		p.interact_pressed.connect(_on_interact_pressed)
		players[id] = p
		if hud and id != multiplayer.get_unique_id():
			hud.toast("%s vào xóm" % p.display_name)
	if not Game.cli.is_empty():
		print("[auto] hub players=%d" % players.size())


func local_player() -> Player:
	return players.get(multiplayer.get_unique_id())


func get_player(id: int) -> Player:
	return players.get(id)


func players_list() -> Array:
	return players.values()


func accepting_input() -> bool:
	return not Game.main.has_screen()


func on_local_spill(_p: Player, _basket: int, _item_id: String, _dir: Vector2) -> void:
	pass


func set_view(v: Dictionary) -> void:
	view = v
	if not neighbours.is_empty():
		_refresh_tags()
	view_changed.emit()


func best_interaction(p: Player) -> Dictionary:
	if p == null:
		return {}
	var best := {}
	var best_d := INF
	for n in neighbours:
		var dn := Vector2(p.global_position.x - n["pos"].x, p.global_position.z - n["pos"].z).length()
		if dn < Balance.INTERACT_RADIUS and dn < best_d:
			best_d = dn
			best = {"kind": "talk", "id": n["id"], "text": "Nói chuyện với %s" % Regulars.LIST[n["id"]]["name"]}
	for f in fixtures:
		var d := Vector2(p.global_position.x - f.global_position.x, p.global_position.z - f.global_position.z).length()
		var reach := Balance.INTERACT_RADIUS + (0.8 if f.kind in ["gate", "shop"] else 0.3)
		if d < reach and d < best_d:
			best_d = d
			best = {"kind": f.kind, "text": f.prompt(Net.is_host(), String(view.get("phase", "morning")))}
	return best


func _on_interact_pressed(p: Player) -> void:
	var it := best_interaction(p)
	var host := Net.is_host()
	var evening := is_evening()
	match it.get("kind", ""):
		"gate":
			if evening:
				hud.toast("Hôm nay bán xong rồi. Về chõng tre ngủ để sang ngày mới.")
			elif host:
				Game.show_hub_picker()
			else:
				hud.toast("Chủ phòng sẽ chọn khu bán cho cả nhóm.")
		"shop":
			if host:
				Game.show_shop(Game.main.clear_screen)
			else:
				hud.toast("Chủ phòng mua đồ nghề cho cả xóm. Ví: %s" % Balance.format_money(int(view.get("wallet", 0))))
		"bed":
			if host:
				Game.host_sleep()
			else:
				hud.toast("Chủ phòng quyết định khi nào đi ngủ.")
		"wardrobe":
			Game.show_profile(Game.main.clear_screen)
		"board":
			Game.show_board(Game.main.clear_screen)
		"cau":
			Game.main.show_screen(load("res://ui/da_cau_screen.gd").new())
		"talk":
			var id: String = it["id"]
			var r: Dictionary = Regulars.LIST[id]
			var h := Regulars.hearts(view.get("friends", {}), id)
			hud.toast("%s: \"%s\"  (thích %s)" % [r["name"], Regulars.line(id, h), Balance.item_name(r["likes"]).to_lower()])
			for n in neighbours:
				if n["id"] == id:
					var m: CharacterModel = n["model"]
					m.emote("emote-yes", 1.0)
					get_tree().create_timer(1.0).timeout.connect(func(): m.play("sit" if r["sit"] else "idle"))
	if it.has("kind"):
		Audio.play("ui_click", 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not Game.main.has_screen():
		get_viewport().set_input_as_handled()
		Game.show_hub_menu()
