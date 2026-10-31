class_name CharacterModel
extends Node3D
## Animated Kenney "Mini Characters" model with simple locomotion blending.
## The models face +Z; this wrapper turns them to face -Z (the game's forward axis).
## from_look() builds a player's custom vendor: the head (face, hair) of one model on the body
## (clothes) of another, recoloured per part by world/recolor.gdshader (see PlayerLook).

const BLEND := 0.15
const LOOPING := ["idle", "walk", "sprint", "sit", "drive", "holding-both", "crouch"]

var model_name := "character-male-b"
var height := 1.5
var anim: AnimationPlayer
## Custom look (PlayerLook); empty for a plain Kenney model.
var look := {}
var _current := ""

const RECOLOR := preload("res://world/recolor.gdshader")
const COLORMAP := "res://assets/kenney/mini-characters/Textures/colormap.png"
static var _part_meshes := {}  # "<model>/<mesh>" -> ArrayMesh with slot codes in COLOR
static var _colormap: Image
var _oneshot := 0.0


func _init(character: String = "character-male-b", height_m: float = 1.5) -> void:
	model_name = character
	height = height_m


static func from_look(player_look: Dictionary, height_m: float = 1.5) -> CharacterModel:
	var v := PlayerLook.sanitize(player_look)
	var c := CharacterModel.new(PlayerLook.MODELS[int(v["body"])], height_m)
	c.look = v
	return c


func _ready() -> void:
	var inst := Models.fitted("mini-characters", model_name, height, true)
	inst.rotation.y = PI
	add_child(inst)
	if not look.is_empty():
		_dress(inst)
	anim = inst.find_child("AnimationPlayer", true, false)
	if anim:
		for n in LOOPING:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		play("idle")


func play(name_: String, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(name_):
		return
	anim.speed_scale = speed
	if name_ == _current:
		return
	_current = name_
	anim.play(name_, BLEND)


## Picks idle / walk / sprint from planar speed (m/s); playback speed follows ground speed.
func locomote(speed: float, dt: float) -> void:
	if _oneshot > 0.0:
		_oneshot -= dt
		return
	if speed < 0.25:
		play("idle")
	elif speed < 4.2:
		play("walk", clampf(speed / 2.4, 0.6, 1.6))
	else:
		play("sprint", clampf(speed / 5.0, 0.8, 1.4))


## Plays a non-looping animation (e.g. "emote-yes", "pick-up") then returns to locomotion.
func emote(name_: String, duration := 0.9) -> void:
	if anim and anim.has_animation(name_):
		_current = ""
		play(name_)
		_oneshot = duration


# ---------------------------------------------------------------- custom looks
## Swaps in the chosen head and applies the recolour material to head and body.
func _dress(inst: Node3D) -> void:
	var sk: Skeleton3D = inst.find_child("Skeleton3D", true, false)
	var body: MeshInstance3D = sk.get_node("body-mesh")
	var head: MeshInstance3D = sk.get_node("head-mesh")
	var head_model: String = PlayerLook.MODELS[int(look["head"])]
	if head_model != model_name:
		var donor: Node3D = Models.kenney("mini-characters", head_model)
		var dh: MeshInstance3D = donor.find_child("head-mesh", true, false)
		head.mesh = dh.mesh
		head.skin = dh.skin
		donor.free()
	var mat := ShaderMaterial.new()
	mat.shader = RECOLOR
	var src: StandardMaterial3D = body.mesh.surface_get_material(0)
	mat.set_shader_parameter("albedo_tex", src.albedo_texture)
	for slot in PlayerLook.SLOTS:
		mat.set_shader_parameter(slot, PlayerLook.color_for(look, slot))
	body.mesh = part_mesh(model_name, "body-mesh", body.mesh, null)
	head.mesh = part_mesh(head_model, "head-mesh", head.mesh, head.skin)
	body.material_override = mat
	head.material_override = mat


## The mesh of one model part with each vertex tagged by the part it belongs to (cached).
## Head: the face colour family is skin, small dark spots on the face are eyes and mouth (kept),
## the rest is hair. Body: skin-coloured vertices (bare arms, hands, legs) are skin, the rest is
## top (torso and arm bones) or trousers / shoes (leg bones, by height).
static func part_mesh(model: String, mesh_name: String, mesh: Mesh, _skin: Skin) -> ArrayMesh:
	var key := model + "/" + mesh_name
	if _part_meshes.has(key):
		return _part_meshes[key]
	var skin_colors := _skin_colors(model)
	var arrays: Array = mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones = arrays[Mesh.ARRAY_BONES]
	var weights = arrays[Mesh.ARRAY_WEIGHTS]
	var per := 4 if bones.size() == verts.size() * 4 else 8
	var slots := PackedInt32Array()
	slots.resize(verts.size())
	var lum_sum := {}
	var lum_n := {}
	var lums := PackedFloat32Array()
	lums.resize(verts.size())
	for i in verts.size():
		var c := _sample(uvs[i])
		var slot := "keep"
		if mesh_name == "head-mesh":
			if skin_colors.has(c.to_html(false)):
				slot = "skin"
			elif _is_face_detail(c, verts[i], normals[i]):
				slot = "keep"
			else:
				slot = "hair"
		else:
			var bone := _main_bone(bones, weights, i, per)
			if _near_any(c, skin_colors, 0.035):
				slot = "skin"
			elif c.s < 0.12 and c.v > 0.75 and verts[i].y < 0.04:
				slot = "keep"  # white soles
			elif bone == 1 or bone == 2:  # leg-left, leg-right
				slot = "shoes" if verts[i].y < 0.06 else "bottom"
			else:
				slot = "top"
		slots[i] = PlayerLook.CODE[slot]
		var l := _lum(c)
		lums[i] = l
		lum_sum[slot] = float(lum_sum.get(slot, 0.0)) + l
		lum_n[slot] = int(lum_n.get(slot, 0)) + 1
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for i in verts.size():
		var code := slots[i]
		var slot: String = PlayerLook.CODE.find_key(code)
		colors[i] = Color(code / 8.0, float(lum_sum[slot]) / float(lum_n[slot]), 0.0, 1.0)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mesh.surface_get_format(0) | Mesh.ARRAY_FORMAT_COLOR)
	out.surface_set_material(0, mesh.surface_get_material(0))
	_part_meshes[key] = out
	return out


## Texel colours of the model's skin: the median hue and saturation of the warm colours on the
## front of the face, and every head colour close to that (the shaded sides of the same ramp).
## A hair band or ribbon of a similar red is kept apart by saturation.
static func _skin_colors(model: String) -> Dictionary:
	var key := model + "/skin"
	if _part_meshes.has(key):
		return _part_meshes[key]
	var inst: Node3D = Models.kenney("mini-characters", model)
	var mi: MeshInstance3D = inst.find_child("head-mesh", true, false)
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	inst.free()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var hues: Array[float] = []
	var sats: Array[float] = []
	for i in verts.size():
		var c := _sample(uvs[i])
		var hue := fposmod(c.h * 360.0 + 30.0, 360.0) - 30.0
		if normals[i].z > 0.6 and absf(verts[i].x) < 0.14 and verts[i].y > 0.33 and verts[i].y < 0.5 \
				and c.s > 0.2 and c.v > 0.3 and hue < 50.0:
			hues.append(hue)
			sats.append(c.s)
	var out := {}
	if hues.is_empty():
		_part_meshes[key] = out
		return out
	hues.sort()
	sats.sort()
	var mh := hues[hues.size() / 2]
	var ms := sats[sats.size() / 2]
	for i in verts.size():
		var c := _sample(uvs[i])
		var hue := fposmod(c.h * 360.0 + 30.0, 360.0) - 30.0
		if absf(hue - mh) < 7.0 and absf(c.s - ms) < 0.12 and c.v > 0.25:
			out[c.to_html(false)] = c
	_part_meshes[key] = out
	return out


static func _near_any(c: Color, set: Dictionary, tol: float) -> bool:
	if set.has(c.to_html(false)):
		return true
	for k in set:
		var o: Color = set[k]
		if absf(o.r - c.r) + absf(o.g - c.g) + absf(o.b - c.b) < tol * 3.0:
			return true
	return false


static func _is_face_detail(c: Color, v: Vector3, n: Vector3) -> bool:
	return c.v < 0.4 and n.z > 0.5 and absf(v.x) < 0.14 and v.y < 0.56


static func _band(c: Color) -> int:
	return int(fposmod(c.h * 360.0 + 10.0, 360.0) / 20.0)


static func _main_bone(bones, weights, i: int, per: int) -> int:
	var best := 0
	var w := -1.0
	for k in per:
		if weights[i * per + k] > w:
			w = weights[i * per + k]
			best = bones[i * per + k]
	return best


static func _sample(uv: Vector2) -> Color:
	if _colormap == null:
		_colormap = (load(COLORMAP) as Texture2D).get_image()
		if _colormap.is_compressed():
			_colormap.decompress()
	var w := _colormap.get_width()
	var h := _colormap.get_height()
	return _colormap.get_pixel(clampi(int(uv.x * w), 0, w - 1), clampi(int(uv.y * h), 0, h - 1))


static func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return l.r * 0.299 + l.g * 0.587 + l.b * 0.114
