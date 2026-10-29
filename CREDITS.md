# Credits và giấy phép

## Của nhóm

| Thành phần | Ghi chú |
|---|---|
| Toàn bộ code GDScript trong `game/` | |
| Mô hình 3D | Dựng bằng code từ khối cơ bản của Godot (`BoxMesh`, `CylinderMesh`, `SphereMesh`) |
| Minh hoạ menu, biểu tượng HUD, icon game (`game/icon.svg`) | Vẽ bằng code / SVG viết tay |
| Nhạc và hiệu ứng âm thanh (`game/assets/audio/*.wav`) | Tổng hợp bằng `game/tools/gen_audio.py` (sóng sin, nhiễu, thuật toán Karplus-Strong). Không dùng sample ngoài |

## Bên ngoài

| Thành phần | Tác giả | Giấy phép | Vị trí |
|---|---|---|---|
| Godot Engine 4.7.2 | Juan Linietsky, Ariel Manzur và cộng đồng Godot | MIT | engine, export templates |
| Jolt Physics (tích hợp trong Godot) | Jorrit Rouwe | MIT | engine |
| Font **Baloo 2** | The Baloo 2 Project Authors (Ek Type), github.com/EkType/Baloo2 | SIL Open Font License 1.1 | `game/assets/fonts/Baloo2.ttf`, giấy phép `OFL-Baloo2.txt` |
| Font **Nunito** | The Nunito Project Authors, github.com/googlefonts/nunito | SIL Open Font License 1.1 | `game/assets/fonts/Nunito.ttf`, giấy phép `OFL-Nunito.txt` |

Font tải từ kho [google/fonts](https://github.com/google/fonts) (thư mục `ofl/baloo2`, `ofl/nunito`).

## Công cụ hỗ trợ thiết kế (không nằm trong bản build)

| Công cụ | Giấy phép | Dùng để |
|---|---|---|
| [ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | MIT | Sinh design system ban đầu (phong cách, gợi ý font, checklist) |
| [Impeccable](https://github.com/pbakaus/impeccable) | Apache 2.0 | Tiêu chí kiểm tra chất lượng UI (craft floor) |

Việc dùng công cụ AI được khai báo ở [AI_USAGE.md](AI_USAGE.md).
