# Hệ thống thiết kế UI

Nguồn gốc: design system sinh bằng **ui-ux-pro-max** (`search.py "casual co-op party game Vietnamese street food market warm playful" --design-system`), sau đó điều chỉnh theo bối cảnh và kiểm theo các mục của **Impeccable** (`craft-floor`: tương phản, độ sâu, khoảng cách, trạng thái, không dùng emoji làm icon). Token nằm trong `game/ui/palette.gd`; mọi màn hình dùng chung một `Theme` dựng từ đó.

## Những gì giữ và đổi so với gợi ý

| Gợi ý của ui-ux-pro-max | Quyết định | Lý do |
|---|---|---|
| Phong cách Claymorphism: viền 3–4 px, bo 16–24 px, bóng mềm hai lớp, "chunky, playful" | **Giữ**: viền 3 px INK, bo 18 px, bóng lệch (0, 5) blur 6 | Hợp party game, đọc rõ trên nền 3D bận rộn |
| Màu hồng #EC4899 / tím #8B5CF6 | **Đổi** sang nghệ / đất nung / lá | Không gắn với bối cảnh; Impeccable: "the brief wins" |
| Font Fredoka + Nunito | **Đổi** Fredoka → Baloo 2; giữ Nunito | Fredoka không có dấu tiếng Việt |
| "No emojis as icons" | **Giữ**: icon món hàng và sao vẽ bằng `_draw()` | Đồng nhất nét, không phụ thuộc font hệ điều hành |
| Focus states visible | **Giữ**: viền focus đất nung 4 px cho mọi nút và thanh trượt; điều khiển được hoàn toàn bằng bàn phím / tay cầm | Game chơi bằng tay cầm cần focus rõ |
| Tránh "low energy, muted colors" | **Giữ** | |

## Token

### Màu

| Token | Hex | Vai trò | Tương phản với INK / CREAM |
|---|---|---|---|
| INK | `#2b1d14` | Chữ chính, viền | — |
| INK_SOFT | `#5a4232` | Chữ phụ | 8,5 : 1 trên CREAM |
| CREAM | `#fff4e0` | Nền panel | 15,0 : 1 với INK |
| PAPER | `#f7e3c3` | Nền phụ | |
| TURMERIC | `#f2a541` | Nút chính, cảnh báo vừa | 7,9 : 1 với INK |
| TURMERIC_LIGHT | `#f7c072` | Hover | |
| TERRACOTTA | `#c8553d` | Focus, nhấn | |
| TERRACOTTA_DARK | `#9e3d29` | Tiêu đề phụ trên CREAM | 6,1 : 1 trên CREAM |
| LEAF / LEAF_LIGHT | `#4e8a4a` / `#8cc084` | An toàn, tiền về | |
| DANGER | `#b23a2b` | Ngưỡng đổ, hết giờ | 5,5 : 1 trên CREAM |
| NIGHT | `#1f2a44` | Màn đêm | |
| LANTERN | `#ffb347` | Đèn lồng | |
| Người chơi 1–4 | `#e76f51` `#2a9d8f` `#e9c46a` `#8e6cc0` | Màu áo, chip trong sảnh | |

Trạng thái không chỉ dựa vào màu: thanh lắc có vạch ngưỡng, đồng hồ đổi màu *và* có tiếng tick, thanh kiên nhẫn đổi màu *và* ngắn dần.

### Chữ

| Vai trò | Font | Cỡ (px ở 1280×720) |
|---|---|---|
| Tiêu đề game | Baloo 2, wght 800 | 120 |
| Tiêu đề màn hình | Baloo 2, wght 800 | 52–64 |
| Đồng hồ HUD | Baloo 2, wght 800 | 40 |
| Nút | Nunito, wght 800 | 20–22 |
| Nội dung | Nunito, wght 600 | 16–20 |
| Chữ nổi 3D | Nunito, wght 800, viền 12 px | 40–56 |

### Khoảng cách và hình dạng

| Token | Giá trị |
|---|---|
| SPACE_S / M / L | 8 / 16 / 28 px |
| RADIUS | 18 px |
| BORDER | 3 px |
| Bóng | INK 32%, lệch (0, 5), blur 6; nút đang bấm: lệch (0, 1) |

## Trạng thái thành phần

| Thành phần | Bình thường | Hover | Bấm | Focus | Vô hiệu |
|---|---|---|---|---|---|
| Nút chính | Nền nghệ | Nghệ nhạt | Nghệ đậm, bóng gần | Viền đất nung 4 px ngoài | Nền be, chữ 45% |
| Nút phụ | Nền kem | Trắng | như trên | như trên | như trên |
| Ô chọn màn | Kem, dải màu theo giờ trong ngày | Trắng, viền đất nung | | | Be, chữ "Đạt ít nhất 1 sao ở màn trước để mở." |
| Ô nhập | Trắng, viền INK | | | Viền đất nung 4 px, con trỏ đất nung | |

## Chuyển động

Một chuyển động chính có chủ đích ở menu: người bán đi qua phố với hai thúng lắc theo đúng mô hình con lắc trong game (`ui/backdrop.gd`). Còn lại: sao bật lần lượt ở màn hình kết quả (ease-out back 0,25 s), màn hình kết quả mờ dần vào (expo out 0,35 s), chữ nổi 3D bật lên rồi bay lên (1,1 s).
