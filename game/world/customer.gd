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

var _bubble: Label3D
var _bar_bg: MeshInstance3D
var _bar: MeshInstance3D
var _marker: MeshInstance3D
var _model: Node3D
var _t := 0.0
var _react := 0.0


func setup(i: int, pos: Vector3, rng: RandomNumberGenerator, is_wedding := false) -> void:
	index = i
	position = pos
	wedding = is_wedding
	name = "Customer%d" % i
	set_meta("shirt", Color.from_hsv(rng.randf(), 0.45, 0.85))
	rotation.y = rng.randf_range(-0.6, 0.6)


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
		_model.add_child(Mat.cyl(1.0, 1.0, 0.1, Color("c0392b"), Vector3(0, 0.8, 0), 14))
		_model.add_child(Mat.cyl(0.12, 0.2, 0.8, Color("6b4f3a"), Vector3(0, 0.4, 0), 6))
		_model.add_child(Mat.box(Vector3(0.9, 1.2, 0.05), Color("d4372c"), Vector3(0, 2.2, -0.9)))
		var sign := Mat.label3d("Tiệc cưới", 46, Color("ffd166"), Color("7a1f17"))
		sign.position = Vector3(0, 3.0, -0.9)
		add_child(sign)
	else:
		var shirt: Color = get_meta("shirt")
		_model.add_child(Mat.cyl(0.24, 0.32, 0.95, shirt, Vector3(0, 0.72, 0), 8))
		_model.add_child(Mat.sphere(0.22, Color("d9a47c"), Vector3(0, 1.38, 0), 8))
		_model.add_child(Mat.sphere(0.23, Color("2b1d14"), Vector3(0, 1.45, 0.04), 8))
		_model.add_child(Mat.cyl(0.07, 0.08, 0.3, Color("8a5a36"), Vector3(0, 0.15, 0.25), 5))
	_bubble = Mat.label3d("", 40, Palette.INK, Palette.CREAM)
	_bubble.outline_size = 22
	_bubble.position = Vector3(0, 2.55, 0)
	add_child(_bubble)
	var q := BoxMesh.new()
	q.size = Vector3(1.0, 0.1, 0.02)
	_bar_bg = Mat.mesh(q, Color(0.17, 0.11, 0.08, 0.7), Vector3(0, 2.05, 0))
	_bar_bg.top_level = false
	add_child(_bar_bg)
	_bar = Mat.mesh(q, Palette.LEAF, Vector3(0, 2.05, 0.015))
	add_child(_bar)
	var diamond := SphereMesh.new()
	diamond.radius = 0.16
	diamond.height = 0.32
	diamond.radial_segments = 4
	diamond.rings = 2
	_marker = Mat.mesh(diamond, Palette.TURMERIC, Vector3(0, 3.2, 0), 1.2)
	add_child(_marker)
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
	_react = 1.0 if happy else -1.0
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


func _process(dt: float) -> void:
	_t += dt
	if has_order():
		patience_left = maxf(0.0, patience_left - dt)
		var f := patience_left / patience_total
		_bar.scale.x = maxf(f, 0.001)
		_bar.position.x = -(1.0 - f) * 0.5
		_bar.material_override = Mat.flat(Palette.LEAF if f > 0.5 else (Palette.TURMERIC if f > 0.25 else Palette.DANGER))
		_marker.position.y = 3.2 + sin(_t * 4.0) * 0.12
		_marker.rotation.y += dt * 2.0
	if _react != 0.0:
		var s := signf(_react)
		_react = move_toward(_react, 0.0, dt * 1.5)
		_model.position.y = absf(sin(_t * 18.0)) * 0.25 * absf(_react) if s > 0 else 0.0
		_model.rotation.z = sin(_t * 30.0) * 0.15 * absf(_react) if s < 0 else 0.0


func prompt() -> String:
	return "Giao hàng" if not wedding else "Giao mâm cỗ"
