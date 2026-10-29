class_name MapBuilder
extends RefCounted
## Builds static level geometry and collision from an ASCII map.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_DEBRIS := 4

const WALL_COLORS := [Color("f2c46d"), Color("e8a07a"), Color("8fc1b5"), Color("f0dcb4"), Color("d98f6f"), Color("b7d39a")]
const ROOF_COLOR := Color("b5523b")
const SIDEWALK := Color("d9c3a0")
const SIDEWALK_NIGHT := Color("6f6a7a")
const ROAD := Color("57514f")
const STRIPE := Color("efe3c8")


static func build(level_root: Node3D, map: Array, night: bool, rng: RandomNumberGenerator) -> void:
	# Meshes go into a staging node and are merged per material at the end (StaticBatcher).
	var root := Node3D.new()
	var w: int = map[0].length()
	var h: int = map.size()
	var t := Balance.TILE
	var statics := StaticBody3D.new()
	statics.name = "Statics"
	statics.collision_layer = LAYER_WORLD
	statics.collision_mask = 0
	level_root.add_child(statics)

	# Ground slab (sidewalk) for the whole map.
	var ground := Mat.box(Vector3(w * t + 30, 1.0, h * t + 30), SIDEWALK_NIGHT if night else SIDEWALK, Vector3(w * t / 2.0, -0.5, h * t / 2.0))
	root.add_child(ground)
	_add_box_shape(statics, Vector3(w * t + 30, 1.0, h * t + 30), Vector3(w * t / 2.0, -0.5, h * t / 2.0))

	# Invisible perimeter so players cannot walk off the map along roads.
	for side in [[Vector3(w * t / 2.0, 1.5, -0.5), Vector3(w * t, 3, 1)], [Vector3(w * t / 2.0, 1.5, h * t + 0.5), Vector3(w * t, 3, 1)],
			[Vector3(-0.5, 1.5, h * t / 2.0), Vector3(1, 3, h * t)], [Vector3(w * t + 0.5, 1.5, h * t / 2.0), Vector3(1, 3, h * t)]]:
		_add_box_shape(statics, side[1], side[0])

	_build_roads(root, map, w, h)
	_build_buildings(root, statics, map, w, h, rng, night)

	for y in h:
		for x in w:
			var ch: String = map[y][x]
			var p := Levels.tile_to_world(x, y)
			match ch:
				"T":
					_tree(root, statics, p, rng)
				"L":
					_lantern(root, statics, p, night)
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


static func _build_roads(root: Node3D, map: Array, w: int, h: int) -> void:
	var t := Balance.TILE
	var y := 0
	while y < h:
		if map[y][0] == "=":
			var y2 := y
			while y2 + 1 < h and map[y2 + 1][0] == "=":
				y2 += 1
			var rows := y2 - y + 1
			var cz := (y + rows / 2.0) * t
			root.add_child(Mat.box(Vector3(w * t + 30, 0.04, rows * t), ROAD, Vector3(w * t / 2.0, 0.02, cz)))
			# curbs
			root.add_child(Mat.box(Vector3(w * t + 30, 0.12, 0.18), STRIPE, Vector3(w * t / 2.0, 0.06, y * t)))
			root.add_child(Mat.box(Vector3(w * t + 30, 0.12, 0.18), STRIPE, Vector3(w * t / 2.0, 0.06, (y2 + 1) * t)))
			# dashed centre line between lanes
			for i in range(-6, w * 2 + 6):
				if i % 2 == 0:
					root.add_child(Mat.box(Vector3(1.2, 0.05, 0.1), STRIPE, Vector3(i * t / 2.0, 0.05, cz)))
			y = y2 + 1
		else:
			y += 1


## Groups connected '#' tiles into blocks so each block reads as one shophouse row.
static func _build_buildings(root: Node3D, statics: StaticBody3D, map: Array, w: int, h: int, rng: RandomNumberGenerator, night: bool) -> void:
	var t := Balance.TILE
	var seen := {}
	for y in h:
		for x in w:
			if map[y][x] != "#" or seen.has(Vector2i(x, y)):
				continue
			var cells := []
			var stack := [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			while not stack.is_empty():
				var c: Vector2i = stack.pop_back()
				cells.append(c)
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n: Vector2i = c + d
					if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and map[n.y][n.x] == "#" and not seen.has(n):
						seen[n] = true
						stack.append(n)
			var perimeter := cells.size() > 12
			for c in cells:
				var hgt := 0.0
				if perimeter:
					# Back row tall (backdrop), sides medium, front row a low fence so the camera sees in.
					hgt = 4.6 if c.y == 0 else (0.7 if c.y == h - 1 else 2.6)
					hgt += float((c.x * 7 + c.y * 3) % 3) * 0.35 if c.y == 0 else 0.0
				else:
					hgt = 1.9 + float((cells[0].x + cells[0].y) % 3) * 0.3
				var col: Color = WALL_COLORS[(c.x / 2 + c.y * 3 + cells[0].x) % WALL_COLORS.size()]
				if night:
					col = col.darkened(0.45)
				var p := Levels.tile_to_world(c.x, c.y)
				root.add_child(Mat.box(Vector3(t, hgt, t), col, p + Vector3(0, hgt / 2.0, 0)))
				if hgt > 1.0:
					var roof := ROOF_COLOR.darkened(0.4 if night else 0.0)
					root.add_child(Mat.box(Vector3(t + 0.12, 0.18, t + 0.12), roof, p + Vector3(0, hgt + 0.09, 0)))
					root.add_child(Mat.box(Vector3(t - 0.5, 0.04, t - 0.5), roof.lightened(0.1), p + Vector3(0, hgt + 0.2, 0)))
					var hsh: int = (c.x * 31 + c.y * 17) % 7
					if hsh == 0:
						root.add_child(Mat.cyl(0.35, 0.35, 0.6, Color("dfe6e9").darkened(0.4 if night else 0.0), p + Vector3(0.3, hgt + 0.5, -0.2), 8))
					elif hsh == 3:
						root.add_child(Mat.box(Vector3(0.6, 0.35, 0.4), Color("b2bec3").darkened(0.4 if night else 0.0), p + Vector3(-0.3, hgt + 0.36, 0.3)))
					elif hsh == 5:
						root.add_child(Mat.cyl(0.25, 0.32, 0.4, Color("4e8a4a"), p + Vector3(0.4, hgt + 0.4, 0.4), 6))
					# a window facing the camera (+z)
					var win_col := Color("ffd27a") if night else Color("3e5c76")
					root.add_child(Mat.mesh(_quad(Vector2(0.7, 0.8)), win_col, p + Vector3(0, hgt * 0.62, t / 2.0 + 0.01), 0.7 if night else 0.0))
				_add_box_shape(statics, Vector3(t, maxf(hgt, 1.2), t), p + Vector3(0, maxf(hgt, 1.2) / 2.0, 0))


static func _quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


static func _tree(root: Node3D, statics: StaticBody3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	root.add_child(Mat.cyl(0.14, 0.2, 1.6, Color("7a5235"), p + Vector3(0, 0.8, 0), 6))
	var leaf := Color("4e8a4a").lerp(Color("7fb069"), rng.randf())
	root.add_child(Mat.sphere(0.95, leaf, p + Vector3(0, 2.1, 0), 7))
	root.add_child(Mat.sphere(0.6, leaf.lightened(0.15), p + Vector3(0.4, 2.6, 0.2), 6))
	_add_box_shape(statics, Vector3(0.6, 2.0, 0.6), p + Vector3(0, 1.0, 0))


static func _lantern(root: Node3D, statics: StaticBody3D, p: Vector3, night: bool) -> void:
	root.add_child(Mat.cyl(0.06, 0.08, 2.6, Color("3b2f2a"), p + Vector3(0, 1.3, 0), 6))
	root.add_child(Mat.sphere(0.3, Palette.LANTERN, p + Vector3(0, 2.7, 0), 8, 3.0 if night else 0.4))
	if night:
		var l := OmniLight3D.new()
		l.light_color = Palette.LANTERN
		l.omni_range = 7.0
		l.light_energy = 1.6
		l.position = p + Vector3(0, 2.5, 0)
		root.add_child(l)
	_add_box_shape(statics, Vector3(0.3, 2.6, 0.3), p + Vector3(0, 1.3, 0))


## Striped canvas awning on four posts: the hideout tile.
static func _awning(root: Node3D, p: Vector3, rng: RandomNumberGenerator, night: bool) -> void:
	var t := Balance.TILE
	var colors := [Color("c8553d"), Color("fff4e0")]
	for i in 4:
		var stripe := Mat.box(Vector3(t / 4.0, 0.08, t + 0.3), colors[i % 2].darkened(0.35 if night else 0.0), p + Vector3(-t * 3 / 8.0 + i * t / 4.0, 2.25, 0))
		stripe.rotation.x = deg_to_rad(-8)
		root.add_child(stripe)
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			root.add_child(Mat.cyl(0.05, 0.05, 2.2, Color("5a4232"), p + Vector3(dx * (t / 2 - 0.1), 1.1, dz * (t / 2 - 0.1)), 5))
	# low stools and a crate so the tile reads as a hiding spot
	root.add_child(Mat.box(Vector3(0.5, 0.5, 0.5), Color("a0703f"), p + Vector3(0.45, 0.25, -0.5)))
	root.add_child(Mat.cyl(0.18, 0.2, 0.35, Color("2a9d8f"), p + Vector3(-0.5, 0.18, 0.45), 6))
