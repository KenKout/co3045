# Báo cáo playtest

Rubric 2.8 yêu cầu playtest với **người ngoài nhóm** và ghi lại thay đổi đã làm. Phần A dưới đây là kiểm thử tự động đã chạy. Phần B là biểu mẫu nhóm phải tự điền sau khi cho người thật chơi; **chưa có buổi playtest người thật nào được thực hiện**, nên phần B đang để trống.

## A. Kiểm thử tự động (đã chạy)

Chạy lại: `bash game/tests/run_all.sh`

| Kiểm thử | Nội dung | Kết quả |
|---|---|---|
| `tests/run_tests.gd` | 106 kiểm tra: chu kỳ con lắc khớp lý thuyết (1,554 s), damping, độc lập frame rate, góc nghỉ = −atan(a/g), xếp hàng vào thúng nhẹ, thứ tự đổ, phạt lệch cân, công thức tiền và sao, bản đồ hợp lệ, mọi sạp/khách đi tới được, FSM, ví và nâng cấp, Perks, thử thách phụ, ngày sáng/tối, hồ sơ và huy hiệu, mọi đồ vật trong xóm đi tới được, thời tiết, hệ số tiền, dừa làm lệch cân | 106/106 đạt |
| `tests/tray_test.tscn` | Hai người khiêng mâm đi bộ tới tiệc cưới (giao được, nghiêng tối đa 14,6°); chạy giật (mâm đổ); một người không giữ được mâm quá 3 s | Đạt (lần đầu phát hiện lỗi damping, xem CHANGELOG) |
| `tests/hub_test.tscn` | Vòng lặp ngày qua cảnh thật: xóm buổi sáng → cổng mở chọn khu → ca → kết quả (ghi hồ sơ, chuyển tối) → cổng đóng → tủ đồ mở hồ sơ → ngủ → sáng hôm sau | Đạt (16 kiểm tra) |
| `tests/hazard_test.tscn` | Hẻm Sâu: đi rón rén qua chó không đánh thức, chạy qua thì chó dậy, tiếng sủa kéo dân phòng sang tìm. Ngã Tư: đèn đỏ thì xe dừng trước vạch, không xe nào đứng trên vạch, đèn xanh chạy lại | Đạt |
| `tests/patrol_test.tscn` | Dân phòng bỏ qua người tay không; thấy người gánh hàng trong vùng nhìn; không thấy sau lưng, sau nhà, dưới mái hiên; chuỗi patrol → suspicious → chase → bắt trong 4,3 s; tịch thu hàng | Đạt |
| `tests/balance_sim.gd` | Bảng đỉnh lắc cho 12 thao tác (GDD 3.2) | Dùng để chỉnh số |
| Ca chơi đơn có bot | `--solo=N --bot`: bot đi bộ, giữ thăng bằng gần đích, không né nguy hiểm | Hẻm Nhà 394k / 100k; Chợ Sáng 226–316k / 150k; Phố Cổ 293–473k / 200k (3–5 món đổ, 3–5 lần bị xe quẹt); Chợ Đêm thua vì bị bắt 3 lần (bot không né dân phòng) |
| Phiên LAN | 1 host + 2 client trên 127.0.0.1, Chợ Đêm, 25 s | Cả 3 vào ca, cùng số tiền; host rời thì client về menu kèm thông báo |
| Phiên LAN ở xóm | Host vào Xóm trọ trước, 2 client vào sau (cách nhau 2 s) | Cả 3 máy thấy 3 người bán trong xóm |
| Hiệu năng | Chợ Đêm 1280×720, đếm draw call | ~510 draw call (asset Kenney, gộp mesh theo vật liệu). FPS **chưa đo trên GPU thật**: môi trường phát triển chỉ có render phần mềm (llvmpipe, 7 FPS), không đại diện cho máy người chơi |

Giới hạn: bot không phải người. Nó cho biết luật có chạy và số liệu có hợp lý không, nhưng không trả lời được game có dễ hiểu, có vui, điều khiển có "đầm tay" không.

## B. Playtest với người ngoài nhóm (cần điền)

Phiếu cho từng người chơi: [PLAYTEST_FORM.md](PLAYTEST_FORM.md).

### Kịch bản buổi test (đề xuất)

1. Không giải thích gì. Đưa bản build, quan sát người chơi từ menu.
2. Chơi Hẻm Nhà → Chợ Sáng → Phố Cổ một mình; ghi lại chỗ người chơi dừng lại, hỏi, hoặc làm sai.
3. Hai người chơi Chợ Đêm qua LAN, thử khiêng mâm cỗ.
4. Phỏng vấn 5 phút với các câu hỏi bên dưới.

### Thông tin buổi test

| Ngày | Người chơi (ẩn danh) | Ngoài nhóm? | Từng chơi Overcooked / tương tự? | Thiết bị | Bản build (commit) |
|---|---|---|---|---|---|
| | P1 | | | | |
| | P2 | | | | |
| | P3 | | | | |
| | P4 | | | | |
| | P5 | | | | |

### Số liệu ghi lại cho mỗi người

| Người | Màn | Sao | Tiền / chỉ tiêu | Món đổ | Bị xe quẹt | Bị bắt | Thời gian tới lần giao đầu |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

### Câu hỏi phỏng vấn

1. Bạn hiểu mục tiêu của game sau bao lâu? Cái gì làm bạn hiểu?
2. Khi hàng đổ, bạn có biết vì sao đổ không?
3. Thanh lắc và vạch đỏ có giúp gì không? Bạn có nhìn nó khi chơi không?
4. Điều khiển có cảm giác nặng / trễ / khó chịu ở đâu?
5. Màn nào khó nhất? Có lúc nào thấy bất công không?
6. (Co-op) Khiêng mâm cỗ có vui không? Hai bạn phối hợp thế nào?
7. Bạn có muốn chơi lại để lấy thêm sao không? Vì sao?
8. Thang 1–5: dễ hiểu, cảm giác điều khiển, độ khó, muốn chơi tiếp.

### Phát hiện và thay đổi

| # | Quan sát (bao nhiêu người gặp) | Mức độ | Thay đổi đã làm | Commit | Đã ghi CHANGELOG? |
|---|---|---|---|---|---|
| 1 | | | | | |
