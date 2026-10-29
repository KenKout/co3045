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
	var table := Models.fitted("furniture-kit", "table", 1.6)
	add_child(table)
	var cloth := Mat.box(Vector3(1.62, 0.04, 1.0), AWNING[item_id].lightened(0.25), Vector3(0, 0.79, 0))
	add_child(cloth)
	var parasol := Models.fitted("city-kit-commercial", "detail-parasol-a" if index % 2 == 0 else "detail-parasol-b", 2.1, true)
	parasol.position = Vector3(-0.75, 0, -0.55)
	add_child(parasol)
	# goods on display
	for j in 5:
		var m := ItemMesh.make(item_id)
		m.position = Vector3(-0.6 + j * 0.3, 0.82, 0.12 + (j % 2) * 0.12)
		m.scale = Vector3.ONE * 1.3
		add_child(m)
	if item_id == "che":
		var pot := Models.fitted("food-kit", "pot-stew", 0.42)
		pot.position = Vector3(0.45, 0.8, -0.25)
		add_child(pot)
	elif item_id == "trung":
		var bowl := Models.fitted("food-kit", "bowl", 0.4)
		bowl.position = Vector3(0.45, 0.8, -0.25)
		add_child(bowl)
	else:
		var display := Models.fitted("mini-market", "display-bread", 0.7)
		display.position = Vector3(0.45, 0.8, -0.25)
		add_child(display)
	var seller := CharacterModel.new(Models.CHARACTERS[(index * 3 + 2) % Models.CHARACTERS.size()], 1.35)
	seller.position = Vector3(0.15, 0, -0.85)
	seller.rotation.y = PI
	add_child(seller)
	for dx in [-0.5, 0.5]:
		var stool := Models.fitted("furniture-kit", "stoolBar", 0.32)
		stool.position = Vector3(dx, 0, 0.85)
		add_child(stool)
	var sign := Mat.label3d(Balance.item_name(item_id), 44, Palette.CREAM, (AWNING[item_id] as Color).darkened(0.5))
	sign.position = Vector3(0, 2.75, 0)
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
