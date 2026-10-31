class_name Customer
extends StaticBody3D
## A customer. Between orders it strolls the sidewalk around its home spot; with an order it
## stops and waits. Passers-by (`passerby`) only stroll and never order. The host moves them
## (walk_step) and replicates the pose; orders are assigned and validated by the host and
## mirrored on every peer for display.

var index := 0
var order := {}  # item id -> remaining count
var original := {}  # item id -> count at order time
var patience_left := 0.0
var patience_total := 1.0
var next_order_in := 0.0  # host only
var wedding := false  # the co-op drop-off table
var vip := false  # "khách sộp" event: pays double, waits less
var passerby := false  # never orders, just walks by
var regular := ""  # Regulars.LIST id when this is a khách quen
var _name_label: Label3D
var nav: GridNav  # sidewalk grid (Level.walk_nav)
var level: Node

var _yaw := 0.0
var _home := Vector2i.ZERO
var _cells: Array[Vector2i] = []
var _path := PackedVector3Array()
var _path_i := 0
var _wait := 0.0
var _blocked := 0.0
var _walk_rng := RandomNumberGenerator.new()
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _last_pos := Vector3.ZERO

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


func setup(i: int, pos: Vector3, rng: RandomNumberGenerator, is_wedding := false, is_passerby := false) -> void:
	index = i
	position = pos
	wedding = is_wedding
	passerby = is_passerby
	name = ("Passerby%d" if passerby else "Customer%d") % i
	var r := RandomNumberGenerator.new()
	r.seed = rng.randi()
	set_meta("look", PlayerLook.random(r))
	set_meta("sit", false)
	_yaw = PI + rng.randf_range(-0.7, 0.7)  # mostly facing the camera
	_walk_rng.seed = rng.randi()
	_home = Levels.world_to_tile(pos)
	_net_pos = pos
	_net_yaw = _yaw
	_last_pos = pos
	_wait = _walk_rng.randf_range(0.0, Balance.STROLL_PAUSE.y)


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
		_character = CharacterModel.from_look(get_meta("look"), 1.35)
		_model.add_child(_character)
		_model.rotation.y = _yaw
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
	_name_label = Mat.label3d("", 38, Color("ffd1dc"), Color("5a2030"))
	_name_label.position = Vector3(0, 1.75, 0)
	_name_label.visible = false
	ui.add_child(_name_label)
	_vip_label = Mat.label3d("Khách sộp ×2", 34, Color("ffd166"), Color("7a4a10"))
	_vip_label.position = Vector3(0, 3.35, 0)
	ui.add_child(_vip_label)
	refresh()


## Turns this customer into a khách quen: their own look and a name tag with hearts.
func set_regular(id: String, hearts: int) -> void:
	regular = id
	var r: Dictionary = Regulars.LIST[id]
	set_meta("look", r["look"])
	if _character:
		var parent := _character.get_parent()
		_character.queue_free()
		_character = CharacterModel.from_look(r["look"], 1.35)
		parent.add_child(_character)
	_name_label.text = "%s  ♥%d" % [r["name"], hearts]
	_name_label.visible = true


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


# ---------------------------------------------------------------- strolling (host)
func walk_step(dt: float) -> void:
	if wedding or nav == null:
		return
	if has_order():
		_path.clear()
		_path_i = 0
		_face_nearest_vendor(dt)
		return
	if _wait > 0.0:
		_wait -= dt
		return
	if _path_i >= _path.size():
		_pick_destination()
		return
	var to := _flat(_path[_path_i] - global_position)
	if to.length() < 0.12:
		_path_i += 1
		if _path_i >= _path.size():
			_wait = _walk_rng.randf_range(Balance.STROLL_PAUSE.x, Balance.STROLL_PAUSE.y)
		return
	var dir := to.normalized()
	# step aside for vendors: wait, and pick another stroll if they keep standing there
	for p in level.players_list():
		if _flat(p.global_position - (global_position + dir * 0.6)).length() < 0.9:
			_blocked += dt
			if _blocked > 2.0:
				_blocked = 0.0
				_path.clear()
				_path_i = 0
			return
	_blocked = 0.0
	global_position += dir * minf(Balance.STROLL_SPEED * dt, to.length())
	_turn_to(Locomotion.yaw_of(Vector2(dir.x, dir.z)), dt)


func _pick_destination() -> void:
	if _cells.is_empty():
		_cells = nav.cells_near(nav.nearest_walkable(_home), Balance.STROLL_RADIUS * (3 if passerby else 1))
		if _cells.is_empty():
			_wait = 999.0
			return
	var target := _cells[_walk_rng.randi_range(0, _cells.size() - 1)]
	_path = nav.path_world(global_position, Levels.tile_to_world(target.x, target.y))
	_path_i = 1 if _path.size() > 1 else 0
	if _path.is_empty():
		_wait = 1.0


func _face_nearest_vendor(dt: float) -> void:
	var best := INF
	var dir := Vector3.ZERO
	for p in level.players_list():
		var d := _flat(p.global_position - global_position)
		if d.length() < minf(best, 7.0):
			best = d.length()
			dir = d
	if dir.length() > 0.3:
		_turn_to(Locomotion.yaw_of(Vector2(dir.x, dir.z)), dt)


func _turn_to(want: float, dt: float) -> void:
	_yaw += clampf(wrapf(want - _yaw, -PI, PI), -6.0 * dt, 6.0 * dt)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func net_pose() -> Array:
	return [global_position.x, global_position.z, _yaw]


func set_net_pose(p: Vector3, y: float) -> void:
	_net_pos = p
	_net_yaw = y


func _process(dt: float) -> void:
	_t += dt
	if not wedding and _character:
		if not multiplayer.is_server():
			global_position = global_position.lerp(_net_pos, minf(1.0, dt * 10.0))
			_yaw = lerp_angle(_yaw, _net_yaw, minf(1.0, dt * 10.0))
		_model.rotation.y = _yaw
		var speed := _flat(global_position - _last_pos).length() / maxf(dt, 0.001)
		_last_pos = global_position
		_character.locomote(speed, dt)
		# only a customer waiting with an order is solid; strollers and passers-by never block
		collision_layer = MapBuilder.LAYER_WORLD if has_order() else 0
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
