class_name Widgets
extends RefCounted
## Small drawn UI widgets (no emoji or font glyphs as icons).


class ItemIcon extends Control:
	var item_id := ""
	var empty := false

	func _init(id := "", size_px := 30) -> void:
		item_id = id
		custom_minimum_size = Vector2(size_px, size_px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_item(id: String) -> void:
		item_id = id
		queue_redraw()

	func _draw() -> void:
		var s := size
		var c := s / 2.0
		var ink := Palette.INK
		if item_id == "":
			draw_arc(c, s.x * 0.36, 0, TAU, 20, Color(ink, 0.3), 2.0, true)
			return
		var col: Color = Balance.ITEMS[item_id]["color"]
		match item_id:
			"banh_mi":
				var r := Rect2(Vector2(s.x * 0.08, s.y * 0.3), Vector2(s.x * 0.84, s.y * 0.4))
				draw_style_box(_pill(col, ink), r)
				for i in 3:
					var x := s.x * (0.3 + i * 0.2)
					draw_line(Vector2(x, s.y * 0.38), Vector2(x + s.x * 0.08, s.y * 0.6), Color(ink, 0.6), 2.0, true)
			"trung":
				var pts := PackedVector2Array()
				for i in 24:
					var a := TAU * i / 24.0
					pts.append(c + Vector2(cos(a) * s.x * 0.3, sin(a) * s.y * (0.4 if sin(a) < 0 else 0.34)))
				draw_colored_polygon(pts, col)
				pts.append(pts[0])
				draw_polyline(pts, ink, 2.0, true)
			"che":
				var cup := PackedVector2Array([Vector2(s.x * 0.18, s.y * 0.15), Vector2(s.x * 0.82, s.y * 0.15), Vector2(s.x * 0.7, s.y * 0.9), Vector2(s.x * 0.3, s.y * 0.9)])
				draw_colored_polygon(cup, Color("fdf6e9"))
				draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.21, s.y * 0.3), Vector2(s.x * 0.79, s.y * 0.3), Vector2(s.x * 0.76, s.y * 0.48), Vector2(s.x * 0.24, s.y * 0.48)]), col)
				draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.24, s.y * 0.48), Vector2(s.x * 0.76, s.y * 0.48), Vector2(s.x * 0.73, s.y * 0.66), Vector2(s.x * 0.27, s.y * 0.66)]), Color("d94f70"))
				cup.append(cup[0])
				draw_polyline(cup, ink, 2.0, true)
			"dua":
				draw_circle(c, s.x * 0.38, col)
				draw_arc(c, s.x * 0.38, 0, TAU, 24, ink, 2.0, true)
				draw_circle(c + Vector2(0, -s.y * 0.1), s.x * 0.16, Color("f2f2e6"))
				draw_line(c + Vector2(s.x * 0.05, -s.y * 0.2), c + Vector2(s.x * 0.28, -s.y * 0.44), ink, 2.0, true)
			"pho":
				var bowl := PackedVector2Array([Vector2(s.x * 0.1, s.y * 0.45), Vector2(s.x * 0.9, s.y * 0.45), Vector2(s.x * 0.72, s.y * 0.85), Vector2(s.x * 0.28, s.y * 0.85)])
				draw_colored_polygon(bowl, Color("fdf6e9"))
				draw_rect(Rect2(Vector2(s.x * 0.14, s.y * 0.42), Vector2(s.x * 0.72, s.y * 0.08)), col)
				bowl.append(bowl[0])
				draw_polyline(bowl, ink, 2.0, true)
				for k in 2:
					var x := s.x * (0.4 + k * 0.2)
					draw_line(Vector2(x, s.y * 0.35), Vector2(x + s.x * 0.05, s.y * 0.12), Color(ink, 0.5), 2.0, true)
			"nuoc_mia":
				var glass := PackedVector2Array([Vector2(s.x * 0.25, s.y * 0.12), Vector2(s.x * 0.75, s.y * 0.12), Vector2(s.x * 0.66, s.y * 0.9), Vector2(s.x * 0.34, s.y * 0.9)])
				draw_colored_polygon(glass, col)
				draw_rect(Rect2(Vector2(s.x * 0.33, s.y * 0.22), Vector2(s.x * 0.34, s.y * 0.14)), Color(1, 1, 1, 0.8))
				glass.append(glass[0])
				draw_polyline(glass, ink, 2.0, true)
				draw_line(Vector2(s.x * 0.58, s.y * 0.02), Vector2(s.x * 0.52, s.y * 0.5), Palette.TERRACOTTA, 2.5, true)
			_:
				draw_circle(c, s.x * 0.42, col)
				draw_arc(c, s.x * 0.42, 0, TAU, 24, ink, 2.0, true)
				draw_circle(c + Vector2(-s.x * 0.12, -s.y * 0.05), s.x * 0.12, Palette.TURMERIC)
				draw_circle(c + Vector2(s.x * 0.14, s.y * 0.08), s.x * 0.1, Palette.LEAF_LIGHT)

	func _pill(col: Color, ink: Color) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = ink
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(size.y * 0.2))
		sb.anti_aliasing = true
		return sb


## Horizontal swing meter: fill = current swing angle, red notch = spill threshold.
class SwingMeter extends Control:
	var angle := 0.0
	var threshold := 45.0
	var active := false
	const MAX_DEG := 60.0

	func _init() -> void:
		custom_minimum_size = Vector2(150, 14)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(a: float, t: float, is_active: bool) -> void:
		angle = a
		threshold = t
		active = is_active
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(Palette.INK, 0.14)
		bg.set_corner_radius_all(int(size.y / 2))
		draw_style_box(bg, r)
		if not active:
			return
		var ratio := clampf(angle / threshold, 0.0, 1.2)
		var col := Palette.LEAF if ratio < 0.6 else (Palette.TURMERIC if ratio < 0.85 else Palette.DANGER)
		var w := size.x * clampf(angle / MAX_DEG, 0.0, 1.0)
		if w > 2.0:
			var fill := bg.duplicate()
			fill.bg_color = col
			draw_style_box(fill, Rect2(Vector2.ZERO, Vector2(maxf(w, size.y), size.y)))
		var tx := size.x * clampf(threshold / MAX_DEG, 0.0, 1.0)
		draw_rect(Rect2(Vector2(tx - 2, -4), Vector2(4, size.y + 8)), Palette.DANGER)


class StarIcon extends Control:
	var filled := false
	var fill_color := Palette.TURMERIC

	func _init(px := 28, is_filled := false) -> void:
		custom_minimum_size = Vector2(px, px)
		filled = is_filled
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_filled(f: bool) -> void:
		filled = f
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + TAU * i / 10.0
			var rr := (size.x * 0.48) if i % 2 == 0 else (size.x * 0.2)
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, fill_color if filled else Color(Palette.INK, 0.12))
		pts.append(pts[0])
		draw_polyline(pts, Palette.INK, 2.0, true)


## Wallet progress with notches at the 1, 2 and 3 star thresholds.
class MoneyBar extends Control:
	var money := 0
	var target := 100

	func _init() -> void:
		custom_minimum_size = Vector2(260, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(m: int, t: int) -> void:
		money = m
		target = maxi(t, 1)
		queue_redraw()

	func _draw() -> void:
		var full := float(target) * 1.6
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(Palette.INK, 0.14)
		bg.set_corner_radius_all(8)
		draw_style_box(bg, Rect2(Vector2.ZERO, size))
		var w := size.x * clampf(money / full, 0.0, 1.0)
		if w > 1.0:
			var fill := bg.duplicate()
			fill.bg_color = Palette.LEAF if money >= target else Palette.TURMERIC
			draw_style_box(fill, Rect2(Vector2.ZERO, Vector2(maxf(w, 16.0), size.y)))
		for k in [1.0, 1.3, 1.6]:
			var x: float = size.x * (k / 1.6)
			draw_rect(Rect2(Vector2(x - 1.5, -3), Vector2(3, size.y + 6)), Palette.INK)


## Round challenge stamp: green with a drawn tick when done, dashed ring when not.
class Stamp extends Control:
	var done := false

	func _init(size_px := 24, is_done := false) -> void:
		custom_minimum_size = Vector2(size_px, size_px)
		done = is_done
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.42
		if done:
			draw_circle(c, r, Palette.LEAF)
			draw_arc(c, r, 0, TAU, 24, Palette.INK, 2.0, true)
			var pts := PackedVector2Array([c + Vector2(-r * 0.5, 0), c + Vector2(-r * 0.1, r * 0.4), c + Vector2(r * 0.55, -r * 0.4)])
			draw_polyline(pts, Palette.CREAM, maxf(2.0, size.x * 0.11), true)
		else:
			for i in 12:
				var a := TAU * i / 12.0
				draw_arc(c, r, a, a + TAU / 24.0, 3, Color(Palette.INK, 0.45), 2.0, true)


## "Ngày 3 · Thứ Tư   Ví 250.000đ" chip for screens outside a shift (the room's world).
static func world_chip(suffix := "") -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Palette.box(Palette.CREAM, Palette.INK, 14))
	chip.add_child(world_row(suffix))
	return chip


## The chip's text without its own frame, for panels that already have one (hub HUD).
static func world_row(suffix := "") -> HBoxContainer:
	var w: Dictionary = Game.world_view()
	var day := int(w.get("day", 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.add_child(Palette.label("Ngày %d · %s%s" % [day, Balance.weekday(day), suffix], 19, Palette.INK, true))
	h.add_child(Palette.label("Ví %s" % Balance.format_money(int(w.get("wallet", 0))), 19, Palette.LEAF, true))
	return h



## Quest-style diamond marker for the objective tracker.
class Diamond extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(18, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(9, 12)
		var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(7, 0), c + Vector2(0, 8), c + Vector2(-7, 0)])
		draw_colored_polygon(pts, Palette.TURMERIC)
		pts.append(pts[0])
		draw_polyline(pts, Palette.CREAM, 1.5, true)
