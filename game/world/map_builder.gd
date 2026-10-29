class_name MapBuilder
extends RefCounted
## Builds static level geometry and collision from an ASCII map using Kenney models:
## shophouses (City Kit Commercial, recoloured), road tiles (City Kit Roads), trees (Nature Kit),
## street furniture. Everything visual is merged per material by StaticBatcher.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_DEBRIS := 4

const SIDEWALK_TEX := "res://assets/textures/sidewalk.png"
const SIDEWALK_NIGHT_TEX := "res://assets/textures/sidewalk_cool.png"
const BUILDING_TEX := "res://assets/kenney/city-kit-commercial/Textures/colormap_%s.png"


static func build(level_root: Node3D, map: Array, night: bool, rng: RandomNumberGenerator, market := true) -> void:
	var root := Node3D.new()
	var w: int = map[0].length()
	var h: int = map.size()
	var t := Balance.TILE
	var statics := StaticBody3D.new()
	statics.name = "Statics"
	statics.collision_layer = LAYER_WORLD
	statics.collision_mask = 0
	level_root.add_child(statics)

	_ground(level_root, statics, w, h, night)
	for side in [[Vector3(w * t / 2.0, 1.5, -0.5), Vector3(w * t, 3, 1)], [Vector3(w * t / 2.0, 1.5, h * t + 0.5), Vector3(w * t, 3, 1)],
			[Vector3(-0.5, 1.5, h * t / 2.0), Vector3(1, 3, h * t)], [Vector3(w * t + 0.5, 1.5, h * t / 2.0), Vector3(1, 3, h * t)]]:
		_add_box_shape(statics, side[1], side[0])

	_roads(root, map, w, h)
	_buildings(root, statics, map, w, h, rng, night, market)
	for y in h:
		for x in w:
			var p := Levels.tile_to_world(x, y)
			match map[y][x]:
				"T":
					_tree(root, statics, p, rng)
				"L":
					_lamp(root, statics, p, night)
				"H":
					_awning(root, p, rng, night)
	StaticBatcher.bake(root, level_root)


static func _add_box_shape(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	body.add_child(cs)


static func _ground(level_root: Node3D, statics: StaticBody3D, w: int, h: int, night: bool) -> void:
	var t := Balance.TILE
	var plane := PlaneMesh.new()
	plane.size = Vector2(w * t + 40, h * t + 40)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(SIDEWALK_NIGHT_TEX if night else SIDEWALK_TEX)
	m.uv1_scale = Vector3(plane.size.x / t, plane.size.y / t, 1)
	m.uv1_offset = Vector3(0.0, 0.0, 0)
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = m
	mi.position = Vector3(w * t / 2.0, 0, h * t / 2.0)
	level_root.add_child(mi)
	_add_box_shape(statics, Vector3(w * t + 40, 1.0, h * t + 40), Vector3(w * t / 2.0, -0.5, h * t / 2.0))


## Each pair of '=' rows becomes one two-lane road built from 4 m Kenney road tiles.
static func _roads(root: Node3D, map: Array, w: int, h: int) -> void:
	var t := Balance.TILE
	var y := 0
	while y < h:
		if map[y][0] == "=" and y + 1 < h and map[y + 1][0] == "=":
			var cz := (y + 1) * t
			for i in range(-3, w / 2 + 4):
				var seg := Models.fitted("city-kit-roads", "road-straight" if i % 5 != 2 else "road-crossing", t * 2.0)
				seg.position = Vector3(i * t * 2.0 + t, 0.01, cz)
				root.add_child(seg)
			y += 2
		else:
			y += 1


static func _facing(map: Array, x: int, y: int, w: int, h: int) -> float:
	# Prefer facing the camera (+z), otherwise the first open neighbour.
	for d in [[0, 1, 0.0], [1, 0, PI / 2], [-1, 0, -PI / 2], [0, -1, PI]]:
		var nx: int = x + d[0]
		var ny: int = y + d[1]
		if nx >= 0 and ny >= 0 and nx < w and ny < h and Levels.is_walkable(map[ny][nx]):
			return d[2]
	return 0.0


static func _buildings(root: Node3D, statics: StaticBody3D, map: Array, w: int, h: int, rng: RandomNumberGenerator, night: bool, market: bool) -> void:
	var t := Balance.TILE
	for y in h:
		for x in w:
			if map[y][x] != "#":
				continue
			var p := Levels.tile_to_world(x, y)
			var edge_row := y == 0
			var front_row := y == h - 1
			var side_col := x == 0 or x == w - 1
			if front_row:
				# The row nearest the camera stays low so it never hides the street.
				_front_planter(root, p, rng, x)
				_add_box_shape(statics, Vector3(t, 1.0, t), p + Vector3(0, 0.5, 0))
				continue
			var interior := not (edge_row or side_col)
			if interior and market:
				_kiosk(root, map, x, y, p, rng, night)
				# canvas + goods block sight as well as movement
				_add_box_shape(statics, Vector3(t, 2.1, t), p + Vector3(0, 1.05, 0))
				continue
			var model: String
			var variant: String
			if interior:
				# One low shophouse model per block, all facing the camera, one colour per block.
				var bid: int = _block_id(map, x, y)
				model = ["building-c", "building-h", "building-a"][bid % 3]
				variant = Models.WALL_VARIANTS[(bid * 2 + 1) % Models.WALL_VARIANTS.size()]
			else:
				var list: Array = Models.BUILDINGS_TALL
				model = list[(x * 7 + y * 13 + rng.randi_range(0, 2)) % list.size()]
				variant = Models.WALL_VARIANTS[(x * 3 + y * 5 + x / 3) % Models.WALL_VARIANTS.size()]
			var b := Models.fitted("city-kit-commercial", model, t * 1.06)
			b.position = p
			if side_col and not edge_row:
				b.rotation.y = PI / 2 if x == 0 else -PI / 2
			elif interior:
				b.rotation.y = 0.0
			else:
				b.rotation.y = _facing(map, x, y, w, h)
			Models.retexture(b, BUILDING_TEX % variant)
			root.add_child(b)
			var bh: float = Models.bounds(Models.K + "city-kit-commercial/" + model + ".glb").size.y * b.scale.x
			_add_box_shape(statics, Vector3(t, maxf(bh, 1.2), t), p + Vector3(0, maxf(bh, 1.2) / 2.0, 0))
			# street clutter in front of some facades (inside the building tile, so no collision issues)
			var fwd := Vector3(sin(b.rotation.y), 0, cos(b.rotation.y))
			var side := Vector3(fwd.z, 0, -fwd.x)
			var roll := (x * 31 + y * 17) % 9
			if roll == 0:
				var pot := Models.fitted("nature-kit", "pot_large", 0.55)
				pot.position = p + fwd * 0.82 + side * 0.6
				root.add_child(pot)
				var plant := Models.fitted("nature-kit", "plant_bushLarge", 0.6)
				plant.position = pot.position + Vector3(0, 0.35, 0)
				root.add_child(plant)
			elif roll == 3 and not night:
				var bike := Models.fitted_path("res://assets/polypizza/scooter_purple.glb" if x % 2 else "res://assets/polypizza/scooter_blue.glb", 1.5)
				bike.position = p + fwd * 0.85
				bike.rotation.y = b.rotation.y + PI / 2
				root.add_child(bike)
			elif roll == 5:
				var bin := Models.fitted("furniture-kit", "trashcan", 0.5, true)
				bin.position = p + fwd * 0.85 - side * 0.6
				root.add_child(bin)


const PRODUCE := ["watermelon", "cabbage", "pumpkin", "banana", "pineapple", "orange", "apple", "coconut", "carrot", "corn", "tomato", "grapes", "eggplant", "fish"]
const CANVAS := [[Color("c8553d"), Color("fff4e0")], [Color("2a9d8f"), Color("fff4e0")], [Color("e9c46a"), Color("c8553d")], [Color("3d5a80"), Color("e0fbfc")], [Color("8e6cc0"), Color("fff4e0")]]


## Interior blocks of a market level: rows of produce kiosks under striped canvas.
## The canvas only covers the back half of each tile so goods stay visible from the camera.
static func _kiosk(root: Node3D, map: Array, x: int, y: int, p: Vector3, rng: RandomNumberGenerator, night: bool) -> void:
	var t := Balance.TILE
	var bid := _block_id(map, x, y)
	var colors: Array = CANVAS[bid % CANVAS.size()]
	var wood := Color("9b6a43") if not night else Color("6b4a33")
	root.add_child(Mat.box(Vector3(t - 0.1, 0.75, t - 0.3), wood, p + Vector3(0, 0.375, 0)))
	root.add_child(Mat.box(Vector3(t - 0.02, 0.06, t - 0.2), wood.lightened(0.2), p + Vector3(0, 0.78, 0)))
	# produce piled on the counter
	for k in 4:
		var id: String = PRODUCE[(bid + x * 3 + y * 5 + k * 7) % PRODUCE.size()]
		var m := Models.fitted("food-kit", id, rng.randf_range(0.28, 0.42))
		m.position = p + Vector3(-0.6 + k * 0.4 + rng.randf_range(-0.05, 0.05), 0.8, 0.25 + rng.randf_range(-0.15, 0.15))
		m.rotation.y = rng.randf() * TAU
		root.add_child(m)
	if (x + y) % 3 == 0:
		var crate := Models.fitted("furniture-kit", "cardboardBoxOpen", 0.55)
		crate.position = p + Vector3(0.55, 0.8, -0.35)
		root.add_child(crate)
	# striped canvas over the back half, sloping down toward the street
	var below_open: bool = y + 1 < map.size() and Levels.is_walkable(map[y + 1][x])
	for i in 4:
		var stripe := Mat.box(Vector3(t / 4.0 + 0.01, 0.05, t * 0.62), colors[i % 2], p + Vector3(-t * 3 / 8.0 + i * t / 4.0, 1.95, -0.45))
		stripe.rotation.x = deg_to_rad(18)
		root.add_child(stripe)
	for dx in [-1, 1]:
		root.add_child(Mat.cyl(0.035, 0.035, 2.1, Color("4a3a30"), p + Vector3(dx * (t / 2 - 0.08), 1.05, -0.85), 5))
	if night and below_open and x % 2 == 0:
		var lan := Models.fitted("holiday-kit", "lantern-hanging", 0.45, true)
		lan.position = p + Vector3(0, 1.45, 0.15)
		root.add_child(lan)
		var l := OmniLight3D.new()
		l.light_color = Color("ffb36b")
		l.omni_range = 4.0
		l.light_energy = 1.3
		l.position = p + Vector3(0, 1.5, 0.4)
		root.add_child(l)


## Top-left tile of the connected '#' block containing (x, y): a stable per-block id.
static func _block_id(map: Array, x: int, y: int) -> int:
	var x0 := x
	while x0 > 0 and map[y][x0 - 1] == "#":
		x0 -= 1
	var y0 := y
	while y0 > 0 and map[y0 - 1][x0] == "#":
		y0 -= 1
	return x0 * 31 + y0 * 7


static func _front_planter(root: Node3D, p: Vector3, rng: RandomNumberGenerator, x: int) -> void:
	var box := Mat.box(Vector3(Balance.TILE, 0.45, Balance.TILE * 0.7), Color("8a7a66"), p + Vector3(0, 0.22, -0.2))
	root.add_child(box)
	var kinds := ["plant_bushLarge", "plant_bush", "flower_redA", "plant_bushSmall", "flower_yellowA"]
	for k in 2:
		var b := Models.fitted("nature-kit", kinds[(x + k * 2) % kinds.size()], 0.8 if k == 0 else 0.5)
		b.position = p + Vector3(-0.45 + k * 0.9, 0.45, -0.2)
		b.rotation.y = rng.randf() * TAU
		root.add_child(b)


static func _tree(root: Node3D, statics: StaticBody3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var kinds := ["tree_palmTall", "tree_palm", "tree_palmTall", "tree_detailed"]
	var tr := Models.fitted("nature-kit", kinds[rng.randi_range(0, kinds.size() - 1)], 3.6, true)
	tr.position = p
	tr.rotation.y = rng.randf() * TAU
	root.add_child(tr)
	root.add_child(Mat.cyl(0.5, 0.55, 0.12, Color("7a6a58"), p + Vector3(0, 0.06, 0), 10))
	_add_box_shape(statics, Vector3(0.6, 2.0, 0.6), p + Vector3(0, 1.0, 0))


static func _lamp(root: Node3D, statics: StaticBody3D, p: Vector3, night: bool) -> void:
	var lamp := Models.fitted("holiday-kit", "lantern", 2.8, true)
	lamp.position = p
	root.add_child(lamp)
	if night:
		var l := OmniLight3D.new()
		l.light_color = Palette.LANTERN
		l.omni_range = 8.0
		l.light_energy = 2.2
		l.shadow_enabled = false
		l.position = p + Vector3(0, 2.6, 0)
		root.add_child(l)
	_add_box_shape(statics, Vector3(0.35, 2.6, 0.35), p + Vector3(0, 1.3, 0))


## Striped canvas awning on four posts with plastic stools: the hideout tile.
static func _awning(root: Node3D, p: Vector3, rng: RandomNumberGenerator, night: bool) -> void:
	var t := Balance.TILE
	var colors := [Color("c8553d"), Color("fff4e0")]
	for i in 4:
		var stripe := Mat.box(Vector3(t / 4.0, 0.06, t + 0.4), colors[i % 2], p + Vector3(-t * 3 / 8.0 + i * t / 4.0, 2.25, 0))
		stripe.rotation.x = deg_to_rad(-8)
		root.add_child(stripe)
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			root.add_child(Mat.cyl(0.04, 0.04, 2.2, Color("4a3a30"), p + Vector3(dx * (t / 2 - 0.1), 1.1, dz * (t / 2 - 0.1)), 5))
	var table := Models.fitted("furniture-kit", "tableRound", 0.75)
	table.position = p + Vector3(0.35, 0, -0.45)
	root.add_child(table)
	for k in 2:
		var stool := Models.fitted("furniture-kit", "stoolBar", 0.32)
		stool.position = p + Vector3(-0.55 + k * 0.45, 0, 0.5 - k * 0.2)
		stool.rotation.y = rng.randf() * TAU
		root.add_child(stool)
	if night:
		var lan := Models.fitted("holiday-kit", "lantern-hanging", 0.5, true)
		lan.position = p + Vector3(0, 1.6, 0.3)
		root.add_child(lan)
		var l := OmniLight3D.new()
		l.light_color = Color("ffb36b")
		l.omni_range = 3.5
		l.light_energy = 1.2
		l.position = p + Vector3(0, 1.7, 0.3)
		root.add_child(l)
