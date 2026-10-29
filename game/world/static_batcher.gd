class_name StaticBatcher
extends RefCounted
## Merges static MeshInstance3D children of a staging node into one mesh per material.
## The level is built from hundreds of primitive boxes; batching cuts draw calls by ~10x.


static func bake(staging: Node3D, target: Node3D) -> int:
	var tools := {}  # material -> SurfaceTool
	for child in staging.get_children():
		if child is MeshInstance3D and child.mesh:
			var mat: Material = child.material_override
			if not tools.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[mat] = st
			var st: SurfaceTool = tools[mat]
			for s in child.mesh.get_surface_count():
				st.append_from(child.mesh, s, child.transform)
		else:
			staging.remove_child(child)
			target.add_child(child)
	for mat in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = tools[mat].commit()
		mi.material_override = mat
		target.add_child(mi)
	staging.free()
	return tools.size()
