extends Node
## Design tokens and the shared UI Theme. See docs/DESIGN.md for the rationale.

const INK := Color("2b1d14")
const INK_SOFT := Color("5a4232")
const CREAM := Color("fff4e0")
const PAPER := Color("f7e3c3")
const TERRACOTTA := Color("c8553d")
const TERRACOTTA_DARK := Color("9e3d29")
const TURMERIC := Color("f2a541")
const TURMERIC_LIGHT := Color("f7c072")
const LEAF := Color("4e8a4a")
const LEAF_LIGHT := Color("8cc084")
const DANGER := Color("b23a2b")
const NIGHT := Color("1f2a44")
const LANTERN := Color("ffb347")

const PLAYER_COLORS := [Color("e76f51"), Color("2a9d8f"), Color("e9c46a"), Color("8e6cc0")]

const RADIUS := 18
const BORDER := 3
const SPACE_S := 8
const SPACE_M := 16
const SPACE_L := 28

var heading_font: FontVariation
var body_font: FontVariation
var body_bold: FontVariation
var theme: Theme


func _ready() -> void:
	var baloo: FontFile = load("res://assets/fonts/Baloo2.ttf")
	var nunito: FontFile = load("res://assets/fonts/Nunito.ttf")
	heading_font = FontVariation.new()
	heading_font.base_font = baloo
	heading_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	body_font = FontVariation.new()
	body_font.base_font = nunito
	body_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	body_bold = FontVariation.new()
	body_bold.base_font = nunito
	body_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	theme = _build_theme()


func box(bg: Color, border: Color = INK, radius: int = RADIUS, border_w: int = BORDER, shadow := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	sb.content_margin_left = SPACE_M + 4
	sb.content_margin_right = SPACE_M + 4
	sb.content_margin_top = SPACE_S + 2
	sb.content_margin_bottom = SPACE_S + 4
	if shadow:
		sb.shadow_color = Color(INK, 0.32)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 5)
	sb.anti_aliasing = true
	return sb


func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 20

	t.set_color("font_color", "Label", INK)
	t.set_font("font", "Label", body_font)

	# Buttons: chunky turmeric pills, darker pressed state, terracotta focus ring.
	t.set_stylebox("normal", "Button", box(TURMERIC))
	t.set_stylebox("hover", "Button", box(TURMERIC_LIGHT))
	var pressed := box(Color("d98a2b"))
	pressed.shadow_offset = Vector2(0, 1)
	pressed.shadow_size = 2
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", box(Color("e6d3b3"), Color(INK, 0.35), RADIUS, BORDER, false))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = TERRACOTTA
	focus.set_border_width_all(4)
	focus.set_corner_radius_all(RADIUS + 4)
	focus.expand_margin_left = 5
	focus.expand_margin_right = 5
	focus.expand_margin_top = 5
	focus.expand_margin_bottom = 5
	t.set_stylebox("focus", "Button", focus)
	t.set_font("font", "Button", body_bold)
	t.set_font_size("font_size", "Button", 22)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.45))

	t.set_stylebox("panel", "PanelContainer", box(CREAM))
	t.set_stylebox("panel", "Panel", box(CREAM))

	var field := box(Color.WHITE, INK, 12, BORDER, false)
	t.set_stylebox("normal", "LineEdit", field)
	var field_focus := box(Color.WHITE, TERRACOTTA, 12, 4, false)
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", TERRACOTTA)
	t.set_color("selection_color", "LineEdit", Color(TURMERIC, 0.55))
	t.set_color("font_placeholder_color", "LineEdit", Color(INK_SOFT, 0.85))

	var track := StyleBoxFlat.new()
	track.bg_color = Color(INK, 0.15)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	var fill := track.duplicate()
	fill.bg_color = TERRACOTTA
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot_texture(22, INK, TURMERIC))
	t.set_icon("grabber_highlight", "HSlider", _dot_texture(24, INK, TURMERIC_LIGHT))
	var slider_focus := focus.duplicate()
	slider_focus.set_corner_radius_all(10)
	t.set_stylebox("focus", "HSlider", slider_focus)

	t.set_stylebox("panel", "TooltipPanel", box(INK, INK, 8, 0, false))
	t.set_color("font_color", "TooltipLabel", CREAM)
	return t


func _dot_texture(size: int, ring: Color, fill: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			if d <= r - 0.5:
				img.set_pixel(x, y, fill if d < r - 3.5 else ring)
			elif d <= r:
				img.set_pixel(x, y, Color(ring, r - d + 0.5))
	return ImageTexture.create_from_image(img)


## Heading label in the display face.
func heading(text: String, size: int = 48, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", heading_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func label(text: String, size: int = 20, color: Color = INK, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", body_bold if bold else body_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
