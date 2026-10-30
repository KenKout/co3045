class_name Customer
extends StaticBody3D
## A customer waiting at a fixed spot. Orders are assigned and validated by the host;
## every peer mirrors the order for display.

var index := 0
var order := {}  # item id -> remaining count
var original := {}  # item id -> count at order time
var patience_left := 0.0
var patience_total := 1.0
var next_order_in := 0.0  # host only
var wedding := false  # the co-op drop-off table
var vip := false  # "khách sộp" event: pays double, waits less

var _bubble: Label3D
var _bar_bg: MeshInstance3D
var _bar: MeshInstance3D
var _marker: MeshInstance3D
var _vip_label: Label3D
var _model: Node3D
var _character: CharacterModel
var _guests: Array = []
var _t := 0.0
var _react := 0.0


func setup(i: int, pos: Vector3, rng: RandomNumberGenerator, is_wedding := false) -> void:
	index = i
	position = pos
	wedding = is_wedding
	name = "Customer%d" % i
	set_meta("character", Models.CHARACTERS[rng.randi_range(0, Models.CHARACTERS.size() - 1)])
	set_meta("sit", false)
	rotation.y = PI + rng.randf_range(-0.7, 0.7)  # mostly facing the camera


func _ready() -> void:
	collision_layer = MapBuilder.LAYER_WORLD
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.4 if not wedding else 1.0
	shape.height = 1.6
	cs.shape = shape
	cs.position.y = 0.8
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	if wedding:
		var table := Models.fitted("furniture-kit", "tableCloth", 2.0)
		_model.add_child(table)
		var cake := Models.fitted("food-kit", "cake", 0.55)
		cake.position = Vector3(0, 0.78, 0)
		_model.add_child(cake)
		for k in 2:
			var guest := CharacterModel.new(["character-female-d", "character-male-d"][k], 1.4)
			guest.position = Vector3(-0.5 + k * 1.0, 0, -1.1)
			guest.rotation.y = PI
			_model.add_child(guest)
			_guests.append(guest)
		var lights := Models.fitted("holiday-kit", "lights-red", 2.6)
		lights.position = Vector3(0, 2.2, -1.5)
		_model.add_child(lights)
		_model.add_child(Mat.box(Vector3(2.4, 1.4, 0.06), Color("c62f2f"), Vector3(0, 1.4, -1.65)))
		var sign := Mat.label3d("Tiệc cưới", 46, Color("ffd166"), Color("7a1f17"))
		sign.position = Vector3(0, 2.7, -1.6)
		add_child(sign)
	else:
		_character = CharacterModel.new(get_meta("character"), 1.35)
		_model.add_child(_character)
		if get_meta("sit"):
			var stool := Models.fitted("furniture-kit", "stoolBar", 0.36)
			stool.position = Vector3(0, 0, 0.05)
			_model.add_child(stool)
			_character.position.y = 0.12
			_character.play("sit")
	# Order UI faces the camera regardless of how the customer stands.
	var ui := Node3D.new()
	ui.rotation.y = -rotation.y
	add_child(ui)
	_bubble = Mat.label3d("", 40, Palette.INK, Palette.CREAM)
	_bubble.outline_size = 22
	_bubble.position = Vector3(0, 2.35, 0)
	ui.add_child(_bubble)
	var q := BoxMesh.new()
	q.size = Vector3(1.0, 0.1, 0.02)
	_bar_bg = Mat.mesh(q, Color(0.17, 0.11, 0.08, 0.7), Vector3(0, 1.9, 0))
	_bar_bg.top_level = false
	ui.add_child(_bar_bg)
	_bar = Mat.mesh(q, Palette.LEAF, Vector3(0, 1.9, 0.015))
	ui.add_child(_bar)
	var diamond := SphereMesh.new()
	diamond.radius = 0.16
	diamond.height = 0.32
	diamond.radial_segments = 4
	diamond.rings = 2
	_marker = Mat.mesh(diamond, Palette.TURMERIC, Vector3(0, 2.95, 0), 1.2)
	ui.add_child(_marker)
	_vip_label = Mat.label3d("Khách sộp ×2", 34, Color("ffd166"), Color("7a4a10"))
	_vip_label.position = Vector3(0, 3.35, 0)
	ui.add_child(_vip_label)
	refresh()


func has_order() -> bool:
	return not order.is_empty()


func needs(item_id: String) -> int:
	return int(order.get(item_id, 0))


func set_order(remaining: Dictionary, orig: Dictionary, left: float, total: float) -> void:
	order = remaining
	original = orig
	patience_left = left
	patience_total = maxf(total, 0.01)
	refresh()


func clear_order(happy: bool) -> void:
	order = {}
	original = {}
	vip = false
	_react = 1.0 if happy else -1.0
	if _character:
		_character.emote("emote-yes" if happy else "emote-no", 1.0)
	for g in _guests:
		g.emote("emote-yes", 1.2)
	refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	var lines := []
	for id in order:
		lines.append("%d× %s" % [order[id], Balance.item_name(id)])
	_bubble.text = "\n".join(lines)
	_bubble.visible = has_order()
	_bar.visible = has_order() and not wedding
	_bar_bg.visible = _bar.visible
	_marker.visible = has_order()
	_vip_label.visible = has_order() and vip
	_marker.material_override = Mat.flat(Color("ffd166") if vip else Palette.TURMERIC, 1.6 if vip else 1.2)


func _process(dt: float) -> void:
	_t += dt
	if has_order():
		patience_left = maxf(0.0, patience_left - dt)
		var f := patience_left / patience_total
		_bar.scale.x = maxf(f, 0.001)
		_bar.position.x = -(1.0 - f) * 0.5
		_bar.material_override = Mat.flat(Palette.LEAF if f > 0.5 else (Palette.TURMERIC if f > 0.25 else Palette.DANGER))
		_marker.position.y = 2.95 + sin(_t * 4.0) * 0.12
		_marker.rotation.y += dt * 2.0
	if _react != 0.0:
		_react = move_toward(_react, 0.0, dt)
		if _react == 0.0 and _character and get_meta("sit", false):
			_character.play("sit")


func prompt() -> String:
	return "Giao hàng" if not wedding else "Giao mâm cỗ"
