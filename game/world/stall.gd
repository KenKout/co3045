class_name Stall
extends StaticBody3D
## Supply stall: pressing interact nearby adds one item to the player's lighter basket.

const AWNING := {"banh_mi": Color("e76f51"), "trung": Color("2a9d8f"), "che": Color("8e6cc0"), "mam": Color("c0392b")}

var index := 0
var item_id := "banh_mi"
var night := false


func setup(i: int, id: String, pos: Vector3, is_night: bool) -> void:
	index = i
	item_id = id
	night = is_night
	position = pos
	name = "Stall%d" % i


func _ready() -> void:
	collision_layer = MapBuilder.LAYER_WORLD
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 1.0, 1.1)
	cs.shape = bs
	cs.position.y = 0.5
	add_child(cs)
	var wood := Color("8a5a36")
	add_child(Mat.box(Vector3(1.6, 0.12, 1.1), Color("c79a63"), Vector3(0, 0.85, 0)))
	add_child(Mat.box(Vector3(1.5, 0.75, 1.0), wood, Vector3(0, 0.4, 0)))
	var aw: Color = AWNING[item_id]
	for i in 3:
		var stripe := Mat.box(Vector3(0.6, 0.06, 1.5), aw if i % 2 == 0 else Palette.CREAM, Vector3(-0.6 + i * 0.6, 2.05, 0.1))
		stripe.rotation.x = deg_to_rad(-12)
		add_child(stripe)
	for dx in [-0.75, 0.75]:
		add_child(Mat.cyl(0.04, 0.04, 2.0, Color("3b2f2a"), Vector3(dx, 1.0, -0.45), 5))
	for j in 4:
		var m := ItemMesh.make(item_id)
		m.position = Vector3(-0.45 + j * 0.3, 0.96, 0.1)
		m.scale = Vector3.ONE * 1.4
		add_child(m)
	var sign := Mat.label3d(Balance.item_name(item_id), 44, Palette.CREAM, aw.darkened(0.5))
	sign.position = Vector3(0, 2.55, 0)
	add_child(sign)
	if night:
		var l := OmniLight3D.new()
		l.light_color = Palette.LANTERN
		l.omni_range = 5.0
		l.light_energy = 1.4
		l.position = Vector3(0, 1.8, 0.4)
		add_child(l)
		add_child(Mat.sphere(0.1, Palette.LANTERN, Vector3(0, 1.85, 0.3), 6, 4.0))


func prompt() -> String:
	return "Lấy %s" % Balance.item_name(item_id)
