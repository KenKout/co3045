class_name ItemMesh
extends RefCounted
## Tiny low-poly meshes for goods in baskets and spilled debris.


static func make(id: String) -> Node3D:
	var n := Node3D.new()
	var c: Color = Balance.ITEMS[id]["color"]
	match id:
		"banh_mi":
			var loaf := Mat.cyl(0.05, 0.05, 0.24, c, Vector3.ZERO, 6)
			loaf.rotation.z = PI / 2
			n.add_child(loaf)
		"trung":
			var egg := Mat.sphere(0.06, c, Vector3.ZERO, 6)
			egg.scale = Vector3(1, 1.3, 1)
			n.add_child(egg)
		"che":
			n.add_child(Mat.cyl(0.06, 0.045, 0.12, Color(0.95, 0.95, 0.9, 1), Vector3.ZERO, 6))
			n.add_child(Mat.cyl(0.055, 0.055, 0.03, c, Vector3(0, 0.05, 0), 6))
			n.add_child(Mat.cyl(0.05, 0.05, 0.03, Color("d94f70"), Vector3(0, 0.02, 0), 6))
		_:
			n.add_child(Mat.cyl(0.2, 0.2, 0.06, c, Vector3.ZERO, 10))
	return n
