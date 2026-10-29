# Credits và giấy phép

## Của nhóm

| Thành phần | Ghi chú |
|---|---|
| Toàn bộ code GDScript trong `game/` | |
| Bố cục màn chơi, ghép asset, nón lá, đòn gánh, mái bạt, quầy chợ | Dựng bằng code (`world/*.gd`) |
| Biến thể màu nhà phố (`colormap_*.png`) | Tô lại từ texture Kenney bằng `game/tools/recolor_buildings.py` |
| Texture gạch vỉa hè (`assets/textures/`) | Tạo bằng `game/tools/gen_textures.py` |
| Biểu tượng HUD, icon game (`game/icon.svg`) | Vẽ bằng code / SVG viết tay |
| Nhạc và hiệu ứng âm thanh (`game/assets/audio/*.wav`) | Tổng hợp bằng `game/tools/gen_audio.py` (sóng sin, nhiễu, thuật toán Karplus-Strong). Không dùng sample ngoài |

## Bên ngoài

| Thành phần | Tác giả | Giấy phép | Vị trí |
|---|---|---|---|
| Godot Engine 4.7.2 | Juan Linietsky, Ariel Manzur và cộng đồng Godot | MIT | engine, export templates |
| Jolt Physics (tích hợp trong Godot) | Jorrit Rouwe | MIT | engine |
| Kenney: City Kit (Commercial), City Kit (Roads), Nature Kit, Food Kit, Furniture Kit, Mini Characters, Mini Market, Holiday Kit, Car Kit | Kenney (kenney.nl) | CC0 1.0 | `game/assets/kenney/<pack>/`, kèm `License.txt` từng gói |
| "Bike" (`scooter_blue.glb`) | MiniPoly, qua Poly Pizza (poly.pizza/m/DN6DCPopeH) | CC BY 3.0 | `game/assets/polypizza/` |
| "Scooter" (`scooter_purple.glb`) | MiniPoly, qua Poly Pizza (poly.pizza/m/3vLV1QtLFP) | CC BY 3.0 | `game/assets/polypizza/` |
| Font **Baloo 2** | The Baloo 2 Project Authors (Ek Type), github.com/EkType/Baloo2 | SIL Open Font License 1.1 | `game/assets/fonts/Baloo2.ttf`, giấy phép `OFL-Baloo2.txt` |
| Font **Nunito** | The Nunito Project Authors, github.com/googlefonts/nunito | SIL Open Font License 1.1 | `game/assets/fonts/Nunito.ttf`, giấy phép `OFL-Nunito.txt` |

Kenney không bắt buộc ghi công (CC0) nhưng nhóm vẫn ghi. Hai mô hình xe máy dùng CC BY 3.0 nên **bắt buộc** ghi tên tác giả như trên. Font tải từ kho [google/fonts](https://github.com/google/fonts) (thư mục `ofl/baloo2`, `ofl/nunito`).

## Công cụ hỗ trợ thiết kế (không nằm trong bản build)

| Công cụ | Giấy phép | Dùng để |
|---|---|---|
| [ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | MIT | Sinh design system ban đầu (phong cách, gợi ý font, checklist) |
| [Impeccable](https://github.com/pbakaus/impeccable) | Apache 2.0 | Tiêu chí kiểm tra chất lượng UI (craft floor) |

Việc dùng công cụ AI được khai báo ở [AI_USAGE.md](AI_USAGE.md).
