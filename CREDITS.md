# Credits và giấy phép

## Của nhóm

| Thành phần | Ghi chú |
|---|---|
| Toàn bộ code GDScript trong `game/` | |
| Bố cục màn chơi, ghép asset, nón lá, đòn gánh, mái bạt, quầy chợ | Dựng bằng code (`world/*.gd`) |
| Biến thể màu nhà phố (`colormap_*.png`) | Tô lại từ texture Kenney bằng `game/tools/recolor_buildings.py` |
| Texture gạch vỉa hè (`assets/textures/`) | Tạo bằng `game/tools/gen_textures.py` |
| Biểu tượng HUD, icon game (`game/icon.svg`) | Vẽ bằng code / SVG viết tay |

## Bên ngoài

| Thành phần | Tác giả | Giấy phép | Vị trí |
|---|---|---|---|
| Godot Engine 4.7.2 | Juan Linietsky, Ariel Manzur và cộng đồng Godot | MIT | engine, export templates |
| Jolt Physics (tích hợp trong Godot) | Jorrit Rouwe | MIT | engine |
| Kenney: City Kit (Commercial), City Kit (Roads), Nature Kit, Food Kit, Furniture Kit, Mini Characters, Mini Market, Holiday Kit, Car Kit | Kenney (kenney.nl) | CC0 1.0 | `game/assets/kenney/<pack>/`, kèm `License.txt` từng gói |
| "Bike" (`scooter_blue.glb`) | MiniPoly, qua Poly Pizza (poly.pizza/m/DN6DCPopeH) | CC BY 3.0 | `game/assets/polypizza/` |
| "Scooter" (`scooter_purple.glb`) | MiniPoly, qua Poly Pizza (poly.pizza/m/3vLV1QtLFP) | CC BY 3.0 | `game/assets/polypizza/` |
| "Shiba Inu" (`shiba.glb`, chó hẻm) | Quaternius, qua Poly Pizza (poly.pizza/m/y4wdQpg767) | CC0 1.0 | `game/assets/polypizza/` |
| Font **Baloo 2** | The Baloo 2 Project Authors (Ek Type), github.com/EkType/Baloo2 | SIL Open Font License 1.1 | `game/assets/fonts/Baloo2.ttf`, giấy phép `OFL-Baloo2.txt` |
| Font **Nunito** | The Nunito Project Authors, github.com/googlefonts/nunito | SIL Open Font License 1.1 | `game/assets/fonts/Nunito.ttf`, giấy phép `OFL-Nunito.txt` |

Kenney không bắt buộc ghi công (CC0) nhưng nhóm vẫn ghi. Hai mô hình xe máy dùng CC BY 3.0 nên **bắt buộc** ghi tên tác giả như trên. Font tải từ kho [google/fonts](https://github.com/google/fonts) (thư mục `ofl/baloo2`, `ofl/nunito`).

## Âm thanh và nhạc

Toàn bộ là bản thu thật hoặc nhạc do người soạn, tải bằng `game/tools/fetch_audio.py` (script cắt đoạn và chuẩn hoá âm lượng bằng ffmpeg, không chỉnh nội dung). Gói Kenney và các gói "CC0 SFX" được tải qua bản sao [cc0-sounds.netlify.app](https://cc0-sounds.netlify.app) vì trang Kenney chặn tải tự động; trang gốc ghi trong cột Nguồn.

| Tệp | Nguồn | Tác giả | Giấy phép |
|---|---|---|---|
| `ui_click.ogg` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | Kenney | CC0 1.0 |
| `pickup.ogg` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | Kenney | CC0 1.0 |
| `deliver.ogg` | [Purchasing Sound Effect](https://opengameart.org/content/purchasing-sound-effect) | spring-spring | CC0 1.0 |
| `spill.ogg` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Kenney | CC0 1.0 |
| `honk.ogg` | [Car Horn](https://commons.wikimedia.org/wiki/File:Car_Horn.wav) | Jan Ruttner (15HPanska) | CC0 1.0 |
| `whistle.ogg` | [Referee whistle blow](https://commons.wikimedia.org/wiki/File:218318_splicesound_referee-whistle-blow-gymnasium.wav) | SpliceSound | CC0 1.0 |
| `caught.ogg` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | Kenney | CC0 1.0 |
| `bonk.ogg` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Kenney | CC0 1.0 |
| `tick.ogg` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | Kenney | CC0 1.0 |
| `order.ogg` | [Bell dings/chimes](https://opengameart.org/content/bell-dingschimes) | pwl | CC0 1.0 |
| `tray_drop.ogg` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Kenney | CC0 1.0 |
| `hide.ogg` | [RPG Audio](https://kenney.nl/assets/rpg-audio) | Kenney | CC0 1.0 |
| `win.ogg` | [Music Jingles](https://kenney.nl/assets/music-jingles) | Kenney | CC0 1.0 |
| `lose.ogg` | [Music Jingles](https://kenney.nl/assets/music-jingles) | Kenney | CC0 1.0 |
| `bark.ogg` | [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) | rubberduck | CC0 1.0 |
| `sizzle.ogg` | [Frying fries going in and out of oil](https://commons.wikimedia.org/wiki/File:Frying_fries_going_in_and_out_of_oil.ogg) | ezwa | Public domain |
| `thunder.ogg` | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) | rubberduck | CC0 1.0 |
| `signal.ogg` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | Kenney | CC0 1.0 |
| `golden.ogg` | [Music Jingles](https://kenney.nl/assets/music-jingles) | Kenney | CC0 1.0 |
| `coins.ogg` | [RPG Audio](https://kenney.nl/assets/rpg-audio) | Kenney | CC0 1.0 |
| `call_bell.ogg` | [Ghanta, leather mallet](https://commons.wikimedia.org/wiki/File:274316_the-very-real-horst_ghanta-leather-mallet-2015-05-16.wav) | the_very_Real_Horst | CC0 1.0 |
| `amb_rain.ogg` | [AMB Rain Loop 1](https://opengameart.org/content/amb-rain-loop-1) | Kresiek the Furry | CC0 1.0 |
| `music_menu.ogg` | [Good morning, Saturday](https://opengameart.org/content/good-morning-saturday) | Haruta | CC0 1.0 |
| `music_day.ogg` | [School day (Sun)](https://opengameart.org/content/school-day-rain-sun-loop) | Kiluaboy | CC0 1.0 |
| `music_rain.ogg` | [School day (Rain)](https://opengameart.org/content/school-day-rain-sun-loop) | Kiluaboy | CC0 1.0 |
| `music_night.ogg` | [Asianoriental1](https://opengameart.org/content/asianoriental1) | Tozan | CC0 1.0 |

## Công cụ hỗ trợ thiết kế (không nằm trong bản build)

| Công cụ | Giấy phép | Dùng để |
|---|---|---|
| [ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | MIT | Sinh design system ban đầu (phong cách, gợi ý font, checklist) |
| [Impeccable](https://github.com/pbakaus/impeccable) | Apache 2.0 | Tiêu chí kiểm tra chất lượng UI (craft floor) |

Việc dùng công cụ AI được khai báo ở [AI_USAGE.md](AI_USAGE.md).
