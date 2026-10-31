class_name PoleRig
extends Node3D
## The visible đòn gánh: a flat bamboo pole that bends under the load, a light rope cradle
## (quang) of four strands from each end down to a hoop, and a round woven basket (thúng)
## hanging at knee height. Pure visuals; the swing comes from Carrier's pendulums.

const BAMBOO := Color("d8b46a")
const BAMBOO_NODE := Color("a9823f")
const ROPE := Color("efe2c0")
const WEAVE := Color("b98a4a")
const WEAVE_DARK := Color("7d5a2e")
const SEGMENTS := 9
## Visible rope length from the pole end to the basket rim (shorter than the physics
## pendulum length so the basket bottom sits where the pendulum bob is).
const ROPE_VIS := 0.46
const BASKET_TOP_R := 0.23
const BASKET_BOT_R := 0.17
const BASKET_H := 0.15

## Pivot nodes at the pole ends; rotate them to swing the cradles. [front, back]
var hangers: Array[Node3D] = []
## Where the item meshes go inside each basket. [front, back]
var holders: Array[Node3D] = []

var _segments: Array[MeshInstance3D] = []
var _seg_len := 0.0
var _half := 0.0


func _init(half_length: float) -> void:
	_half = half_length


func _ready() -> void:
	var total := _half * 2.0 + 0.2
	_seg_len = total / SEGMENTS
	for k in SEGMENTS:
		# flat-ish split bamboo: wider than tall
		var seg := Mat.box(Vector3(0.07, 0.035, _seg_len + 0.005), BAMBOO)
		add_child(seg)
		_segments.append(seg)
		if k % 2 == 1:
			var node := Mat.box(Vector3(0.078, 0.042, 0.02), BAMBOO_NODE)
			seg.add_child(node)
	for i in 2:
		var h := Node3D.new()
		h.position = Vector3(0, 0, -_half if i == Carrier.FRONT else _half)
		add_child(h)
		_build_cradle(h)
		hangers.append(h)
	bend(0.0)


func _build_cradle(h: Node3D) -> void:
	# a little hook where the cradle hangs from the pole
	h.add_child(Mat.cyl(0.018, 0.018, 0.06, ROPE.darkened(0.25), Vector3(0, -0.03, 0), 5))
	var rim_y := -ROPE_VIS
	var knot := Vector3(0, -0.06, 0)
	for a in 4:
		var ang := TAU * (a + 0.5) / 4.0
		var foot := Vector3(cos(ang) * BASKET_TOP_R * 0.92, rim_y, sin(ang) * BASKET_TOP_R * 0.92)
		var span := foot - knot
		var strand := Mat.cyl(0.011, 0.011, span.length(), ROPE, knot + span / 2.0, 4)
		strand.basis = Basis(Quaternion(Vector3.DOWN, span.normalized()))
		h.add_child(strand)
		# the strand continues down the basket wall and under it (the quang cradle)
		var down := Mat.cyl(0.011, 0.011, BASKET_H, ROPE, Vector3(foot.x * 0.86, rim_y - BASKET_H / 2.0, foot.z * 0.86), 4)
		h.add_child(down)
	# hoop that holds the four strands at the rim
	var hoop := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = BASKET_TOP_R - 0.012
	t.outer_radius = BASKET_TOP_R + 0.012
	t.rings = 20
	t.ring_segments = 4
	hoop.mesh = t
	hoop.position.y = rim_y
	hoop.material_override = Mat.flat(ROPE)
	h.add_child(hoop)
	# the thúng: a shallow round basket, woven bands of two tones
	var bands := 3
	for b in bands:
		var f0 := float(b) / bands
		var f1 := float(b + 1) / bands
		var r0 := lerpf(BASKET_TOP_R, BASKET_BOT_R, f0)
		var r1 := lerpf(BASKET_TOP_R, BASKET_BOT_R, f1)
		var band := Mat.cyl(r0, r1, BASKET_H / bands, WEAVE if b % 2 == 0 else WEAVE_DARK,
			Vector3(0, rim_y - BASKET_H * (f0 + f1) / 2.0, 0), 14)
		h.add_child(band)
	var rim := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = BASKET_TOP_R - 0.02
	rt.outer_radius = BASKET_TOP_R + 0.005
	rt.rings = 20
	rt.ring_segments = 5
	rim.mesh = rt
	rim.position.y = rim_y + 0.005
	rim.material_override = Mat.flat(WEAVE_DARK)
	h.add_child(rim)
	var holder := Node3D.new()
	holder.position.y = rim_y - BASKET_H + 0.05
	h.add_child(holder)
	holders.append(holder)


## Woven lids on both baskets (nap_thung upgrade), hinged open at the back.
func add_lids() -> void:
	for h in hangers:
		var lid := Mat.cyl(BASKET_TOP_R * 0.8, BASKET_TOP_R + 0.02, 0.05, WEAVE_DARK, Vector3(0, -ROPE_VIS + 0.03, 0), 14)
		lid.rotation.x = -0.25
		h.add_child(lid)


## Bends the pole: `sag` metres of droop at each end (from the load), plus `tilt_kg`
## imbalance which makes the heavier end droop more.
func bend(sag: float, tilt := 0.0) -> void:
	var total := _half * 2.0 + 0.2
	for k in SEGMENTS:
		var z0 := -total / 2.0 + k * _seg_len
		var z1 := z0 + _seg_len
		var y0 := _droop(z0, sag, tilt)
		var y1 := _droop(z1, sag, tilt)
		var seg := _segments[k]
		seg.position = Vector3(0, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
		seg.rotation.x = atan2(y1 - y0, _seg_len) * -1.0
	for i in 2:
		var z := -_half if i == Carrier.FRONT else _half
		hangers[i].position.y = _droop(z, sag, tilt)


## Droop at position z along the pole: a parabola from the shoulder (z = 0).
func _droop(z: float, sag: float, tilt: float) -> float:
	var u := clampf(z / _half, -1.15, 1.15)
	# front (z < 0) gets extra droop when tilt > 0 (front heavier)
	var side := -1.0 if z < 0.0 else 1.0
	return -(sag + tilt * -side) * u * u
