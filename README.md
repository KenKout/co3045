# GÁNH!

Game co-op về người bán hàng rong ở Sài Gòn. Gánh hàng qua chợ, phố và chợ đêm để giao đơn trước khi hết ca. Hai thúng hàng đung đưa theo mô hình con lắc: tăng tốc, phanh hay rẽ gắt quá thì hàng văng ra.

Bài tập lớn CO3045 (Lập trình Game) · Godot 4.7 · chơi 1 người offline hoặc 2–4 người qua mạng LAN.

![Phố Cổ](docs/images/pho-co.png)

## Chạy game

### Từ bản build (khuyến nghị)

| Nền tảng | Cách chạy |
|---|---|
| Windows 10/11 x64 | Giải nén `Ganh-windows-x86_64.zip`, chạy `Ganh.exe` |
| Linux x86_64 | Giải nén `Ganh-linux-x86_64.zip`, `chmod +x Ganh.x86_64 && ./Ganh.x86_64` |
| Web (chỉ chơi đơn) | Giải nén `Ganh-web.zip`, phục vụ thư mục bằng web server, ví dụ `python3 -m http.server 8080`, rồi mở `http://localhost:8080` |

Yêu cầu: GPU hỗ trợ Vulkan (đẹp nhất) hoặc OpenGL 3.3 (tự chuyển), hoặc WebGL 2 cho bản Web. Không cần cài thêm gì. Muốn ép chạy OpenGL: `Ganh.exe --rendering-driver opengl3`.

Bản build được tạo bằng `bash game/tools/export.sh` và nằm trong thư mục `build/` (không commit vào git; đính kèm file zip khi nộp hoặc lên GitHub Releases).

### Từ mã nguồn

1. Cài [Godot 4.7.2](https://godotengine.org/download) (bản thường, không phải .NET).
2. Mở Godot → Import → chọn `game/project.godot`.
3. Bấm F5.

Hoặc từ dòng lệnh: `godot --path game`.

## Chơi qua mạng LAN

1. Mọi máy cùng một mạng Wi-Fi hoặc LAN.
2. Máy chủ phòng: **Chơi cùng bạn → Mở phòng**. Màn hình hiện địa chỉ IP (ví dụ `192.168.1.23`).
3. Máy khác: **Chơi cùng bạn**, nhập IP đó, **Vào phòng**.
4. Chủ phòng chọn khu bán. Mâm cỗ ở Chợ Đêm cần ít nhất 2 người.

Nếu không vào được: cho phép Godot/Ganh qua tường lửa, cổng **UDP 7777**. Mạng trường đôi khi chặn kết nối giữa các máy; khi đó dùng hotspot điện thoại.

Thử trên một máy: chạy hai cửa sổ game, một cửa sổ mở phòng, cửa sổ kia vào `127.0.0.1`.

## Điều khiển

| Hành động | Bàn phím | Tay cầm |
|---|---|---|
| Đi | W A S D / mũi tên | Cần trái |
| Chạy | giữ Shift | RB |
| Giữ thăng bằng | giữ Space | B |
| Lấy / giao / khiêng mâm | E hoặc Enter | A |
| Tạm dừng | Esc hoặc P | Start |

## Tài liệu

| Tài liệu | Nội dung |
|---|---|
| [docs/GDD.md](docs/GDD.md) | Game Design Document (Assignment 01, mốc nghiệm thu A02) |
| [docs/CHANGELOG.md](docs/CHANGELOG.md) | Mọi thay đổi thiết kế kèm lý do |
| [docs/DESIGN.md](docs/DESIGN.md) | Hệ thống thiết kế UI (token, chữ, trạng thái) |
| [docs/PLAYTEST.md](docs/PLAYTEST.md) | Kết quả kiểm thử tự động và biểu mẫu playtest người thật |
| [CREDITS.md](CREDITS.md) | Credits và giấy phép |
| [AI_USAGE.md](AI_USAGE.md) | Khai báo dùng công cụ AI |
| [AGENTS.md](AGENTS.md) | Hướng dẫn làm việc với code: lệnh, kiến trúc, quy ước, lỗi hay gặp |

## Cấu trúc mã nguồn

```
game/
  project.godot
  autoload/   game.gd (luồng màn hình), net.gd (ENet), audio.gd. Hai autoload còn lại: core/save.gd, ui/palette.gd
  core/       logic thuần, test được: pendulum, carrier, locomotion, balance, levels, perks, state_machine, grid_nav, save
  world/      node trong cảnh: level, shift, hazards, player, stall, customer, motorbike, patrol, tray, map_builder, bot
  ui/         palette (token + Theme), main_menu, lobby, level_select, level_cards, shop, hud, pause_menu, result, widgets
  scenes/     main.tscn (gốc: World, lớp màn hình, lớp fade)
  assets/     fonts (OFL), audio (tổng hợp)
  tests/      run_all.sh, run_tests.gd, tray_test, patrol_test, balance_sim.gd
  tools/      gen_audio.py, gen_textures.py, recolor_buildings.py, export.sh, gallery (xem asset)
  assets/kenney, assets/polypizza   mô hình 3D bên ngoài (xem CREDITS.md)
```

Toàn bộ số cân bằng nằm trong `game/core/balance.gd`; bản đồ và cấu hình màn trong `game/core/levels.gd`.

## Kiểm thử

```bash
bash game/tests/run_all.sh
```

Chạy unit test, test tích hợp mâm cỗ và dân phòng, bảng mô phỏng cân bằng, một ca chơi đơn có bot và một phiên LAN 3 tiến trình trên 127.0.0.1. Cần `godot` 4.7.2 trên PATH (hoặc biến `GODOT`).

Tham số dòng lệnh dùng cho kiểm thử (đặt sau `--`): `--solo=<màn>`, `--host=<số người>`, `--join=<ip>`, `--bot`, `--quit-after=<giây>`, `--shot=<file.png>`, `--shot-at=<giây>`, `--press=<action>@<giây>`, `--time=<giây>`, `--unlock-all` (mở mọi màn để demo: `Ganh.exe -- --unlock-all`), `--max-upgrades` (chơi với mọi nâng cấp).

## Âm thanh

Toàn bộ âm thanh được tạo bằng `python3 game/tools/gen_audio.py` (cần numpy). Chạy lại script sẽ ghi đè `game/assets/audio/*.wav`.

## Giới hạn đã biết

- Bản Web không có chơi mạng (trình duyệt không hỗ trợ UDP/ENet).
- Chỉ chơi qua LAN; chưa có relay qua Internet.
- Chưa đo FPS trên GPU thật (xem docs/PLAYTEST.md).

## Công cụ thiết kế UI cho agent

Repo dùng hai skill [ui-ux-pro-max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) và [Impeccable](https://github.com/pbakaus/impeccable) khi làm UI. Chúng được cài cục bộ vào `.opencode/` (không commit). Cài lại:

```bash
npx ui-ux-pro-max-cli init --ai opencode
npx impeccable install --providers=opencode --scope=project
```
