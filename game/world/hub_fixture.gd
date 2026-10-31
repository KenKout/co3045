class_name HubFixture
extends StaticBody3D
## Interactive props in the Xóm trọ hub: gate to the streets, Cô Tư's shop, the bamboo cot
## (sleep), the wardrobe (profile) and the notice board. Built from Kenney models and boxes.

const KINDS := Levels.HUB_FIXTURES

var kind := "gate"
var evening := false


func setup(kind_name: String, pos: Vector3, is_evening: bool) -> void:
	kind = kind_name
	position = pos
	evening = is_evening
	name = "Fixture_" + kind


func _ready() -> void:
	collision_layer = MapBuilder.LAYER_WORLD
	collision_mask = 0
	match kind:
		"gate": _gate()
		"shop": _shop()
		"bed": _bed()
		"wardrobe": _wardrobe()
		"board": _board()
		"cau": _cau()


func _collide(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	add_child(cs)


func _sign(text: String, y: float, bg: Color) -> void:
	var l := Mat.label3d(text, 46, Palette.CREAM, bg)
	l.position = Vector3(0, y, 0)
	add_child(l)


func _lamp(pos: Vector3) -> void:
	if not evening:
		return
	var l := OmniLight3D.new()
	l.light_color = Palette.LANTERN
	l.omni_range = 5.5
	l.light_energy = 1.6
	l.position = pos
	add_child(l)
	add_child(Mat.sphere(0.12, Palette.LANTERN, pos, 6, 4.0))


## Two red posts and a beam: walking through is not possible, interacting opens the map.
func _gate() -> void:
	var red := Color("b23a2b")
	for dx in [-1.6, 1.6]:
		add_child(Mat.box(Vector3(0.28, 2.6, 0.28), red, Vector3(dx, 1.3, 0)))
		_collide(Vector3(0.3, 2.6, 0.3), Vector3(dx, 1.3, 0))
	add_child(Mat.box(Vector3(3.9, 0.3, 0.4), red.darkened(0.2), Vector3(0, 2.7, 0)))
	add_child(Mat.box(Vector3(2.6, 0.5, 0.08), Palette.TURMERIC, Vector3(0, 2.3, 0.18)))
	var lbl := Mat.label3d("Ra phố bán hàng", 34, Palette.INK, Color(0, 0, 0, 0))
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.position = Vector3(0, 2.3, 0.24)
	add_child(lbl)
	for dx in [-1.6, 1.6]:
		var lan := Models.fitted("holiday-kit", "lantern-hanging", 0.45, true)
		lan.position = Vector3(dx * 0.6, 2.1, 0.1)
		add_child(lan)
	_lamp(Vector3(0, 2.0, 0.6))


func _shop() -> void:
	add_child(Models.fitted("furniture-kit", "table", 1.8))
	add_child(Mat.box(Vector3(1.82, 0.04, 1.0), Color("f7c072"), Vector3(0, 0.79, 0)))
	for j in 3:
		var box := Models.fitted("furniture-kit", "cardboardBoxClosed" if j % 2 == 0 else "cardboardBoxOpen", 0.42)
		box.position = Vector3(-0.6 + j * 0.6, 0.8, -0.1)
		add_child(box)
	var radio := Models.fitted("furniture-kit", "radio", 0.3)
	radio.position = Vector3(0.75, 0.8, 0.25)
	add_child(radio)
	# canopy over the counter
	var colors := [Color("2a9d8f"), Palette.CREAM]
	for i in 5:
		var st := Mat.box(Vector3(0.46, 0.05, 1.7), colors[i % 2], Vector3(-0.92 + i * 0.46, 2.15, -0.3))
		st.rotation.x = deg_to_rad(-10)
		add_child(st)
	for dx in [-1.05, 1.05]:
		add_child(Mat.cyl(0.04, 0.04, 2.15, Color("4a3a30"), Vector3(dx, 1.07, -1.0), 5))
	var co := CharacterModel.new("character-female-d", 1.4)
	co.position = Vector3(0.0, 0, -0.85)
	add_child(co)
	_collide(Vector3(1.9, 1.0, 1.2), Vector3(0, 0.5, 0))
	_sign("Tiệm Cô Tư", 2.9, Color("1f5f58"))
	_lamp(Vector3(0, 1.9, 0.2))


## Chõng tre: a bamboo cot with a pillow and a mosquito-net frame.
func _bed() -> void:
	var bamboo := Color("c8a165")
	add_child(Mat.box(Vector3(1.9, 0.08, 1.0), bamboo, Vector3(0, 0.45, 0)))
	for i in 7:
		add_child(Mat.box(Vector3(0.04, 0.02, 1.0), bamboo.darkened(0.25), Vector3(-0.85 + i * 0.28, 0.5, 0)))
	for dx in [-0.88, 0.88]:
		for dz in [-0.44, 0.44]:
			add_child(Mat.cyl(0.04, 0.04, 0.45, bamboo.darkened(0.3), Vector3(dx, 0.22, dz), 5))
			add_child(Mat.cyl(0.02, 0.02, 1.4, Color("5a4232"), Vector3(dx, 1.15, dz), 4))
	add_child(Mat.box(Vector3(0.45, 0.12, 0.7), Palette.CREAM, Vector3(-0.65, 0.57, 0)))
	add_child(Mat.box(Vector3(1.2, 0.04, 0.95), Color("8e6cc0"), Vector3(0.25, 0.53, 0)))
	var net := Mat.box(Vector3(1.85, 0.02, 0.95), Color(1, 1, 1, 1), Vector3(0, 1.85, 0))
	add_child(net)
	_collide(Vector3(1.9, 0.9, 1.0), Vector3(0, 0.45, 0))
	_sign("Chõng tre", 2.4, Color("6b4a33"))
	_lamp(Vector3(0.9, 1.6, 0.6))


func _wardrobe() -> void:
	var wood := Color("9b6a43")
	add_child(Mat.box(Vector3(1.1, 1.8, 0.55), wood, Vector3(0, 0.9, 0)))
	add_child(Mat.box(Vector3(0.02, 1.6, 0.02), wood.darkened(0.4), Vector3(0, 0.92, 0.28)))
	for dx in [-0.08, 0.08]:
		add_child(Mat.sphere(0.035, Palette.TURMERIC, Vector3(dx, 0.95, 0.3), 6))
	# a spare nón lá on top
	add_child(Mat.cyl(0.0, 0.32, 0.2, Color("ecd9a0"), Vector3(0, 1.9, 0), 10))
	var mirror := Mat.box(Vector3(0.45, 0.9, 0.04), Color("bcd4e6"), Vector3(0.85, 0.95, 0.1))
	add_child(mirror)
	_collide(Vector3(1.4, 1.8, 0.6), Vector3(0.15, 0.9, 0))
	_sign("Tủ đồ · Hồ sơ", 2.5, Color("6b4a33"))


## A chalk circle on the ground with a cầu lying in it. Not solid: you walk into the circle.
func _cau() -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.85
	t.outer_radius = 0.95
	t.rings = 32
	t.ring_segments = 4
	ring.mesh = t
	ring.scale = Vector3(1, 0.05, 1)
	ring.position.y = 0.02
	ring.material_override = Mat.flat(Color("f2ead8"))
	add_child(ring)
	add_child(Mat.cyl(0.07, 0.07, 0.05, Palette.INK, Vector3(0, 0.03, 0), 8))
	var cols := [Palette.TERRACOTTA, Palette.TURMERIC, Palette.LEAF, Color("3d5a80")]
	for k in 4:
		var f := Mat.box(Vector3(0.03, 0.22, 0.06), cols[k], Vector3(0, 0.16, 0))
		f.rotation = Vector3(0.35 * cos(k * PI / 2), k * PI / 2, 0.35 * sin(k * PI / 2))
		add_child(f)
	_sign("Đá cầu", 1.2, Palette.LEAF)


func _board() -> void:
	var wood := Color("6b4a33")
	for dx in [-0.75, 0.75]:
		add_child(Mat.box(Vector3(0.12, 2.0, 0.12), wood, Vector3(dx, 1.0, 0)))
	add_child(Mat.box(Vector3(1.7, 1.0, 0.08), Color("c8a165"), Vector3(0, 1.45, 0)))
	var papers := [Palette.CREAM, Color("f7c072"), Color("8cc084"), Palette.CREAM]
	for i in papers.size():
		var p := Mat.box(Vector3(0.32, 0.4, 0.02), papers[i], Vector3(-0.55 + i * 0.37, 1.45 + (0.1 if i % 2 else -0.08), 0.06))
		p.rotation.z = deg_to_rad(-6 + i * 4)
		add_child(p)
	_collide(Vector3(1.7, 2.0, 0.3), Vector3(0, 1.0, 0))
	_sign("Bảng tin", 2.35, wood)


func prompt(is_host: bool, phase: String) -> String:
	match kind:
		"gate":
			if phase == "evening":
				return "Hôm nay bán xong rồi"
			return "Chọn khu đi bán" if is_host else "Chờ chủ phòng chọn khu"
		"shop":
			return "Vào Tiệm Cô Tư" if is_host else "Xem Tiệm Cô Tư"
		"bed":
			if not is_host:
				return "Chủ phòng quyết định đi ngủ"
			return "Đi ngủ" if phase == "evening" else "Ngủ luôn (bỏ qua hôm nay)"
		"wardrobe":
			return "Mở hồ sơ"
		"board":
			return "Xem bảng tin"
		"cau":
			return "Đá cầu"
	return ""
