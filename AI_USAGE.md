# Khai báo sử dụng công cụ AI

Quy định môn học yêu cầu khai báo mọi việc dùng công cụ AI, kể cả asset do AI tạo. Nhóm phải đối chiếu khai báo này với mức cho phép trong đề bài và sửa lại cho đúng thực tế trước khi nộp.

| Công cụ | Dùng cho | Phạm vi |
|---|---|---|
| Kiro (agent lập trình, mô hình Claude) chạy trong OpenCode | Đề xuất ý tưởng game; viết code GDScript ban đầu cho toàn bộ dự án; viết script tổng hợp âm thanh; viết test và mô phỏng cân bằng; chạy build; soạn bản nháp GDD, DESIGN, CHANGELOG, README | Toàn bộ repo ở commit đầu |
| ui-ux-pro-max (skill cho agent) | Sinh design system gợi ý (phong cách claymorphism, cặp font, checklist) | `docs/DESIGN.md` ghi rõ phần giữ / đổi |
| Impeccable (skill cho agent) | Tiêu chí kiểm tra UI (tương phản, focus, không dùng emoji làm icon) | Áp dụng khi làm `ui/` |
| Kiro (agent lập trình) | Giai đoạn 1 mở rộng sau A02: thiết kế và code ví, tiền vốn, lịch ngày, nâng cấp (`core/perks.gd`, `ui/shop.gd`), thử thách phụ; test; cập nhật GDD 3.7 và CHANGELOG | Commit `feat: progression` (2026-10-30) |
| Kiro (agent lập trình) | Giai đoạn 2: Xóm trọ (`world/hub.gd`, `hub_fixture.gd`, `ui/hub_hud.gd`, `hub_menu.gd`, `board.gd`), vòng lặp ngày, hồ sơ cá nhân (`core/profile.gd`, `ui/profile_screen.gd`), thống kê theo người chơi, test `hub_test`, cập nhật GDD 3.8 và CHANGELOG | Commit `feat: hub` (2026-10-30) |
| Kiro (agent lập trình) | Giai đoạn 3: tìm và kiểm tra giấy phép âm thanh CC0, script `tools/fetch_audio.py`; code món mới, thời tiết, sự kiện, chó hẻm, đèn giao thông, 2 màn mới; test `hazard_test` | Commit `feat: phase 3` (2026-10-30) |
| Kiro (agent lập trình) | Tuỳ chỉnh nhân vật (phân loại đỉnh model Kenney, shader đổi màu, tủ đồ), đòn gánh mới, chọn và chuyển thúng, khách đi lại, kết thúc ca sớm | Commit 2026-10-31 |
| Kiro (agent lập trình) | Rao hàng, đổi vai, nắp thúng, khách quen, nhật ký ngày, lễ hội, đá cầu, bot núp dân phòng, phiếu chơi thử; tìm tiếng chuông CC0 | Commit 2026-10-31 |

## Asset do AI tạo

- Không có hình ảnh, âm thanh hay mô hình nào được tạo bằng mô hình sinh ảnh/âm thanh.
- Âm thanh là bản thu CC0 của tác giả khác (CREDITS.md). AI tìm, kiểm tra giấy phép và viết script tải, cắt, chuẩn hoá âm lượng. Bản đầu dùng âm tổng hợp bằng thuật toán; đã thay hết từ giai đoạn 3.
- Mô hình 3D chính lấy từ Kenney (CC0) và Poly Pizza (CC BY 3.0), xem CREDITS.md. AI chọn, tải và ghép các asset này; phần dựng thêm (nón lá, đòn gánh, quầy chợ, mái bạt) là code do AI viết.

## Trách nhiệm của nhóm

- Mỗi thành viên phải đọc, hiểu và giải thích được phần code mình phụ trách (bảng vai trò GDD 7.5). Rubric 2.8 và hệ số cá nhân phụ thuộc vào việc này.
- Các commit tiếp theo của nhóm (chỉnh cân bằng sau playtest, sửa lỗi, nội dung mới) nên ghi rõ phần nào có dùng AI.
