# Nhật ký thay đổi thiết kế

Quy định môn học: mọi thay đổi so với GDD trong A02 phải được ghi lại kèm lý do. File này ghi cả những thay đổi so với **bản đề xuất ý tưởng ban đầu** (trao đổi trước khi viết GDD), để người chấm thấy quyết định nào được đưa ra khi nào.

Định dạng: ngày · hạng mục · trước → sau · lý do · bằng chứng.

## So với bản đề xuất ý tưởng (trước GDD 1.0)

| Ngày | Hạng mục | Trước → Sau | Lý do |
|---|---|---|---|
| 2026-10-29 | Engine | Unity 6 → **Godot 4.7** | Môi trường phát triển không có màn hình và không kích hoạt được license Unity. Godot build và chạy test hoàn toàn bằng dòng lệnh (`--headless`), giấy phép MIT. Xem bảng so sánh GDD 7.1 |
| 2026-10-29 | Mạng | Unity Relay + Lobby (Internet) → **ENet trên LAN, nhập IP** | Relay cần dịch vụ đám mây và tài khoản; LAN đủ cho demo trên lớp và test được bằng 3 tiến trình trên 127.0.0.1. Relay chuyển sang stretch |
| 2026-10-29 | UI | Unity UI Toolkit (USS) → **Godot Theme dựng bằng code** | Theo đổi engine. Token màu và chữ vẫn lấy từ design system đã sinh (DESIGN.md) |
| 2026-10-29 | Âm thanh | Nhóm tự thu tiếng rao → **tổng hợp bằng script** | Không có thiết bị thu âm. Âm thanh tổng hợp vẫn là của nhóm, không cần credit ngoài. Tiếng rao thật chuyển sang stretch |
| 2026-10-29 | Bản Web | — → **Web chỉ có chơi đơn** | ENet dùng UDP, trình duyệt không hỗ trợ. Nút chơi mạng bị ẩn trên Web |
| 2026-10-29 | Kinh tế | Có nâng cấp giữa ca → **chỉ có sao và mở màn** | Giữ MVP vừa sức; nâng cấp chuyển sang stretch (GDD 7.4) |
| 2026-10-29 | Font tiêu đề | Fredoka (gợi ý của ui-ux-pro-max) → **Baloo 2** | Fredoka không có bộ ký tự tiếng Việt; Baloo 2 có, cùng tính chất tròn, vui |
| 2026-10-29 | Bảng màu | Hồng/tím (gợi ý của ui-ux-pro-max) → **bảng màu Sài Gòn** | Gợi ý mặc định cho "casual game" không liên quan bối cảnh. Giữ phong cách claymorphism (viền dày, bo tròn, bóng mềm), đổi màu theo bối cảnh |

## Trong quá trình làm A02 (sau GDD 1.0)

| Ngày | Hạng mục | Trước → Sau | Lý do | Bằng chứng |
|---|---|---|---|---|
| 2026-10-29 | Cân bằng di chuyển | TURN_RATE 6 → 4 rad/s, ROT_COUPLING 0,35 → 0,25, DAMPING 1,3 → 1,9, RUN_ACCEL 3,5 → 4,0, thêm RUN_DECEL 6,0 | Mô phỏng cho thấy *đi bộ quay đầu* làm thúng lắc 41° (đổ cả trứng), quá phạt với thao tác cơ bản. Sau chỉnh: 32,4°. Phanh khi chạy tách riêng để chạy vẫn có rủi ro | `tests/balance_sim.gd`, bảng GDD 3.2 |
| 2026-10-29 | Góc đổ chè | 30° → 31° | Đi bộ rồi dừng đạt 28,1°; 30° để lại biên quá mỏng khi thúng lệch cân | như trên |
| 2026-10-29 | Chỉ tiêu | Hẻm Nhà 60k/4:00 → 100k/3:00; Phố Cổ 220k → 200k | Bot đi bộ kiếm 394k ở Hẻm Nhà (quá dễ) và 293–473k ở Phố Cổ có xe | chạy `--solo=N --bot` |
| 2026-10-29 | Cú đẩy xe máy | 4,5 → 3,0 m/s | Một lần bị quẹt làm đổ cả 3 món; mục tiêu là 1–2 món | log `[debug] bike hit` |
| 2026-10-29 | Lò xo mâm cỗ | K 6 → 9, D 2,5 → 4,5, damping tính theo vận tốc *tương đối* với tay | Lỗi vật lý: damping trên vận tốc tuyệt đối làm mâm tụt lại phía sau khi đi đều (lag = D·v/K), nên đi bộ cũng làm đổ mâm. Sau sửa: đi bộ cẩn thận đỉnh nghiêng 14,6°, chạy giật thì đổ | `tests/tray_test.gd` |
| 2026-10-29 | Nhà trong Chợ Đêm | Cao 2,2–3,0 m → 1,9–2,5 m, thêm bóng xuyên tường cho người bán | Người chơi bị khối nhà che khuất ở góc camera 3/4 | ảnh `docs/images/cho-dem.png` |
| 2026-10-29 | Hiệu năng | Mỗi ô nhà là một mesh → gộp mesh tĩnh theo vật liệu | 864 → 349 draw call ở Chợ Đêm | `world/static_batcher.gd` |

| 2026-10-29 | Hình ảnh | Khối cơ bản dựng bằng code → **asset Kenney (CC0) + 2 xe máy Poly Pizza (CC BY 3.0)** | Nhóm cho phép dùng asset ngoài; bản cũ trông thô. Nhân vật có hoạt cảnh đi/chạy/ngồi/vui/buồn | ảnh `docs/images/` |
| 2026-10-29 | Renderer | Compatibility (OpenGL) → **Forward+ (Vulkan)** trên PC, có SSAO, glow, bóng mềm; Web và máy không có Vulkan tự lùi về OpenGL với ánh sáng chỉnh riêng | Chất lượng hình | `world/level.gd: _build_environment` |
| 2026-10-29 | Màn chơi | Khối nhà giữa bản đồ ở Chợ Sáng, Phố Cổ, Chợ Đêm → **dãy sạp chợ có mái bạt sọc** (vẫn chặn đường và tầm nhìn như cũ, cao 2,1 m) | Nhà cao giữa bản đồ che người chơi ở góc camera 3/4; chợ hợp bối cảnh hơn. Hẻm Nhà giữ khối nhà | `tests/patrol_test.tscn` vẫn đạt |
| 2026-10-29 | Camera | Độ cao 13,5 m / lùi 9 m → **11,5 m / 10 m** | Nhìn mặt tiền nhà và nhân vật rõ hơn | |
| 2026-10-29 | Menu | Minh hoạ 2D vẽ bằng code → **cảnh chợ 3D thật, camera lia chậm** | Đồng nhất với hình trong game | `world/menu_diorama.gd` |
| 2026-10-30 | Kinh tế | Hàng miễn phí, tiền mất sau mỗi ca → **tiền vốn hàng theo giá sạp (4/6/7/35k), lãi cuối ca cộng vào ví** | Sau khi có đủ 12 sao người chơi không còn lý do chơi lại. Ví cho tiến trình dài hạn; tiền vốn làm hàng đổ thành mất tiền thật. Lãi không âm nên ca thua không lấy tiền khỏi ví | `tests/run_tests.gd: progression`; bot: lãi 85–206k/ca |
| 2026-10-30 | Tiến trình | Chỉ có sao → **6 nâng cấp mua bằng ví ở Tiệm Cô Tư** (đòn gánh, nắp thúng, dép, thúng lớn, loa, nón) | Đưa stretch "cửa hàng nâng cấp" (GDD 7.4 cũ) vào. Mỗi nâng cấp đổi đúng một tham số để người chơi cảm nhận được. Mô phỏng khi mua hết: chạy với chè được, nhưng phanh gấp khi chạy vẫn đổ chè (36,3° > 35°) | `tests/balance_sim.gd` bảng thứ hai, GDD 3.2, 3.7 |
| 2026-10-30 | Tiến trình | — → **3 thử thách phụ mỗi màn**, thưởng 40k lần đầu, chỉ tính khi thắng | Cho lý do chơi lại màn đã có 3 sao. Điều kiện "không đổ món nào" mà không cần thắng thì đứng yên cũng đạt | `tests/run_tests.gd: challenges` |
| 2026-10-30 | Lịch | — → **mỗi ca là một ngày** (Ngày N · thứ) | Nền cho thời tiết, lễ hội và khách quen ở các giai đoạn sau | |
| 2026-10-30 | Hẻm Nhà | Giá đầy đủ → **khách trả 60%** | Bot kiếm 368k ở Hẻm Nhà, nhiều hơn mọi màn khác; không muốn màn hướng dẫn là chỗ cày tiền tốt nhất. Vẫn dễ đạt 3 sao (bot ~220k / chỉ tiêu 100k) | `--solo=0 --bot` |
| 2026-10-30 | Chơi mạng | — → **cả phòng dùng thế giới của chủ phòng** (ví, nâng cấp, thử thách, ngày) | Khớp quy tắc host quyết định; tránh lệch chỉ tiêu khi người đã nâng cấp chơi với người mới. Host gửi cấp nâng cấp kèm RPC bắt đầu ca | log `[auto] shift started ... upgrades=` trên client |
| 2026-10-30 | Luồng màn hình | Menu → chọn khu → ca → kết quả → chọn tiếp → **Menu → Xóm trọ (đi lại tự do) → cổng → ca → kết quả → Xóm trọ** | Người chơi muốn cảm giác tiến trình kiểu Stardew Valley; một nơi để quay về giữa các ca, gặp bạn bè, mua đồ, xem hồ sơ. Sảnh LAN chỉ còn dùng để kết nối | `tests/hub_test.tscn`; ảnh `docs/images/hub.png` |
| 2026-10-30 | Lịch | Mỗi ca tăng một ngày, bán lại tuỳ ý → **một ca mỗi ngày; hết ca là buổi tối, ngủ trên chõng tre để sang ngày mới**. Bỏ nút "Khu tiếp theo" / "Bán lại" ở màn kết quả | Ngày phải là tài nguyên thì lịch, thời tiết và lễ hội (giai đoạn 3) mới có ý nghĩa. Ngủ chỉ mất vài giây đi bộ nên không phạt việc chơi lại. Bán lại trong ca (menu tạm dừng) vẫn giữ | như trên |
| 2026-10-30 | Hồ sơ | Chỉ có tên → **hồ sơ cá nhân: chọn nhân vật (11) và màu nón (5), thống kê cả đời, thống kê từng khu, 13 huy hiệu, danh hiệu** | Người chơi yêu cầu; cho mục tiêu dài hạn riêng từng người kể cả khi chơi trong thế giới của chủ phòng. Host đếm phần của từng người để thống kê không bị gộp chung | `tests/run_tests.gd: profile` |
| 2026-10-30 | Chơi mạng | Chỉ vào phòng từ sảnh trước ca → **vào phòng khi chủ phòng đang ở xóm thì vào thẳng xóm**; giao thức `ganh-0.2` (roster có nhân vật và nón) | Bạn bè đến sau vẫn chơi chung được mà không phải đợi menu | `run_all.sh`: host ở xóm, 2 máy vào sau, cả 3 thấy 3 người |
| 2026-10-30 | Kiểm thử | Test chạy trên file save thật → **`--save=<file>` cho mọi test tự động** | Test vòng lặp ngày ghi tiền, ngày và hồ sơ; không được đụng vào save của người chơi | `game/tests/run_all.sh` |
| 2026-10-30 | Âm thanh | Tổng hợp bằng `gen_audio.py` → **bản thu CC0** (Kenney, OpenGameArt, Wikimedia Commons), tải bằng `fetch_audio.py` | Người chơi thấy âm tổng hợp không hay; còi xe, còi thổi, chó sủa thu thật dễ nhận ra hơn. Mọi nguồn đều CC0 hoặc public domain, ghi đủ trong CREDITS | `game/assets/audio/SOURCES.md` |
| 2026-10-30 | Hàng | 3 món → **thêm dừa (1,5 kg, 50°), phở (nóng: đổ thì bỏng 0,8 s), nước mía (tan đá: kiên nhẫn ×0,7)** | Luật lệch cân trước đây gần như không xảy ra vì món nào cũng nhẹ; dừa buộc người chơi tự cân thúng. Phở và nước mía thêm áp lực mà không thêm nút bấm | `tests/run_tests.gd: weather_and_goods` |
| 2026-10-30 | Thời tiết | — → **nắng / nắng gắt / mưa theo ngày, dự báo trên bảng tin** | Lịch ngày cần có ý nghĩa; người chơi chọn khu theo thời tiết (mưa: gió giật nhưng trả thêm 20%). Tính được trước từ seed nên mọi máy cùng kết quả | như trên |
| 2026-10-30 | Sự kiện | — → **giờ vàng, khách sộp, mưa rào giữa ca** | Cùng một màn mà mỗi lần chơi khác nhau | log `--event=` |
| 2026-10-30 | Kẻ địch | — → **chó hẻm**: ngủ, bị đánh thức khi người gánh hàng đi nhanh qua, sủa, đuổi, đớp và tha bánh mì; **tiếng sủa gọi dân phòng tới** | Người chơi muốn tình huống hài; chó nối hai cơ chế cũ (giữ thăng bằng để đi chậm, dân phòng) thay vì thêm luật riêng. Ban đầu chó đớp liên tục (bot bị đớp 11 lần mỗi ca) → mỗi lần chỉ đớp một cái rồi về ngủ, nghỉ 5 s | `tests/hazard_test.tscn` |
| 2026-10-30 | Màn chơi | 4 màn → **thêm Ngã Tư (đèn giao thông, 12 xe) và Hẻm Sâu (chó, phở, đêm)** | Cần nội dung mới sau khi có tiến trình dài. Mỗi màn thêm một cơ chế như nguyên tắc GDD 4.2. Chỉ tiêu Ngã Tư 240k → 330k vì bot kiếm 530–600k (dừa và đèn đỏ làm màn dễ hơn dự kiến) | `--solo=4 --bot` |
| 2026-10-30 | UI | Thẻ chọn khu một hàng ngang → **lưới 3 cột**; bỏ lưới chọn khu trong sảnh LAN | 6 thẻ không vừa một hàng; chọn khu giờ ở cổng xóm | ảnh `level-select.png` |
| 2026-10-31 | Luật ca | Ca chỉ kết thúc khi hết giờ hoặc bị bắt 3 lần → **chủ phòng được dọn hàng về sớm** (tính như hết giờ: đạt chỉ tiêu thì thắng và có sao) | Người chơi đã đạt chỉ tiêu phải đứng chờ hết 3 phút. Sao vẫn tính theo tiền nên ai muốn 3 sao vẫn bán tiếp | `tests/hub_test.tscn` |
| 2026-10-31 | Khách | Khách đứng yên một chỗ → **khách đi dạo trên vỉa hè giữa các đơn, đứng lại khi gọi đơn; thêm người qua đường không mua** | Phố trông chết vì mọi người đứng im ở ô `C`. Người qua đường làm người chơi phải nhìn bong bóng đơn để biết ai đang cần hàng. Bán kính khách chỉ 3 ô để chỗ giao hàng vẫn đoán được | bot `--solo=1..5` |
| 2026-10-31 | Điều khiển | Hàng tự vào thúng nhẹ hơn → **E thúng trước, R thúng sau; Q đứng yên 0,6 s chuyển một món sang thúng kia** | Người chơi muốn tự sắp hàng. Luật lệch cân trước đây hầu như không có tác dụng vì máy tự cân; giờ cân thúng là một quyết định, còn Q cho cách sửa nhưng tốn thời gian và làm thúng lắc. Bot vẫn tự cân | `run_tests: basket_choice`, `hazard_test` |
| 2026-10-31 | Hình ảnh | Đòn gánh là que tròn, dây mảnh tối màu, thúng là xửng hấp → **đòn tre dẹt cong theo tải (nặng bên nào cong bên đó), quang dây sáng 4 sợi, thúng tròn đan hai màu** | Người chơi không nhận ra đó là đòn gánh. Trước đây đòn còn nghiêng ngược chiều: thúng nặng lại nhấc lên | ảnh chụp cận cảnh |
| 2026-10-31 | Nhân vật | Chọn 1 trong 11 nhân vật Kenney + màu nón → **ghép mặt/tóc của một nhân vật với trang phục của nhân vật khác, đổi màu da, tóc, áo, quần, giày, nón (có "không đội")** | Người chơi muốn tuỳ chỉnh như Stardew Valley. Đã thử bộ Quaternius (CC0, tóc và đồ rời) nhưng tỉ lệ người thật, đồ fantasy và quá nhỏ ở góc camera, lệch phong cách chibi của game, nên giữ Kenney và tự đổi màu bằng shader | `run_tests: player_look`, `tests/kit_preview.tscn` |
| 2026-10-31 | Hướng dẫn | Hẻm Nhà: "lấy 2 ổ" → **"mỗi thúng một ổ" (dạy E và R) + bước mới dạy Q** | Người mới không biết có phím chọn thúng và chuyển hàng | chơi Hẻm Nhà |
| 2026-10-31 | Điều khiển | — → **F rao hàng** (khách 9 m gọi đơn ngay, dân phòng 12 m nghe thấy, nghỉ 8 s) và **C đổi vai** (0,45 s, hai thúng đổi chỗ) | Rao là lựa chọn rủi ro đổi lấy đơn nhanh, dùng lại hệ thống nghe tiếng của chó. Đổi vai cho cách đưa thúng chắc hàng ra sau mà không phải chuyển từng món | `hazard_test` |
| 2026-10-31 | Nâng cấp | Thúng có nắp +2°/cấp → **+4°/cấp, nhưng mỗi lần lấy hoặc giao đứng lại 0,25 s** | +2° gần như không cảm thấy được; giờ nắp là một đánh đổi thật giữa an toàn và tốc độ | `run_tests: perks` |
| 2026-10-31 | Nội dung | Hàng xóm đứng làm cảnh → **3 khách quen có tên (Bà Sáu, Chú Tư, Bé Na): ra phố mua món ruột, ♥ thân thiết, quà ở 3/6/10 ♥, boa ×1,3 từ 6 ♥, nói chuyện ở xóm** | Cần lý do để quay lại mỗi ngày ngoài tiền; khách có tên làm phố có hồn. Dùng lại khách, đơn và ví có sẵn | `run_tests: regulars_and_diary` |
| 2026-10-31 | Nội dung | — → **nhật ký ngày**: câu tóm tắt hài từ chỉ số nổi bật nhất của ca, ở màn kết quả và bảng tin | Kể lại chuyện của ca để người chơi kể cho nhau nghe | như trên |
| 2026-10-31 | Nội dung | — → **lễ hội mỗi tuần: Chợ Tết (dưa hấu 2,2 kg) và Tết Trung thu (bánh trung thu)**, sạp tạm, đèn lồng, khách đông hơn | Lịch ngày cần những ngày đặc biệt để chờ đợi. Ban đầu lễ 4 ngày một lần, quá dày nên mất cảm giác đặc biệt → 7 ngày | `run_tests: festivals` |
| 2026-10-31 | Nội dung | — → **đá cầu ở xóm**: canh nhịp, thưởng 2k/cú (tối đa 60k) một lần mỗi ngày, huy hiệu "Chân dẻo" | Giữa các ca xóm chỉ có đi lại; một trò nhỏ tận dụng nút Space quen tay. Thưởng có trần để không thay được việc đi bán | `run_tests: da_cau`, `hub_test` |
| 2026-10-31 | Kiểm thử | — → **phiếu chơi thử** `docs/PLAYTEST_FORM.md` | Chuẩn bị playtest người thật: danh sách hành vi cần quan sát (R, Q, C, F, núp, rón rén) và thang điểm 1–5 | |
| 2026-10-31 | Kiểm thử | Bot không biết né dân phòng → **bot núp dưới mái hiên khi dân phòng gần (≤ 9,5 m) đang nhìn về phía nó hoặc đang nghi ngờ / đuổi nó** | Số liệu cân bằng Chợ Đêm trước đây vô nghĩa vì bot luôn bị bắt 3 lần. Chợ Đêm: bot giờ hết ca, 159–225k (chỉ tiêu 260k, người chơi núp giỏi hơn bot nên giữ). Hẻm Sâu vẫn quá khó với bot (bị chó sủa kéo dân phòng tới); chưa đổi chỉ tiêu, chờ playtest người thật. Đã thử cho bot tránh dân phòng đang tìm kiếm nhưng kết quả tệ hơn nên bỏ | bot `--solo=3`, `--solo=5` |

| 2026-10-29 | UI | — → **Bảng theo dõi việc bên trái** (việc đang theo dõi, bước tiếp theo, mẹo, khoảng cách; Tab hoặc bấm chuột để đổi việc) và **mũi tên dưới chân** theo đường A* tới mục tiêu, vòng sáng ở đích. Tắt được trong Cài đặt | Người chơi mới không biết phải làm gì tiếp; có thêm nhiều phím (R, Q, C, F) | `world/guide.gd`, `world/guide_arrow.gd` |
| 2026-10-29 | UI | Dòng gợi ý dài cả 8 phím ở góc phải → **"Esc tạm dừng, xem phím tắt"**; menu tạm dừng có tab **Phím tắt** (bàn phím + tay cầm) và **Cài đặt** | Dòng gợi ý quá dài, khó đọc | `ui/controls.gd`, `ui/pause_menu.gd` |

## Cần làm sau playtest người thật

Thêm dòng vào bảng trên cho mỗi thay đổi rút ra từ [PLAYTEST.md](PLAYTEST.md).
