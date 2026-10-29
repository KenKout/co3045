class_name Models
extends RefCounted
## Loading, sizing and recolouring of imported glTF models (Kenney, Poly Pizza).

const K := "res://assets/kenney/"

const BUILDINGS_LOW := ["building-c", "building-a", "building-h", "building-b", "building-d", "building-c"]
const BUILDINGS_TALL := ["building-f", "building-g", "building-l", "building-i", "building-a", "building-b", "building-d"]
const WALL_VARIANTS := ["yellow", "teal", "pink", "cream", "mint", "blue"]
const CHARACTERS := ["character-female-a", "character-female-b", "character-female-c", "character-female-d",
	"character-female-e", "character-female-f", "character-male-b", "character-male-c", "character-male-d",
	"character-male-e", "character-male-f"]
const PATROL_CHARACTER := "character-male-a"

static var _scenes := {}
static var _aabbs := {}
static var _textures := {}
static var _materials := {}


static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]


static func kenney(pack: String, model: String) -> Node3D:
	return scene(K + pack + "/" + model + ".glb").instantiate()


## Local-space bounds of a model as authored (cached per path).
static func bounds(path: String) -> AABB:
	if _aabbs.has(path):
		return _aabbs[path]
	var inst: Node3D = scene(path).instantiate()
	var out := _merged_aabb(inst, Transform3D.IDENTITY)
	inst.free()
	_aabbs[path] = out
	return out


static func _merged_aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var stack := [[n, xf]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var t: Transform3D = item[1]
		if node is Node3D and node != n:
			t = t * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var b: AABB = t * (node as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for c in node.get_children():
			stack.append([c, t])
	return out


## Instances a Kenney model scaled uniformly so its largest horizontal side (or height) matches.
static func fitted(pack: String, model: String, size_m: float, by_height := false) -> Node3D:
	var path := K + pack + "/" + model + ".glb"
	var n: Node3D = scene(path).instantiate()
	var b := bounds(path)
	var ref: float = b.size.y if by_height else maxf(b.size.x, b.size.z)
	n.scale = Vector3.ONE * (size_m / maxf(ref, 0.001))
	return n


static func fitted_path(path: String, size_m: float, by_height := false) -> Node3D:
	var n: Node3D = scene(path).instantiate()
	var b := bounds(path)
	var ref: float = b.size.y if by_height else maxf(b.size.x, b.size.z)
	n.scale = Vector3.ONE * (size_m / maxf(ref, 0.001))
	return n


## Swaps the palette texture of every material (Kenney models share one colormap.png).
static func retexture(n: Node, tex_path: String) -> void:
	if not _textures.has(tex_path):
		_textures[tex_path] = load(tex_path)
	var tex: Texture2D = _textures[tex_path]
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m is StandardMaterial3D:
				var key := "%s|%d" % [tex_path, m.get_instance_id()]
				if not _materials.has(key):
					var dup: StandardMaterial3D = m.duplicate()
					dup.albedo_texture = tex
					_materials[key] = dup
				mi.set_surface_override_material(s, _materials[key])


static func set_shadows(n: Node, on: bool) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _xray := {}

const XRAY_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_inverted, depth_draw_never, cull_back, blend_mix;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.3, 0.45);
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
"""


## Adds a pass drawn only where the character is hidden behind something (inverted depth test),
## so a vendor stays visible behind buildings without tinting them when in plain view.
static func add_xray(n: Node, c: Color) -> void:
	var key := c.to_html()
	if not _xray.has(key):
		var sh := Shader.new()
		sh.code = XRAY_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tint", Color(c, 0.5))
		m.render_priority = 1
		_xray[key] = m
	for g in n.find_children("*", "MeshInstance3D", true, false):
		(g as MeshInstance3D).material_overlay = _xray[key]
