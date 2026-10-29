class_name Mat
extends RefCounted
## Cached flat-shaded materials for the low-poly look.

static var _cache := {}


static func flat(c: Color, emissive := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [c.to_html(), emissive]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	m.metallic_specular = 0.2
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissive
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


static func mesh(m: Mesh, c: Color, pos := Vector3.ZERO, emissive := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = flat(c, emissive)
	mi.position = pos
	return mi


static func box(size: Vector3, c: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(b, c, pos)


static func cyl(top: float, bottom: float, h: float, c: Color, pos := Vector3.ZERO, seg := 8) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return mesh(m, c, pos)


static func sphere(r: float, c: Color, pos := Vector3.ZERO, seg := 8, emissive := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(seg / 2, 3)
	return mesh(m, c, pos, emissive)


static func label3d(text: String, size := 48, color := Color.WHITE, outline := Color("2b1d14")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Palette.body_bold
	l.font_size = size
	l.outline_size = 12
	l.modulate = color
	l.outline_modulate = outline
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.006
	l.render_priority = 10
	l.outline_render_priority = 9
	return l
