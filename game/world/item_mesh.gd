class_name ItemMesh
extends RefCounted
## Goods in baskets, on stalls and as spilled debris (Kenney Food Kit models).

const MODELS := {
	"banh_mi": ["loaf-baguette", 0.26],
	"trung": ["egg", 0.1],
	"che": ["ice-cream-cup", 0.15],
	"mam": ["cake", 0.5],
	"dua": ["coconut", 0.2],
	"pho": ["bowl", 0.18],
	"nuoc_mia": ["soda-glass", 0.14],
	"banh_tt": ["dim-sum", 0.16],
	"dua_hau": ["watermelon", 0.28],
}


static func make(id: String) -> Node3D:
	var spec: Array = MODELS.get(id, MODELS["banh_mi"])
	var n := Node3D.new()
	var m := Models.fitted("food-kit", spec[0], spec[1])
	if id == "banh_mi":
		m.rotation.y = randf_range(-0.5, 0.5)
	n.add_child(m)
	return n
