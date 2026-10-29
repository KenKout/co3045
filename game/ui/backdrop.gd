class_name Backdrop
extends Control
## Menu illustration drawn in code: dawn street with shophouses, a lantern string and a
## vendor whose baskets swing on the same pendulum model the game uses.

var night := false
var _swing := SwingPendulum.new(0.6, 0.9)
var _t := 0.0
var _walker_x := 0.0
var _prev_v := 0.0
var _v := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_walker_x = 0.72


func _process(dt: float) -> void:
	_t += dt
	# The vendor strolls, pauses, strolls: speed changes drive the basket swing.
	var cycle := fmod(_t, 7.0)
	var target_v := 0.0 if cycle > 5.0 else 1.6
	_v = move_toward(_v, target_v, 2.2 * dt)
	var a := (_v - _prev_v) / maxf(dt, 0.0001)
	_prev_v = _v
	_swing.step(Vector2(a, 0), dt)
	_walker_x = fmod(_walker_x + _v * dt * 0.018, 1.25)
	queue_redraw()


func _draw() -> void:
	var s := size
	var sky_top := Color("1f2a44") if night else Color("f6c58f")
	var sky_bottom := Color("3d4a6b") if night else Color("fbe3bd")
	var steps := 24
	for i in steps:
		var c := sky_top.lerp(sky_bottom, float(i) / steps)
		draw_rect(Rect2(0, s.y * 0.75 * i / steps, s.x, s.y * 0.75 / steps + 1), c)
	# sun
	var sun_c := Vector2(s.x * 0.74, s.y * 0.34)
	draw_circle(sun_c, s.y * 0.16, Color("f29e4c", 0.35))
	draw_circle(sun_c, s.y * 0.11, Color("f4a259"))
	# far rooftops
	_houses(s, s.y * 0.52, Color("e3a978"), 0.11, 7)
	# near shophouses
	_houses(s, s.y * 0.6, Color("c8553d"), 0.16, 3, true)
	# street
	draw_rect(Rect2(0, s.y * 0.76, s.x, s.y * 0.24), Color("d9c3a0"))
	draw_rect(Rect2(0, s.y * 0.76, s.x, 6), Color("2b1d14", 0.25))
	# lantern string
	var y0 := s.y * 0.04
	var pts := PackedVector2Array()
	for i in 41:
		var x := s.x * i / 40.0
		pts.append(Vector2(x, y0 + sin(PI * fmod(i / 10.0, 1.0)) * 26.0))
	draw_polyline(pts, Color("2b1d14", 0.6), 2.0, true)
	for i in range(18, 40, 4):
		var p := pts[i]
		var sway := sin(_t * 1.6 + i) * 3.0
		draw_line(p, p + Vector2(sway, 14), Color("2b1d14", 0.6), 1.5)
		draw_circle(p + Vector2(sway, 26), 12, Color("e63946") if i % 8 == 2 else Color("f2a541"))
		draw_rect(Rect2(p + Vector2(sway - 6, 12), Vector2(12, 4)), Color("2b1d14", 0.8))
	_vendor(Vector2(s.x * (_walker_x - 0.1), s.y * 0.86), s.y / 720.0)


func _houses(s: Vector2, base_y: float, col: Color, width_frac: float, seed_i: int, windows := false) -> void:
	if s.x < 50.0:
		return
	var x := -20.0
	var i := seed_i
	while x < s.x + 20.0:
		var w := s.x * width_frac * (0.8 + 0.4 * fmod(i * 0.37, 1.0))
		var h := s.y * (0.18 + 0.14 * fmod(i * 0.61, 1.0))
		var c := col.lerp(Color("f2c46d"), fmod(i * 0.29, 0.5)) if windows else col
		draw_rect(Rect2(x, base_y - h + s.y * 0.16, w - 4, h), c)
		draw_rect(Rect2(x - 6, base_y - h + s.y * 0.16 - 10, w + 8, 12), Color("9e3d29") if windows else col.darkened(0.1))
		if windows:
			for k in 2:
				draw_rect(Rect2(x + w * (0.2 + k * 0.38), base_y - h + s.y * 0.16 + h * 0.2, w * 0.22, h * 0.26), Color("3e5c76"))
				draw_rect(Rect2(x + w * (0.2 + k * 0.38) - 3, base_y - h + s.y * 0.16 + h * 0.2 + h * 0.26, w * 0.22 + 6, 5), Color("fff4e0"))
		x += w
		i += 1


func _vendor(feet: Vector2, k: float) -> void:
	var ink := Color("2b1d14")
	var bob := absf(sin(_t * 7.0)) * 4.0 * k * (_v / 1.6)
	var hip := feet + Vector2(0, -70 * k - bob)
	var stride := sin(_t * 7.0) * 14.0 * k * (_v / 1.6)
	draw_line(hip, feet + Vector2(stride, 0), ink, 7 * k, true)
	draw_line(hip, feet + Vector2(-stride, 0), ink, 7 * k, true)
	var shoulder := hip + Vector2(0, -62 * k)
	draw_line(hip, shoulder, Color("e76f51"), 26 * k, true)
	draw_circle(shoulder + Vector2(0, -22 * k), 15 * k, Color("e0b089"))
	# nón lá
	draw_colored_polygon(PackedVector2Array([shoulder + Vector2(-34 * k, -26 * k), shoulder + Vector2(34 * k, -26 * k), shoulder + Vector2(0, -58 * k)]), Color("e9d8a6"))
	draw_polyline(PackedVector2Array([shoulder + Vector2(-34 * k, -26 * k), shoulder + Vector2(0, -58 * k), shoulder + Vector2(34 * k, -26 * k)]), ink, 2.0, true)
	# pole and two swinging baskets
	var half := 92.0 * k
	var a := shoulder + Vector2(-half, 4 * k)
	var b := shoulder + Vector2(half, -2 * k)
	draw_line(a, b, Color("c8a165"), 6 * k, true)
	var rope := 62.0 * k
	var th := _swing.theta.x
	for end in [a, b]:
		var bob_p: Vector2 = end + Vector2(sin(th), cos(th)) * rope
		draw_line(end, bob_p + Vector2(-16 * k, 0), Color("6b4f3a"), 2.0, true)
		draw_line(end, bob_p + Vector2(16 * k, 0), Color("6b4f3a"), 2.0, true)
		var basket := PackedVector2Array([bob_p + Vector2(-24 * k, 0), bob_p + Vector2(24 * k, 0), bob_p + Vector2(18 * k, 22 * k), bob_p + Vector2(-18 * k, 22 * k)])
		draw_colored_polygon(basket, Color("a87b4f"))
		draw_circle(bob_p + Vector2(-8 * k, -4 * k), 7 * k, Color("d9a05b"))
		draw_circle(bob_p + Vector2(8 * k, -5 * k), 7 * k, Color("efe6d2"))
		basket.append(basket[0])
		draw_polyline(basket, ink, 2.0, true)
