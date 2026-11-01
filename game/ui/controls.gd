class_name Controls
extends RefCounted
## Single list of in-shift controls, shown in the pause menu's shortcut table.
## Keep in sync with Game._register_inputs.

## [what it does, keyboard keys, gamepad button, note]
const ROWS := [
	["Di chuyển", ["W", "A", "S", "D"], "Cần trái", "hoặc phím mũi tên"],
	["Chạy", ["Shift"], "RB", "thúng lắc mạnh hơn"],
	["Giữ thăng bằng", ["Space"], "B", "đi chậm, thúng hết lắc"],
	["Lấy vào thúng trước / giao", ["E"], "A", ""],
	["Lấy vào thúng sau", ["R"], "X", ""],
	["Chuyển một món sang thúng kia", ["Q"], "Y", "phải đứng yên"],
	["Đổi vai", ["C"], "Back", ""],
	["Rao hàng", ["F"], "LB", "khách gọi sớm, dân phòng nghe thấy"],
	["Đổi việc đang theo dõi", ["Tab"], "D-pad lên", "hoặc bấm vào bảng bên trái"],
	["Tạm dừng", ["Esc"], "Start", ""],
]


## A small key-cap: ink border, cream face, bold label.
static func keycap(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.border_color = Palette.INK
	sb.set_border_width_all(2)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 1
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Palette.label(text, 16, Palette.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.custom_minimum_size.x = 30
	return p
