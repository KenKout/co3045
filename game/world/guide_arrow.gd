class_name GuideArrow
extends Node3D
## Ground arrow at the local vendor's feet that follows the A* route to the tracked objective,
## plus a pulsing ring on the objective itself. Hidden when close enough to interact.

const RADIUS := 1.3  # metres from the vendor's centre to the first chevron
const REPATH := 0.4
const LOOKAHEAD := 1.8

var level: Node
var target := Vector3.INF

var _arrow: Node3D
var _chevrons: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _path := PackedVector3Array()
var _path_for := Vector3.INF
var _repath_cd := 0.0
var _t := 0.0


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(Palette.TURMERIC, 0.95)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 2
	_arrow = Node3D.new()
	add_child(_arrow)
	var mesh := _chevron_mesh()
	for i in 3:
		var c := MeshInstance3D.new()
		c.mesh = mesh
		c.material_override = mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arrow.add_child(c)
		_chevrons.append(c)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.9
	torus.rings = 32
	torus.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.scale = Vector3(1, 0.08, 1)
	_ring.material_override = mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	add_child(_ring)


## Flat "V" pointing along -Z, 0.5 m wide.
func _chevron_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 0, -0.32), Vector3(0.3, 0, 0.02), Vector3(0.18, 0, 0.1), Vector3(0, 0, -0.14), Vector3(-0.18, 0, 0.1), Vector3(-0.3, 0, 0.02)]
	for tri in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]:
		for k in tri:
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[k])
	return st.commit()


func _process(dt: float) -> void:
	_t += dt
	var p: Player = level.local_player()
	var show: bool = p != null and target != Vector3.INF and Save.setting("guide_arrow") and level.accepting_input()
	var dist := INF
	if p:
		dist = Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length() if target != Vector3.INF else INF
	_arrow.visible = show and dist > Balance.INTERACT_RADIUS
	_ring.visible = show
	if not show:
		return
	_ring.global_position = Vector3(target.x, 0.05, target.z)
	var pulse := 1.0 + 0.08 * sin(_t * 5.0)
	_ring.scale = Vector3(pulse, 0.08, pulse)
	if not _arrow.visible:
		return
	_repath_cd -= dt
	if _repath_cd <= 0.0 or _path_for.distance_to(target) > 0.5:
		_repath_cd = REPATH
		_path_for = target
		_path = level.nav.path_world(p.global_position, target)
	var aim := target
	for q in _path:
		if Vector2(q.x - p.global_position.x, q.z - p.global_position.z).length() >= LOOKAHEAD:
			aim = q
			break
	var dir := Vector2(aim.x - p.global_position.x, aim.z - p.global_position.z)
	if dir.length() < 0.01:
		return
	global_position = Vector3(p.global_position.x, 0.06, p.global_position.z)
	_arrow.rotation.y = Locomotion.yaw_of(dir.normalized())
	# Three chevrons sliding outward on a loop, fading at the far end.
	for i in _chevrons.size():
		var f := fmod(_t * 1.4 + i / 3.0, 1.0)
		var c := _chevrons[i]
		c.position = Vector3(0, 0, -(RADIUS + f * 1.1))
		c.scale = Vector3.ONE * 1.7
		c.transparency = smoothstep(0.55, 1.0, f)
