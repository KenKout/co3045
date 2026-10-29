class_name StaticBatcher
extends RefCounted
## Merges every static mesh under a staging node into one mesh per material.
## Kenney models share one palette texture per pack, so a whole level collapses into a
## handful of draw calls. Non-mesh nodes (lights) are moved to the target unchanged.


static func bake(staging: Node3D, target: Node3D) -> int:
	var tools := {}  # material -> SurfaceTool
	var keep := []
	var stack := [[staging, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var xf: Transform3D = item[1]
		if node != staging and node is Node3D:
			xf = xf * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var mi: MeshInstance3D = node
			for s in mi.mesh.get_surface_count():
				var mat: Material = mi.material_override
				if mat == null:
					mat = mi.get_surface_override_material(s)
				if mat == null:
					mat = mi.mesh.surface_get_material(s)
				if not tools.has(mat):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[mat] = st
				(tools[mat] as SurfaceTool).append_from(mi.mesh, s, xf)
		elif node is Light3D:
			keep.append([node, xf])
			continue
		for c in node.get_children():
			stack.append([c, xf])
	for k in keep:
		var light: Light3D = k[0]
		light.get_parent().remove_child(light)
		light.transform = k[1]
		target.add_child(light)
	for mat in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[mat] as SurfaceTool).commit()
		mi.material_override = mat
		target.add_child(mi)
	staging.free()
	return tools.size()
