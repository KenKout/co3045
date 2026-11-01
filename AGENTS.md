# AGENTS.md

Hướng dẫn cho agent lập trình (và người mới) làm việc trên repo này. Đọc README.md để biết game là gì; file này chỉ nói cách làm việc với code.

## Dự án

- **GÁNH!**: game co-op Godot 4.7.2 (GDScript), bài tập lớn CO3045.
- `docs/GDD.md` là mốc nghiệm thu A02. **Mọi thay đổi thiết kế** (luật chơi, số cân bằng, nội dung màn, phạm vi MVP) phải thêm một dòng vào `docs/CHANGELOG.md` kèm lý do. Thiếu dòng này thì bị trừ điểm (rubric 2.1).
- Mọi số cân bằng nằm ở `game/core/balance.gd`; bản đồ và cấu hình màn ở `game/core/levels.gd`. Khi đổi số thì cập nhật bảng tương ứng trong GDD mục 3 và 4.

## Lệnh

Chạy từ thư mục gốc của repo. Cần `godot` 4.7.2 trên PATH (hoặc biến `GODOT`).

| Việc | Lệnh |
|---|---|
| Import asset (sau khi thêm file) | `godot --headless --path game --import` |
| Chạy game | `godot --path game` |
| Toàn bộ test | `bash game/tests/run_all.sh` (phải in `ALL CHECKS PASSED`) |
| Bảng mô phỏng độ lắc | `godot --headless --path game -s res://tests/balance_sim.gd` |
| Build Windows/Linux/Web + zip | `bash game/tools/export.sh` (ra `build/`, không commit) |
| Tải lại âm thanh (CC0, cần ffmpeg) | `python3 game/tools/fetch_audio.py` |
| Sinh lại texture / màu nhà | `python3 game/tools/gen_textures.py`, `recolor_buildings.py` |

Tham số tự động hoá (đặt sau `--`): `--solo=<màn>`, `--host=<n>`, `--join=<ip>`, `--bot`, `--quit-after=<s>`, `--shot=<png>`, `--shot-at=<s>`, `--press=<action>@<s>`, `--time=<s>`, `--unlock-all`, `--max-upgrades`, `--hub`, `--save=<file>`, `--screen=levels|shop|profile|board|lobby|lobby-host|howto|cau`, `--profile-tab=<0-2>`, `--weather=sun|hot|rain`, `--event=golden|vip|shower`, `--no-events`, `--festival=tet|trung_thu|none`, `--zoom=<k>`, `--debug`, `--botlog`. Xem `game/scenes/main.gd`.

Chụp màn hình khi không có màn hình thật:

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --resolution 1280x720 -- --solo=2 --bot --shot=/tmp/a.png --shot-at=10 --quit-after=10.5
```

Thêm `--rendering-driver opengl3 --rendering-method gl_compatibility` để xem bản OpenGL/Web.

## Kiến trúc

- `core/`: logic thuần, không phụ thuộc cảnh, có unit test (`SwingPendulum`, `Carrier`, `Locomotion`, `Balance`, `Levels`, `Perks`, `Profile`, `StateMachine`, `GridNav`, `Save`).
- `autoload/`: `Game` (luồng màn hình), `Net` (ENet), `Audio`. Hai autoload còn lại là `Save` (`core/save.gd`) và `Palette` (`ui/palette.gd`).
- `world/`: node trong cảnh. `Level` sở hữu `Shift` (đồng hồ, tiền, đơn) và `Hazards` (xe máy, dân phòng, mâm cỗ). `Hub` là Xóm trọ giữa các ca; nó có cùng giao diện nhỏ mà `Player` cần từ level (`perks`, `accepting_input()`, `on_local_spill()`, `local_player()`). Hình học tĩnh dựng bởi `MapBuilder` rồi gộp mesh bằng `StaticBatcher`.
- `ui/`: mọi màn hình dựng bằng code từ token trong `Palette`; không có file `.tscn` cho UI.

**Thế giới và hồ sơ:** `Save.world()` (ngày, pha sáng/tối, ví, nâng cấp, thử thách) và sao thuộc chủ phòng; UI đọc qua `Game.world_view()` (máy khách nhận bản host gửi). `Save.profile()` là của riêng mỗi máy. Test tự động phải chạy với `--save=<file tạm>`.

**Quy tắc mạng:** host (peer 1) quyết định đồng hồ, tiền, đơn, inventory, AI và mâm cỗ. Mỗi máy tự mô phỏng di chuyển và độ lắc thúng của nhân vật mình. Hành động của người chơi đi qua RPC `_req_*` tới host, host kiểm tra rồi phát lại. Chơi đơn dùng `OfflineMultiplayerPeer` nên đi cùng đường code; đừng viết nhánh riêng cho chơi đơn.

Phím mới: thêm vào `Game._register_inputs` **và** `ui/controls.gd` (bảng phím tắt trong menu tạm dừng).

## Quy ước code

- Tab, static typing. Ghi chú `##` ở đầu file nói file đó làm gì.
- **Lỗi hay gặp:** `var x := <biểu thức trả về Variant>` (truy cập Dictionary/Array, `level.<thuộc tính>` khi `level` khai báo là `Node`) làm hỏng parse cả project. Viết `var x: float = ...`. Sau mỗi lần sửa, chạy một lệnh headless và grep `SCRIPT ERROR`.
- Script chạy bằng `-s` (`extends SceneTree`) **không thấy autoload** (`Net`, `Palette`...). Test cần autoload thì dùng `extends Node` cùng một `.tscn` nhỏ (xem `tests/tray_test.tscn`).
- Node 3D tạo bằng code: dùng `Models.fitted(pack, model, size_m)` để có kích thước theo mét, `Mat.*` cho khối cơ bản. Model nào sẽ được gộp thì thêm dưới node staging của `MapBuilder`; vật thể động (người, xe, sạp) thì không gộp.
- Nhân vật Kenney mặc định quay mặt về +Z; trục tiến của game là −Z (`CharacterModel` đã xoay sẵn).
- Va chạm lớp: 1 thế giới, 2 người chơi, 4 mảnh hàng đổ. Tia nhìn của dân phòng chỉ va lớp 1, nên vật gì che tầm nhìn phải có collider đủ cao.

## Asset và giấy phép

- Ưu tiên asset thật (bản thu, mô hình có sẵn) hơn asset tự sinh bằng code. Âm thanh mới: thêm vào `SOUNDS` trong `tools/fetch_audio.py` kèm tác giả và trang nguồn, rồi chép bảng `assets/audio/SOURCES.md` vào CREDITS.
- Chỉ dùng asset CC0 hoặc có giấy phép cho phép dùng lại. Mỗi asset mới phải thêm vào `CREDITS.md` (tác giả, nguồn, giấy phép, đường dẫn). Xe máy là CC BY 3.0, bắt buộc ghi công.
- Asset Kenney nằm ở `game/assets/kenney/<pack>/` cùng `License.txt` và `Textures/colormap.png` (các model dùng chung texture này qua đường dẫn tương đối).
- Việc dùng AI phải ghi vào `AI_USAGE.md`.

## Trước khi commit

1. `bash game/tests/run_all.sh` đạt.
2. Nếu đổi hình: chụp lại ảnh liên quan trong `docs/images/`.
3. Nếu đổi thiết kế hoặc số: cập nhật GDD và CHANGELOG.
4. Commit nhỏ, message dạng `feat:`, `fix:`, `docs:`, `test:`, `art:`, `perf:`.
