# GÁNH! — Game Design Document

Phiên bản 1.3 · CO3045 Lập trình Game · Engine: Godot 4.7

> Tài liệu này là mốc nghiệm thu cho Assignment 02. Mọi con số trong bảng cân bằng đều lấy từ `game/core/balance.gd` và `game/core/levels.gd`; nếu hai nơi lệch nhau thì code là nguồn đúng và lệch đó phải được ghi vào [CHANGELOG.md](CHANGELOG.md).

## Mục lục

1. [Ý tưởng và tầm nhìn](#1-ý-tưởng-và-tầm-nhìn)
2. [Gameplay cốt lõi và cơ chế](#2-gameplay-cốt-lõi-và-cơ-chế)
3. [Hệ thống và cân bằng](#3-hệ-thống-và-cân-bằng)
4. [Thiết kế màn chơi và nội dung](#4-thiết-kế-màn-chơi-và-nội-dung)
5. [Cốt truyện, nhân vật và thế giới](#5-cốt-truyện-nhân-vật-và-thế-giới)
6. [Hình ảnh, âm thanh và UI/UX](#6-hình-ảnh-âm-thanh-và-uiux)
7. [Kế hoạch kỹ thuật và phạm vi sản xuất](#7-kế-hoạch-kỹ-thuật-và-phạm-vi-sản-xuất)
8. [Thuật ngữ](#8-thuật-ngữ)

---

## 1. Ý tưởng và tầm nhìn

### 1.1 High concept

Một đến bốn người chơi vào vai người bán hàng rong ở Sài Gòn, gánh hàng bằng đòn gánh qua chợ, phố và chợ đêm để giao đơn trước khi hết ca. Hai thúng hàng đung đưa theo mô hình con lắc thật: tăng tốc, phanh hay rẽ gắt đều làm thúng lắc, và lắc quá ngưỡng thì món dễ vỡ nhất văng ra.

| Mục | Nội dung |
|---|---|
| Thể loại | Co-op physics party game, góc nhìn 3/4 từ trên xuống |
| Nền tảng | PC (Windows, Linux). Bản Web chỉ có chế độ chơi đơn |
| Số người | 1 (offline) hoặc 2–4 (mạng LAN, một người làm chủ phòng) |
| Thời lượng | Một ca 2:30–3:20 phút; cả 4 màn khoảng 15 phút |
| Người chơi mục tiêu | Sinh viên, nhóm bạn 18–25 tuổi chơi cùng phòng hoặc cùng Wi-Fi ký túc xá; thích game co-op hỗn loạn ngắn như Overcooked, Moving Out |
| Điều khiển | Bàn phím (WASD, Shift, Space, E, Esc) hoặc tay cầm |

### 1.2 Điểm khác biệt (USP)

1. **Vật lý là gameplay.** Đòn gánh là một con lắc tắt dần bị kích thích bởi gia tốc của vai. Người chơi không né chướng ngại theo kiểu "chạm là chết" mà phải điều chỉnh gia tốc của chính mình. Cùng một đường đi, chạy với bánh mì thì an toàn, chạy với chè thì đổ.
2. **Bối cảnh Việt Nam hiếm gặp.** Đòn gánh, nón lá, bánh mì, trứng vịt lộn, chè ba màu, xe máy bóp còi, dân phòng dẹp vỉa hè, mâm cỗ đám cưới. Đây là những thứ người chơi Việt nhận ra ngay và người nước ngoài thấy lạ.
3. **Co-op bằng vật lý.** Mâm cỗ cần hai người cùng khiêng; mâm nối với tay hai người bằng lò xo, nên hai người phải đi cùng nhịp.

### 1.3 Game tham khảo

| Game | Lấy gì | Khác gì |
|---|---|---|
| **Overcooked! 2** (Ghost Town, 2018) | Vòng lặp nhận đơn → chuẩn bị → giao dưới áp lực thời gian; hệ sao 1–3; co-op cục bộ | GÁNH! bỏ khâu nấu, áp lực nằm ở việc *di chuyển* hàng chứ không phải chế biến |
| **Moving Out** (SMG Studio, 2020) | Vật lý khiêng đồ hai người | GÁNH! dùng mô hình con lắc có công thức rõ ràng nên người chơi đoán trước được, ít "hỗn loạn ngẫu nhiên" hơn |
| **Totally Reliable Delivery Service** (2020) | Cảm giác hài khi hàng rơi vỡ | Ở GÁNH! đổ hàng có chi phí rõ ràng (mất đơn, mất thời gian) thay vì chỉ để cười |
| **Metal Gear Solid / Mark of the Ninja** | Vùng nhìn của lính gác hiển thị trên mặt đất, trạng thái nghi ngờ trước khi đuổi | Dân phòng chỉ để ý người *đang gánh hàng*; né bằng cách núp dưới mái hiên |

---

## 2. Gameplay cốt lõi và cơ chế

### 2.1 Vòng lặp cốt lõi

```mermaid
flowchart LR
    A[Khách gọi đơn] --> B[Tới sạp, bấm E lấy hàng]
    B --> C[Chọn thúng trước / sau,<br/>Q chuyển hàng cho cân]
    C --> D[Gánh qua phố:<br/>kiểm soát độ lắc,<br/>né xe máy, núp dân phòng]
    D -->|lắc vượt ngưỡng| E[Món dễ vỡ nhất văng ra]
    E --> B
    D --> F[Đứng cạnh khách, bấm E giao]
    F --> G[Nhận tiền = giá × độ tươi]
    G --> H{Hết ca?}
    H -->|chưa| A
    H -->|rồi| I[Chấm sao, mở màn tiếp]
```

Vòng lặp ngắn (một đơn) kéo dài 15–25 giây. Vòng lặp vừa là một ca 2:30–3:20 phút, kết thúc bằng màn hình kết quả và số sao. Chủ phòng có thể kết thúc ca sớm (Esc → *Dọn hàng về sớm*): tính như hết giờ, nghĩa là thắng và có sao nếu đã đạt chỉ tiêu, thua nếu chưa. Khi đạt chỉ tiêu, HUD nhắc một lần.

**Vòng lặp ngày** (thêm ở giai đoạn 2, xem mục 3.8): sáng ở Xóm trọ → ra cổng chọn khu → bán một ca → chiều tối về xóm (mua đồ, xem bảng tin, hồ sơ) → ngủ trên chõng tre → ngày mới. Mỗi ngày bán đúng một ca.

### 2.2 Điều khiển

| Hành động | Bàn phím | Tay cầm | Ghi chú |
|---|---|---|---|
| Đi | W A S D / mũi tên | Cần trái | 3,2 m/s |
| Chạy | giữ Shift | RB | 5,4 m/s, tăng tốc và phanh gắt hơn |
| Giữ thăng bằng | giữ Space | B | 1,8 m/s, damping thúng tăng từ 1,9 lên 5,0 |
| Lấy / giao / khiêng mâm | E hoặc Enter | A | Phạm vi 2,3 m; HUD hiện chữ cho biết E sẽ làm gì |
| Tạm dừng | Esc / P | Start | Chơi đơn: dừng thế giới. Chơi mạng: chỉ mở menu |

### 2.3 Hành động và luật

- **Lấy hàng.** Đứng trong 2,3 m quanh sạp, bấm E để bỏ 1 món vào thúng trước, R vào thúng sau (thúng đầy thì sang thúng kia). **Chuyển hàng:** đứng yên (dưới 0,6 m/s) bấm Q, sau 0,6 s món trên cùng của thúng nặng hơn sang thúng kia; lúc chuyển thúng bị giật 0,5 m/s, đi hoặc bị đụng thì huỷ. **Đổi vai:** đứng yên bấm C, sau 0,45 s đòn sang vai kia, thúng trước và thúng sau đổi chỗ (thúng giật 0,7 m/s). **Rao hàng:** bấm F (nghỉ 8 s giữa hai lần rao): khách chưa có đơn trong 9 m sẽ gọi đơn trong 0,4–1,6 s (vẫn tính giới hạn số đơn), nhưng dân phòng đang tuần tra trong 12 m nghe thấy và tới tìm, giống tiếng chó sủa. Mỗi thúng chứa tối đa 3 món (4 với nâng cấp Thúng mây lớn). Mỗi món tính tiền vốn theo giá sạp (bảng 3.2); vốn trừ vào lãi cuối ca, nên hàng đổ là mất tiền thật.
- **Giao hàng.** Đứng trong 2,3 m quanh khách đang có đơn, bấm E: mọi món khớp đơn được lấy khỏi thúng. Đơn có thể giao nhiều lần; chỉ trả tiền khi đủ.
- **Đổ hàng.** Mỗi thúng có ngưỡng = góc đổ của món dễ vỡ nhất trong thúng, trừ phạt lệch cân (mục 3.2). Khi góc lắc vượt ngưỡng: món dễ vỡ nhất văng ra thành vật thể vật lý, vận tốc góc của thúng giảm 50%, thúng được miễn đổ 0,5 s.
- **Xe máy** (Phố Cổ). Bị xe đi nhanh hơn 1,5 m/s quẹt: bị đẩy văng, choáng 0,6 s, thúng nhận cú giật vận tốc nên thường đổ 1–2 món.
- **Dân phòng** (Chợ Đêm). Chỉ đuổi người đang mang hàng. Bị bắt: mất toàn bộ hàng trong thúng, phạt 20.000đ, choáng 1,5 s. Đứng trên ô mái hiên thì dân phòng không nhìn thấy.
- **Mâm cỗ** (Chợ Đêm, từ 2 người). Một người bấm E ở bàn mâm, người thứ hai bấm E trong 3 s. Hai người khiêng tới bàn tiệc cưới để nhận 120.000đ. Mâm đổ nếu nghiêng quá 31° hoặc hai người cách nhau quá 4,2 m.

### 2.4 Điều kiện thắng / thua (kiểm chứng được)

| Kết quả | Điều kiện | Kiểm chứng trong code |
|---|---|---|
| Thắng 1★ | Hết giờ và tiền ≥ chỉ tiêu | `Shift._finish`, `Balance.stars_for` |
| Thắng 2★ / 3★ | Tiền ≥ 1,3 / 1,6 × chỉ tiêu | `tests/run_tests.gd: star thresholds` |
| Thua | Hết giờ mà tiền < chỉ tiêu | `Shift._physics_process` |
| Thua sớm | Bị dân phòng bắt 3 lần trong một ca | `Shift.register_catch` |
| Mở màn | Màn n mở khi màn n−1 có ít nhất 1★ (Hẻm Nhà luôn mở) | `Save.is_unlocked` |
| Thử thách phụ | Chỉ tính khi thắng ca; xem mục 3.7 | `Levels.challenges_met` |

Chỉ tiêu tăng theo số người: `chỉ_tiêu(n) = round(base × (1 + 0,6 × (n − 1)) / 5) × 5`.

---

## 3. Hệ thống và cân bằng

### 3.1 Mô hình vật lý đòn gánh

Mỗi thúng là một con lắc treo dưới đầu đòn gánh (cách vai ±0,85 m), dây dài L = 0,6 m. Chuyển động lắc tách thành hai con lắc phẳng độc lập theo trục X và Z của thế giới:

```
θ'' = −(g / L)·sin θ − (a / L)·cos θ − c·θ'
```

- `θ`: góc lệch khỏi phương thẳng đứng; `a`: gia tốc của điểm treo theo trục đó; `g = 9,81 m/s²`; `c`: hệ số damping (1,9 s⁻¹ bình thường, 5,0 s⁻¹ khi giữ thăng bằng).
- Tích phân semi-implicit Euler, 4 bước con mỗi khung vật lý 60 Hz. Kết quả độc lập với frame rate (kiểm chứng: đỉnh lắc ở 30/60/144 Hz lệch < 0,1°).
- Chu kỳ dao động nhỏ `T = 2π·√(L/g) = 1,554 s`. Đi zíc zắc với chu kỳ gần 2 s đẩy thúng vào cộng hưởng, nên lắc mạnh hơn rẽ một lần.
- Gia tốc điểm treo = gia tốc thân người + 0,25 × gia tốc do đòn gánh xoay (tính bằng sai phân hữu hạn vị trí đầu đòn). Quay người tại chỗ cũng làm thúng văng ra.
- Đâm tường: phần vận tốc mất đi do va chạm được tính là gia tốc, nhưng tay người hấp thụ 65% (`WALL_SOFTEN = 0,35`).
- Gia tốc không đổi `a` cho góc nghỉ `θ = −atan(a/g)` (kiểm chứng trong unit test: 2,5 m/s² → −14,3°).

Di chuyển: vận tốc tiến tới vận tốc mong muốn với gia tốc giới hạn; thân người xoay về hướng vận tốc với tốc độ tối đa 4 rad/s (2,5 rad/s khi giữ thăng bằng).

### 3.2 Bảng chỉ số di chuyển và hàng hoá

| Chỉ số | Đi | Chạy | Giữ thăng bằng |
|---|---|---|---|
| Tốc độ tối đa (m/s) | 3,2 | 5,4 | 1,8 |
| Gia tốc (m/s²) | 2,5 | 4,0 | 2,5 |
| Phanh (m/s²) | 3,25 | 6,0 (khi đang nhanh hơn 3,4 m/s) | 3,25 |
| Tốc độ xoay (rad/s) | 4,0 | 4,0 | 2,5 |
| Damping thúng c (s⁻¹) | 1,9 | 1,9 | 5,0 |

| Hàng | Giá bán (nghìn đồng) | Vốn (nghìn đồng) | Khối lượng (kg) | Góc đổ |
|---|---|---|---|---|
| Bánh mì | 15 | 4 | 0,3 | 44° |
| Trứng vịt lộn | 20 | 6 | 0,5 | 37° |
| Chè ba màu | 25 | 7 | 0,6 | 31° |
| Mâm cỗ (2 người) | 120 | 35 (tính khi giao hoặc đổ) | 4,0 | 31° (độ nghiêng mâm) |
| Dừa tươi | 30 | 9 | 1,5 | 50° |
| Phở (nóng) | 35 | 10 | 0,9 | 33° |
| Nước mía (tan đá) | 18 | 4 | 0,5 | 39° |

**Phạt lệch cân:** `ngưỡng_thúng = min(góc đổ các món) − 5° × |m_trước − m_sau|`. Người chơi tự chọn thúng nên phải tự giữ cân; giao một phần hàng cũng làm đòn gánh lệch. HUD gợi ý phím Q khi lệch từ 0,6 kg. HUD hiện "Lệch trước 0,3 kg".

**Kết quả mô phỏng** (`tests/balance_sim.gd`, đo đỉnh góc lắc sau khi thao tác bắt đầu, thúng không lệch cân):

| Thao tác | Đỉnh lắc | Bánh mì 44° | Trứng 37° | Chè 31° |
|---|---|---|---|---|
| Đi bộ từ đứng yên | 21,0° | an toàn | an toàn | an toàn |
| Chạy từ đứng yên | 32,8° | an toàn | an toàn | đổ |
| Đi bộ rồi dừng | 28,1° | an toàn | an toàn | an toàn |
| Chạy rồi dừng | 40,3° | an toàn | đổ | đổ |
| Đi bộ rẽ 90° | 23,8° | an toàn | an toàn | an toàn |
| Chạy rẽ 90° | 36,3° | an toàn | an toàn | đổ |
| Đi bộ quay đầu 180° | 32,4° | an toàn | an toàn | đổ |
| Đi zíc zắc mỗi 1 s | 33,7° | an toàn | an toàn | đổ |
| Chạy quay đầu 180° | 40,5° | an toàn | đổ | đổ |
| Giữ thăng bằng khi quay đầu | 19,5° | an toàn | an toàn | an toàn |
| Đâm tường khi đi bộ | 19,3° | an toàn | an toàn | an toàn |
| Đâm tường khi chạy | 32,7° | an toàn | an toàn | đổ |

Bảng này là mục tiêu thiết kế: bánh mì cho phép chạy thoải mái, trứng cho phép chạy nhưng không được phanh gấp, chè phải đi bộ và giữ Space khi quay đầu.

**Khi đã nâng cấp tối đa** (đòn gánh cấp 2, thúng có nắp cấp 2, dép tổ ong; cùng script):

| Thao tác | Đỉnh lắc | Bánh mì 48° | Trứng 41° | Chè 35° |
|---|---|---|---|---|
| Chạy từ đứng yên | 30,4° | an toàn | an toàn | an toàn |
| Chạy rồi dừng | 36,3° | an toàn | an toàn | đổ |
| Chạy rẽ 90° | 32,9° | an toàn | an toàn | an toàn |
| Đi bộ quay đầu 180° | 28,9° | an toàn | an toàn | an toàn |
| Đi bộ zíc zắc mỗi 1 s | 28,6° | an toàn | an toàn | an toàn |
| Chạy quay đầu 180° | 36,6° | an toàn | an toàn | đổ |

Nâng cấp cho phép chạy với chè, nhưng phanh gấp hoặc quay đầu khi chạy vẫn làm đổ chè. Kỹ năng vẫn quan trọng sau khi mua hết.

### 3.3 Kinh tế

- **Tiền đơn:** `trả = Σ giá × (0,6 + 0,4 × kiên_nhẫn_còn / kiên_nhẫn_tối_đa)`. Giao ngay trả 100%, giao sát giờ trả 60%. Khách hết kiên nhẫn thì bỏ đi, không trả gì.
- **Sinh đơn:** mỗi khách chờ 0,5–4 s (+0,8 s × số thứ tự khách) cho đơn đầu; 2–6 s sau khi được giao; 3–7 s sau khi bỏ đi. Số đơn mở cùng lúc tối đa = 2 + số người chơi.
- **Kích thước đơn:** 1 đến `order_max` món. Món thứ k trong danh sách hàng của màn được chọn với chỉ số `floor(r^1,3 × số_loại)`, `r ∈ [0,1)`, nên món dễ vỡ (cuối danh sách) hiếm hơn một chút.
- **Phạt:** bị dân phòng bắt mất hàng và 20.000đ (tiền không âm).
- **Hẻm Nhà** trả 60% giá (hàng xóm mua giá quen) để màn hướng dẫn không phải chỗ kiếm tiền tốt nhất.
- **Sao:** 1★ = chỉ tiêu, 2★ = 1,3×, 3★ = 1,6×. Sao được lưu ở `user://save.json`.

Chỉ tiêu và sao tính trên **doanh thu**. Tiền vào ví là **lãi** (mục 3.7).

**Khách đi lại và người qua đường:** giữa hai đơn, khách đi dạo trên vỉa hè quanh chỗ của mình (bán kính 3 ô, 1,1 m/s, nghỉ 1,5–5 s mỗi chặng; không xuống lòng đường). Khi có đơn, khách đứng lại, quay về phía người bán gần nhất và chờ. Mỗi màn (trừ Hẻm Nhà) còn có thêm người qua đường, số lượng bằng 60% số chỗ khách. Họ đi rộng hơn (9 ô) và không bao giờ gọi đơn. Chỉ người đang chờ đơn mới chặn đường. Host di chuyển họ và gửi vị trí trong gói đồng bộ 20 Hz.

### 3.4 AI: xe máy

Mỗi làn có 2 xe, chạy quanh vòng (ra khỏi bản đồ thì quay lại đầu kia). Hành vi "arrive" theo khoảng trống phía trước:

```
v_mong_muốn = clamp((khoảng_trống − 1,4 m) × 1,5, 0, v_hành_trình)
```

- Khoảng trống tính tới người chơi trong làn (|Δz| < 1,1 m) hoặc xe phía trước cùng làn.
- Tăng tốc 3 m/s², phanh 9 m/s². Bóp còi khi phải giảm dưới 70% tốc độ vì người chơi trong vòng 7 m (hồi chiêu 2 s).
- Va chạm: |Δx| < 0,95 m, |Δz| < 0,75 m, xe nhanh hơn 1,5 m/s. Cú đẩy `Δv = 3,0 × clamp(v/6, 0,5; 1,2)` hướng ra lề và theo chiều xe; mỗi người tối đa 1 lần / 1,2 s.

| Làn (Phố Cổ) | Hàng | Hướng | Tốc độ (m/s, ±10%) |
|---|---|---|---|
| 1 | 5 | Đông | 7,0 |
| 2 | 6 | Tây | 6,0 |
| 3 | 10 | Đông | 6,5 |
| 4 | 11 | Tây | 7,5 |

### 3.5 AI: dân phòng

```mermaid
stateDiagram-v2
    [*] --> patrol
    patrol --> suspicious: thấy người đang gánh hàng
    suspicious --> chase: vẫn thấy sau 0,7 s (thổi còi)
    suspicious --> patrol: mất dấu 1 s
    chase --> search: mất dấu 1,5 s
    chase --> cooldown: bắt được (≤ 1,1 m)
    search --> chase: thấy lại
    search --> patrol: sau 5 s
    cooldown --> patrol: sau 3 s
```

| Chỉ số | Giá trị | Lý do |
|---|---|---|
| Tốc độ tuần tra | 1,8 m/s | Chậm hơn người đi bộ để người chơi kịp đọc vùng nhìn |
| Tốc độ đuổi | 4,4 m/s | Nhanh hơn đi bộ (3,2), chậm hơn chạy (5,4): muốn thoát phải chạy, mà chạy thì thúng lắc |
| Tầm nhìn | 9 m, nửa góc 50° | Vùng nhìn vẽ trên mặt đất, đổi màu vàng → cam → đỏ theo trạng thái |
| Phát hiện gần | 1,6 m mọi hướng | Không thể đi sát sau lưng |
| Tia nhìn | Raycast tới người chơi, chặn bởi nhà, sạp, cây | |
| Tìm đường | A* trên lưới ô 2 m (AStarGrid2D, chéo khi không cắt góc), tìm lại mỗi 0,35 s | |
| Kiểm tra nhận thức | mỗi 0,1 s | |

### 3.6 Đường cong độ khó

```mermaid
xychart-beta
    title "Áp lực theo màn (thang 0–10, ước lượng thiết kế)"
    x-axis ["Hẻm Nhà", "Chợ Sáng", "Phố Cổ", "Chợ Đêm"]
    y-axis "Áp lực" 0 --> 10
    bar [2, 4, 6, 8]
    line [1, 3, 5, 8]
```

Cột là áp lực tổng; đường là số cơ chế phải xử lý cùng lúc. Mỗi màn chỉ thêm một nguồn áp lực mới (mục 4.2).

**Ước lượng bằng bot.** Bot tự lái (`--bot`) đi bộ, giữ thăng bằng khi gần đích và lập kế hoạch đơn tối ưu cục bộ, nhưng không né xe hay dân phòng. Kết quả một ca chơi đơn: Hẻm Nhà 394k, Chợ Sáng 226–316k, Phố Cổ 293–473k. Chỉ tiêu được đặt khoảng 50–65% mức của bot, vì người chơi thật ra quyết định chậm hơn nhưng biết chạy. Các con số này phải được kiểm lại bằng playtest người thật (xem [PLAYTEST.md](PLAYTEST.md)).

### 3.7 Tiến trình: ví, lịch ngày, nâng cấp, thử thách

Thêm sau A02 (xem CHANGELOG). Mục tiêu: cho người chơi lý do quay lại sau khi đã có sao, theo kiểu tiến trình của Stardew Valley.

- **Ví:** cuối mỗi ca, `lãi = max(0, doanh thu − tiền vốn hàng)` cộng vào ví, kể cả khi thua (thua mất sao, không mất tiền đã có). Lần đầu đạt một thử thách được thêm 40.000đ.
- **Lịch:** mỗi ngày bán một ca (Ngày 1 là Thứ Hai); ngủ ở Xóm trọ để sang ngày mới (mục 3.8). Giai đoạn sau gắn thời tiết và lễ hội vào lịch.
- **Chơi mạng:** cả phòng chơi trong thế giới của chủ phòng. Ví, nâng cấp, thử thách và ngày lưu trong save của chủ phòng; host gửi cấp nâng cấp kèm RPC bắt đầu ca, mỗi máy tự tính `Perks` từ đó để mô phỏng thúng của mình.

**Nâng cấp** (Tiệm Cô Tư, `Balance.UPGRADES`, hiệu lực tính trong `core/perks.gd`):

| Nâng cấp | Hiệu lực mỗi cấp | Giá các cấp (nghìn đồng) |
|---|---|---|
| Đòn gánh tre già | damping thúng +0,3 s⁻¹ (1,9 → 2,5) | 120, 280 |
| Thúng có nắp | góc đổ mọi món +4°; mỗi lần lấy hoặc giao phải đứng lại 0,25 s để mở nắp | 150, 320 |
| Dép tổ ong | tốc độ đi / chạy / giữ thăng bằng ×1,08 | 140 |
| Thúng mây lớn | sức chứa mỗi thúng 3 → 4 | 300 |
| Cái loa rao hàng | kiên nhẫn khách ×(1 + 0,12) | 120, 260 |
| Nón lá rộng vành | thời gian nghi ngờ của dân phòng +0,4 s (0,7 → 1,1) | 180 |

Tổng 1.870.000đ. Ước lượng bằng bot đi bộ: lãi 100–210k mỗi ca, cộng 12 thử thách × 40k, nên cần khoảng 10–12 ca (35–45 phút) để mua hết.

**Thử thách phụ** (ba mỗi màn, `Levels.DATA[i].challenges`; chỉ tính khi thắng ca):

| Màn | Thử thách |
|---|---|
| Hẻm Nhà | Giao 12 đơn · Không đổ món nào · Đạt 3 sao |
| Chợ Sáng | Giao 8 trứng vịt lộn · Không khách nào bỏ đi · Không đổ món nào |
| Phố Cổ | Giao 5 chè ba màu · Không bị xe quẹt lần nào · Giao 10 đơn |
| Chợ Đêm | Không bị dân phòng bắt · Giao 4 chè ba màu · Giao 2 mâm cỗ (cần 2 người) |

Tem thử thách hiện trên thẻ chọn khu, trong menu tạm dừng và màn hình kết quả.

### 3.8 Xóm trọ, ngày và hồ sơ người chơi

**Xóm trọ** là khu trung tâm đi lại tự do giữa các ca (`world/hub.gd`). Mọi người trong phòng LAN thấy nhau đi lại trong xóm. Đồ vật tương tác (`world/hub_fixture.gd`):

| Đồ vật | Ký hiệu | Chủ phòng bấm E | Người khác bấm E |
|---|---|---|---|
| Cổng xóm | `G` | Sáng: chọn khu đi bán. Tối: "Hôm nay bán xong rồi" | Thông báo chủ phòng sẽ chọn |
| Tiệm Cô Tư | `K` | Mở tiệm nâng cấp (mục 3.7) | Xem số tiền trong ví |
| Chõng tre | `B` | Ngủ: sang sáng hôm sau (buổi sáng thì bỏ qua ngày) | Thông báo chủ phòng quyết định |
| Tủ đồ | `P` | Mở hồ sơ của mình | Mở hồ sơ của mình |
| Bảng tin | `N` | Tin trong ngày, sao và thử thách của mọi khu | như chủ phòng |

**Một ca mỗi ngày.** Lịch ngày chỉ có ý nghĩa khi ngày là tài nguyên: hết ca thì về xóm buổi tối, muốn bán tiếp phải ngủ. Màn kết quả chỉ còn nút "Về xóm trọ". "Bán lại từ đầu" trong menu tạm dừng vẫn có (cùng ngày, ca chưa xong). Ngày lưu hai pha `morning` / `evening` trong thế giới của chủ phòng; ánh sáng xóm đổi theo pha (chiều tối có đèn lồng). Ngày mới hiện thẻ "Ngày N · thứ".

**Chơi mạng ở xóm.** Host gửi `world_view` (ngày, pha, ví, nâng cấp, thử thách, sao) khi cả phòng vào xóm và mỗi khi đổi (mua đồ). Người vào phòng khi host đang ở xóm được đưa thẳng vào xóm; người vào khi host đang ở màn kết quả chờ ở sảnh tới khi host về xóm. Vào phòng giữa ca vẫn bị từ chối như cũ.

**Hồ sơ** (`core/profile.gd`, `ui/profile_screen.gd`) là của riêng từng máy, kể cả khi chơi chung:

- *Nhân vật* (kiểu Stardew Valley, `core/player_look.gd`): khuôn mặt và kiểu tóc lấy từ 1 trong 11 nhân vật Kenney, trang phục từ 1 trong 11 nhân vật khác; đổi màu da (6), tóc (8), áo, quần, giày (12 màu mỗi thứ) và nón (5 màu hoặc không đội); nút Ngẫu nhiên; xem trước 3D xoay; tên. Mỗi đỉnh của model được phân loại một lần (da theo màu mặt, tóc, áo theo xương thân và tay, quần và giày theo xương chân) và shader `world/recolor.gdshader` đổi màu giữ nguyên độ sáng tối. Khách trên phố cũng dùng ngoại hình ngẫu nhiên nên đám đông đa dạng hơn. Ngoại hình gửi qua roster nên bạn bè thấy ngay, kể cả khi đổi trong xóm.
- *Thống kê:* ca đã bán/thắng, đơn, số món mỗi loại, mâm cỗ, doanh thu mình giao, hàng đổ và tỉ lệ đổ, bị xe quẹt, bị bắt, quãng đường, thời gian chạy, thời gian chơi; mỗi khu: sao, doanh thu cao nhất, số ca. Host đếm phần của từng người trong ca (`Shift.pstats`), quãng đường do máy của người đó đo.
- *Huy hiệu:* 17 huy hiệu có thanh tiến độ, ví dụ Mở hàng (đơn đầu tiên), Trăm ổ bánh mì, Tay vững (3 ca thắng không đổ), Chân cứng đá mềm (5 km), Ba sao Sài Gòn. Danh hiệu theo số huy hiệu: Người bán mới (0), quen mặt (3), Gánh hàng có tiếng (6), Huyền thoại vỉa hè (10).

### 3.9 Món mới, thời tiết, sự kiện, chó hẻm, đèn giao thông

Thêm ở giai đoạn 3. Mỗi thứ dùng lại một luật đã có theo cách khác, không thêm nút bấm mới.

**Món mới** (bảng 3.2):

- *Dừa tươi* khó đổ (50°) nhưng nặng 1,5 kg. Một trái dừa với một ổ bánh mì làm lệch 1,2 kg, hạ ngưỡng thúng kia 6° (luật lệch cân mục 3.2). Người chơi phải tự xếp hàng cho cân.
- *Phở* nóng: làm đổ thì bị bỏng, choáng 0,8 s, tiếng xèo. Chỉ có ở Hẻm Sâu.
- *Nước mía* tan đá: đơn có nước mía chỉ chờ 70% thời gian bình thường.

**Thời tiết** (`Balance.weather_for(ngày, seed thế giới)`): mỗi ngày một kiểu, tính được trước từ ngày và seed, nên bảng tin báo được thời tiết ngày mai và mọi máy cùng kết quả. Ngày 1–2 luôn nắng.

| Thời tiết | Tỉ lệ | Hiệu lực |
|---|---|---|
| Nắng đẹp | 58% | bình thường |
| Nắng gắt | 17% | kiên nhẫn ×0,85; đơn có chè hoặc nước mía trả ×1,25 |
| Mưa chiều | 25% | gió giật mỗi 4–10 s đẩy thúng 1,1 m/s; mọi đơn trả ×1,2; trời xám, mưa, nhạc mưa |

**Sự kiện trong ca** (host lên lịch 1–2 sự kiện trong khoảng 25–75% thời gian ca; không có ở Hẻm Nhà):

| Sự kiện | Hiệu lực |
|---|---|
| Giờ vàng | 20 s, mọi đơn trả ×1,5 |
| Khách sộp | một khách đặt đơn trả ×2, chỉ chờ 60% thời gian |
| Mưa rào | 18 s gió giật như ngày mưa |

**Chó hẻm** (`world/dog.gd`, ô `g`): nằm ngủ ở góc. Người đang gánh hàng đi trong 4,5 m với tốc độ trên 2,2 m/s thì chó dậy, sủa sau 0,45 s, rồi đuổi 4 s với tốc độ 4,9 m/s (nhanh hơn đi bộ, chậm hơn chạy) và không xa nhà quá 9 m. Đớp trúng (≤ 0,9 m) thì đẩy người 2,4 m/s, choáng 0,4 s, tha mất một ổ bánh mì nếu có, rồi chó về ngủ và nghỉ 5 s. Giữ Space (1,8 m/s) là đi rón rén qua được. **Tiếng sủa gọi dân phòng:** dân phòng đang tuần tra trong 14 m sẽ chuyển sang trạng thái tìm kiếm và đi tới chỗ chó.

**Đèn giao thông** (Ngã Tư): xanh 7 s, đỏ 5 s. Khi đỏ, xe dừng trước vạch sang đường 3,2 m (trừ xe đã quá gần không phanh kịp). Xe ở đây đông hơn và nhanh hơn Phố Cổ, nên băng qua lúc đèn xanh rất nguy hiểm.

### 3.10 Khách quen và nhật ký ngày

**Khách quen** (`core/regulars.gd`) là ba người hàng xóm có tên, sống trong Xóm trọ và cũng ra phố mua hàng:

| Khách quen | Thích | Chỗ trong xóm |
|---|---|---|
| Bà Sáu | hột vịt lộn | ngồi ghế (6, 4) |
| Chú Tư xe ôm | bánh mì | (14, 4) |
| Bé Na | chè ba màu | (5, 10) |

- Mỗi ca (trừ Hẻm Nhà), host chọn ngẫu nhiên một khách quen có món ruột được bán ở màn đó. Một khách của màn mang ngoại hình và bảng tên người đó ("Bà Sáu ♥3"). Đơn của họ luôn có món ruột.
- Mỗi đơn của khách quen giao xong được +1 ♥ (tối đa 10). Thân thiết lưu trong thế giới của chủ phòng.
- Mốc quà: 3 ♥ +50k, 6 ♥ +100k, 10 ♥ +200k vào ví. Từ 6 ♥, đơn của họ trả ×1,3.
- Ở xóm, bấm E cạnh khách quen để nói chuyện. Câu nói đổi theo mức thân thiết (4 mức) và nhắc món họ thích. Bảng tin ghi ♥ của cả ba.

**Nhật ký ngày** (`core/diary.gd`): cuối ca, game chọn chuyện đáng kể nhất trong ca, là chỉ số vượt ngưỡng của nó nhiều nhất (bị chó đớp từ 3 lần, bị bắt 2, bỏng 2, xe quẹt 3, đổ 6 món, rao 8 lần, mâm cỗ 2, giao 15 đơn). Câu đó hiện trên màn kết quả, kiểu "Chó hẻm đã tha mất 4 ổ bánh mì của Lan. Chó mập, Lan gầy.", và bảng tin nhắc lại ở mục "Ca gần nhất". Không có chuyện gì thì là một câu bình yên, thua thì "về sớm với gánh hàng còn nặng".

### 3.11 Lễ hội

Lễ hội theo lịch ngày, mỗi tuần một lần, hai lễ xen kẽ: **Chợ Tết** vào ngày 7, 21, 35..., **Tết Trung thu** vào ngày 14, 28... (`Balance.festival_for`). Bảng tin báo trước một ngày.

| | Chợ Tết | Tết Trung thu |
|---|---|---|
| Món riêng | Dưa hấu: 45k, vốn 14k, 2,2 kg, đổ ở 55° | Bánh trung thu: 40k, vốn 12k, 0,5 kg, đổ ở 37° |
| Trang trí | dây đèn màu và lồng đèn | lồng đèn treo (phát sáng ở màn đêm) |

Ngày lễ: một sạp tạm bán món riêng mọc ở ô vỉa hè trống gần chỗ xuất phát nhất (cách ít nhất 3 ô, bốn phía đi được; `Levels.with_popup_stall`). Khách gọi đơn lại nhanh hơn (chờ ×0,65) và được mở thêm 1 đơn. Hẻm Nhà không có lễ hội. Cờ test `--festival=tet|trung_thu|none`.

### 3.12 Đá cầu ở xóm

Vòng phấn `Q` trong xóm mở trò đá cầu (`core/da_cau.gd`). Bấm để tung cầu, cầu bay lên rồi rơi xuống. Bấm Space hoặc E khi cầu đang rơi trong vùng xanh dưới chân (20% chiều cao) để đá tiếp. Đá sớm hoặc để cầu chạm đất là hết lượt. Mỗi cú đá, trọng lực tăng 6% nên cầu rơi nhanh dần. Lượt đầu tiên mỗi ngày của chủ phòng được hàng xóm thưởng 2k mỗi cú (tối đa 60k) vào ví. Kỷ lục cá nhân lưu trong hồ sơ, đạt 20 cú được huy hiệu "Chân dẻo".

---

## 4. Thiết kế màn chơi và nội dung

### 4.1 Danh sách nội dung

| Loại | Nội dung MVP |
|---|---|
| Màn | 6: Hẻm Nhà (hướng dẫn), Chợ Sáng, Phố Cổ, Chợ Đêm, Ngã Tư, Hẻm Sâu |
| Hàng | Bánh mì, trứng vịt lộn, chè ba màu, mâm cỗ, dừa tươi, phở, nước mía |
| Chướng ngại / kẻ địch | Xe máy (8 ở Phố Cổ, 12 ở Ngã Tư), đèn giao thông, dân phòng (2 ở Chợ Đêm, 1 ở Hẻm Sâu), chó hẻm (4 ở Hẻm Sâu), gió giật ngày mưa |
| Vật thể tương tác | Sạp hàng (3 loại), khách (3–7 mỗi màn), bàn mâm cỗ, bàn tiệc cưới, mái hiên |
| Trang trí | Nhà phố, cây, cột đèn lồng, thùng nước trên mái |

### 4.2 Nhịp độ và cách giới thiệu cơ chế

| Màn | Thời gian | Chỉ tiêu (1 người) | Kiên nhẫn khách | Hàng | Cơ chế mới |
|---|---|---|---|---|---|
| 0. Hẻm Nhà | 3:00 | 100k | 120 s | bánh mì | Di chuyển, lấy, giao, chạy, giữ thăng bằng (6 bước hướng dẫn) |
| 1. Chợ Sáng | 2:30 | 150k | 50 s | + trứng | Đồng hồ thật sự gấp; món dễ vỡ hơn; nhiều khách |
| 2. Phố Cổ | 3:00 | 200k | 55 s | + chè | Hai con đường có xe máy chia đôi bản đồ |
| 3. Chợ Đêm | 3:20 | 260k | 55 s | cả ba | Dân phòng, mái hiên, mâm cỗ hai người, ánh sáng đêm |
| 4. Ngã Tư | 3:00 | 330k | 55 s | bánh mì, trứng, dừa, nước mía | Đèn giao thông; xe đông và nhanh; dừa làm lệch cân |
| 5. Hẻm Sâu | 3:20 | 280k | 60 s | bánh mì, trứng, chè, phở | Chó hẻm, tiếng sủa gọi dân phòng, phở nóng |

**Hướng dẫn Hẻm Nhà** hoàn thành từng bước khi người chơi *làm* được hành động:

1. Đi 4 m → 2. Có 2 ổ bánh mì trong thúng → 3. Giao xong một đơn → 4. Chạy 1,5 s (hoặc làm đổ hàng) → 5. Giữ Space khi di chuyển 1,5 s → 6. Thông báo tự do chơi tiếp.

### 4.3 Bản đồ

Mỗi ký tự là một ô 2 × 2 m. Bản đồ là dữ liệu (`core/levels.gd`) nên đổi bố cục không cần sửa code. Test tự động kiểm tra mọi sạp và khách đều đi tới được từ điểm xuất phát.

| Ký hiệu | Ý nghĩa | Ký hiệu | Ý nghĩa |
|---|---|---|---|
| `#` | Nhà / tường | `.` | Vỉa hè |
| `=` | Đường xe máy | `S` | Điểm xuất phát |
| `C` | Chỗ của khách (khách đi dạo quanh đây) | `a` `b` `c` | Sạp bánh mì / trứng / chè |
| `H` | Mái hiên (chỗ núp) | `T` `L` | Cây / cột đèn lồng |
| `m` | Bàn mâm cỗ | `W` | Bàn tiệc cưới |
| `d` `p` `n` | Sạp dừa / phở / nước mía | `g` | Chó hẻm nằm ngủ (đi qua được) |

**Hẻm Nhà** (16 × 10): một sạp, hai khách, một khối nhà ở giữa để tập rẽ.

```
################
#..............#
#.SS.....T.....#
#.SS...........#
#.......####...#
#..a....####.C.#
#.......####...#
#..T...........#
#.........C....#
################
```

**Chợ Sáng** (24 × 14): hai sạp ở hai nửa bản đồ, bốn khối nhà tạo hành lang; khách ở cả hai phía buộc phải chọn thứ tự giao.

```
########################
#......................#
#.SS..a.......T.....C..#
#.SS...................#
#....####......####....#
#....####..C...####..C.#
#....####......####....#
#......................#
#..C.......b.......T...#
#......................#
#....####......####....#
#..T.####......####..C.#
#....####..C...####....#
########################
```

**Phố Cổ** (24 × 16): ba dải vỉa hè ngăn bởi hai con đường hai làn. Sạp bánh mì và trứng có ở hai bên đường để người chơi chọn giữa "đi xa nhưng an toàn" và "băng qua đường".

```
########################
#SS.....a.....b......C.#
#SS.T.........C........#
#..C......c.........T..#
#......................#
========================
========================
#....C.......C.........#
#..T......a.......C....#
#......................#
========================
========================
#......................#
#..C....b.....c.....C..#
#..........T...........#
########################
```

**Chợ Đêm** (26 × 16): ba đại lộ ngang (hàng 6–8 và 12–14) nơi hai dân phòng đi tuần; sáu mái hiên rải dọc đường đi; mâm cỗ ở giữa, tiệc cưới ở góc đông bắc.

```
##########################
#SS.....a.....H.....C....#
#SS....................W.#
#....###....###....###...#
#.C..###.H..###.b..###...#
#....###....###....###.C.#
#........................#   <- dân phòng 1: vòng (3,6)→(23,6)→(23,8)→(3,8)
#.H.....m.......H......L.#
#........................#
#....###....###....###...#
#.c..###.C..###..H.###.C.#
#....###....###....###...#
#.......H................#   <- dân phòng 2: vòng (22,12)→(3,12)→(3,14)→(22,14)
#..C......a.......C...H..#
#L.......................#
##########################
```

**Xóm trọ** (22 × 13): khu trung tâm, không có đồng hồ. Chữ cái riêng của xóm ở mục 3.8.

```
######################
#.T..T.....######.T..#
#..........######....#
#.K....H...######..N.#
#....................#
#..SS......L......T..#
#..SS................#
#.L......######..L...#
#.T......######.B.P..#
#........######......#
#...T.....G....H...T.#
#....................#
######################
```

**Ngã Tư** (24 × 16): cùng khung với Phố Cổ, hai vạch sang đường ở x = 10 m và 30 m, đèn ở hai lề.

```
########################
#SS....d.....n.......C.#
#SS..T.......C....b....#
#..C.....a.........T...#
#......................#
========================
========================
#...C.....n......C.....#
#..T....C.....d....a...#
#......................#
========================
========================
#......................#
#.C...b......n....C..C.#
#.........T.......L....#
########################
```

**Hẻm Sâu** (26 × 16, ban đêm): bốn chó ở các góc hẻm, một dân phòng đi vòng (2,7)→(23,7)→(23,11)→(2,11), bốn mái hiên, ba sạp phở.

```
##########################
#SS....p.....####....C...#
#SS..........####........#
#..C...g.....####..b...g.#
#.....###...........###..#
#.....###...H...C...###..#
#..a..###...........###..#
#........................#
#.H.....C....####.....p..#
#.......###..####..C.....#
#..g....###..............#
#.......###.......H......#
#..C.........c.......g.C.#
#....H....###............#
#.p.......###.....C....L.#
##########################
```

### 4.4 Ảnh trong game

| Hẻm Nhà (hướng dẫn) | Chợ Sáng |
|---|---|
| ![Hẻm Nhà](images/tutorial.png) | ![Chợ Sáng](images/cho-sang.png) |
| **Phố Cổ** | **Chợ Đêm** |
| ![Phố Cổ](images/pho-co.png) | ![Chợ Đêm](images/cho-dem.png) |
| **Ngã Tư** | **Hẻm Sâu** |
| ![Ngã Tư](images/nga-tu.png) | ![Hẻm Sâu](images/hem-sau.png) |
| **Phố Cổ ngày mưa** | |
| ![Mưa](images/rain.png) | |
| **Xóm trọ buổi sáng** | **Xóm trọ chiều tối** |
| ![Xóm trọ](images/hub.png) | ![Xóm trọ tối](images/hub-evening.png) |

---

## 5. Cốt truyện, nhân vật và thế giới

### 5.1 Bối cảnh

Sài Gòn ngày nay, một ngày bán hàng từ hẻm nhà ra chợ sáng, qua phố cổ giờ cao điểm, tới chợ đêm. Thế giới được kể bằng môi trường chứ không bằng đoạn phim: ánh sáng đổi từ bình minh sang đêm, xe máy đông dần, dân phòng xuất hiện khi trời tối.

### 5.2 Nhân vật

| Nhân vật | Vai trò trong gameplay | Thể hiện |
|---|---|---|
| Người bán (1–4) | Nhân vật người chơi; màu áo phân biệt người chơi (cam, xanh ngọc, vàng, tím) | Nón lá, đòn gánh tre, hai thúng mây; tên hiện trên đầu |
| Khách | Nguồn đơn hàng; thanh kiên nhẫn trên đầu | Bong bóng ghi món, dấu vàng xoay khi đang chờ; nhảy khi vui, lắc khi bỏ đi |
| Chủ sạp | Nguồn hàng (gián tiếp) | Sạp có mái sọc theo màu loại hàng, biển tên |
| Xe máy | Chướng ngại di động | Bóp còi trước khi phanh; đèn pha |
| Dân phòng | Kẻ đuổi | Đồng phục xanh ô liu, băng tay đỏ, vùng nhìn trên mặt đất, "?" khi nghi, "!" khi đuổi |
| Cô dâu chú rể (bàn tiệc cưới) | Đích của mâm cỗ | Bàn đỏ, phông chữ "Tiệc cưới" |

### 5.3 Kể chuyện trong game

- **Tiến trình một ngày** là câu chuyện: mỗi màn là một khung giờ, tên và phụ đề màn ("Bình minh ở chợ", "Giờ cao điểm", "Dân phòng đi tuần") đặt ngữ cảnh.
- **Màn hình kết quả** dùng giọng người bán: "Bán đắt hàng!" / "Chưa đủ chỉ tiêu", kèm mẹo dựa trên lỗi chính của ca (đổ nhiều, khách bỏ đi, bị bắt).
- **Phản hồi bằng chữ nổi** dùng lời người Sài Gòn: "Đứng lại!", "Bị xe quẹt!", "Bỏ đi rồi...", "Còn thiếu...".
- Cốt truyện gắn với luật chơi: dân phòng chỉ đuổi người đang gánh hàng vì họ dẹp *buôn bán* vỉa hè, nên người chơi tay không có thể đi ngang qua.

---

## 6. Hình ảnh, âm thanh và UI/UX

Hệ thống thiết kế chi tiết (token màu, chữ, khoảng cách, trạng thái) nằm ở [DESIGN.md](DESIGN.md).

### 6.1 Hướng nghệ thuật

- **Low-poly kiểu đồ chơi** dựa trên các bộ asset Kenney (CC0): nhà phố City Kit được tô lại màu vàng nghệ, xanh ngọc, hồng đất, kem, xanh bạc hà; nhân vật Mini Characters đầu to có hoạt cảnh; đồ ăn từ Food Kit; bàn ghế nhựa từ Furniture Kit; xe máy từ Poly Pizza (CC BY 3.0).
- **Bản sắc Việt** do nhóm dựng thêm: nón lá, đòn gánh và thúng, dãy sạp chợ mái bạt sọc, ghế nhựa, cây cau/dừa, gạch lát vỉa hè đỏ-xám.
- **Ánh sáng:** Forward+ với bóng mềm, SSAO, glow nhẹ; đêm dùng ánh trăng xanh và đèn lồng cam ấm.
- **Đọc được trước, đẹp sau:** sạp, khách, mâm có biển chữ nổi; dân phòng có vùng nhìn trên mặt đất; mỗi người chơi có vòng màu dưới chân; nhà cao chỉ ở viền bản đồ, giữa bản đồ là sạp chợ thấp để camera không bị che.

Bảng màu (trích từ `ui/palette.gd`):

| Token | Hex | Dùng cho |
|---|---|---|
| INK | `#2b1d14` | Chữ, viền |
| CREAM | `#fff4e0` | Nền panel |
| TURMERIC | `#f2a541` | Nút chính, cảnh báo vừa |
| TERRACOTTA | `#c8553d` | Viền focus, mái nhà |
| LEAF | `#4e8a4a` | Trạng thái an toàn, tiền về |
| DANGER | `#b23a2b` | Vạch ngưỡng đổ, hết giờ |
| NIGHT | `#1f2a44` | Màn đêm |
| LANTERN | `#ffb347` | Đèn lồng |

### 6.2 Luồng màn hình

```mermaid
flowchart TD
    M[Menu chính] -->|Chơi một mình| X[Xóm trọ: sáng / tối]
    M -->|Chơi cùng bạn| LB[Sảnh LAN: mở phòng / nhập IP]
    LB -->|vào phòng| X
    M --> PF[Hồ sơ: nhân vật, thống kê, huy hiệu]
    M --> HT[Cách chơi]
    M --> ST[Cài đặt]
    X -->|tủ đồ| PF
    X -->|bảng tin| BT[Bảng tin]
    X -->|tiệm, chủ phòng| SH[Tiệm Cô Tư]
    X -->|cổng, buổi sáng| LS[Chọn khu bán]
    X -->|chõng tre| X
    LS --> G[Ca bán + HUD]
    G -->|Esc| P[Tạm nghỉ: tiếp tục, bán lại, âm lượng, bỏ ca]
    P --> G
    G -->|hết giờ / bị bắt 3 lần| R[Kết quả: sao, thống kê, thử thách, lãi]
    R -->|Về xóm trọ| X
    X -->|Esc| XM[Menu xóm: hồ sơ, bảng tin, cài đặt, rời]
    XM --> M
```

| Menu chính | Chọn khu bán |
|---|---|
| ![Menu](images/menu.png) | ![Chọn màn](images/level-select.png) |
| **Sảnh LAN** | **Kết quả** |
| ![Sảnh](images/lobby.png) | ![Kết quả](images/result.png) |
| **Tiệm Cô Tư** | **Bảng tin** |
| ![Tiệm](images/shop.png) | ![Bảng tin](images/board.png) |
| **Hồ sơ: nhân vật** | **Hồ sơ: thống kê** |
| ![Hồ sơ](images/profile.png) | ![Thống kê](images/stats.png) |
| **Hồ sơ: huy hiệu** | |
| ![Huy hiệu](images/badges.png) | |

### 6.3 HUD

| Vùng | Nội dung |
|---|---|
| Trên trái | Đồng hồ (đỏ khi ≤ 15 s), tên màn, tiền / chỉ tiêu, thanh tiền có vạch 1★ 2★ 3★, số lần bị bắt (Chợ Đêm) |
| Trên phải | Danh sách đơn đang chờ: biểu tượng món và thanh kiên nhẫn xanh → vàng → đỏ |
| Dưới trái | Đòn gánh: hai thúng (Trước / Sau), 3 ô món mỗi thúng, thanh lắc với vạch đỏ ngưỡng đổ, chỉ báo lệch cân |
| Trái, dưới đồng hồ | Bảng theo dõi việc: việc đang theo dõi, bước tiếp theo và phím, mẹo theo ngữ cảnh (đang gánh chè, lệch cân, khách sắp bỏ đi), khoảng cách. Tab / bấm chuột đổi việc. Khi bị dân phòng để ý, bảng tự chuyển sang "chạy vào mái hiên" |
| Dưới chân người chơi | Mũi tên vàng theo đường A* tới mục tiêu, vòng sáng ở đích; ẩn khi đã đủ gần để bấm E |
| Dưới giữa | Chữ cho biết E sẽ làm gì ("E Lấy Bánh mì", "E Giao hàng", "Hai thúng đã đầy") |
| Giữa trên | Hướng dẫn từng bước (Hẻm Nhà), thông báo sự kiện |
| Toàn màn | Viền đỏ mờ khi thúng lắc gần ngưỡng hoặc vừa đổ |

### 6.4 Phản hồi (game feel)

| Sự kiện | Hình | Tiếng | Rung màn hình |
|---|---|---|---|
| Lấy hàng | Chữ "+1 Bánh mì", món hiện trong thúng | `pickup` | — |
| Giao đơn | Chữ xanh "+25.000đ", khách nhảy | `deliver` | — |
| Đổ hàng | Món văng ra thành vật thể vật lý nảy trên đất, chữ "Đổ chè!", viền đỏ | `spill` | 0,35 |
| Xe quẹt | Chữ "Bị xe quẹt!", người nhấp nháy | `honk` (trước), `bonk` | 0,6 |
| Bị bắt | Chữ đỏ "Bị tịch thu!", thông báo | `whistle` (khi bắt đầu đuổi), `caught` | 0,7 |
| Mâm đổ | Mâm văng, thông báo | `tray_drop` | 0,5 |
| Đơn mới | Dấu vàng xoay trên đầu khách | `order` | — |
| 10 s cuối | Đồng hồ đỏ | `tick` mỗi giây | — |
| Thắng / thua | Sao bật lần lượt | `win` / `lose` | — |

Người chơi có thể tắt rung màn hình trong Cài đặt.

### 6.5 Âm thanh

Âm thanh và nhạc là bản thu thật, giấy phép CC0 (Kenney, OpenGameArt, Wikimedia Commons), tải và chuẩn hoá âm lượng bằng `game/tools/fetch_audio.py`. Danh sách tác giả ở [CREDITS.md](../CREDITS.md).

| Loại | Tệp | Nguồn |
|---|---|---|
| Nhạc | `music_menu`, `music_day`, `music_rain`, `music_night` | "Good morning, Saturday" (Haruta), "School day" bản nắng và mưa (Kiluaboy), "Asianoriental1" (Tozan) |
| Nền | `amb_rain` | tiếng mưa thật, chạy lặp khi trời mưa |
| SFX | `ui_click`, `pickup`, `tick`, `caught`, `signal`, `hide` | Kenney Interface Sounds, RPG Audio |
| SFX | `spill`, `bonk`, `tray_drop` | Kenney Impact Sounds |
| SFX | `honk`, `whistle`, `sizzle` | còi ô tô, còi trọng tài, tiếng chiên dầu thu thật (Wikimedia Commons) |
| SFX | `bark`, `thunder`, `deliver`, `order`, `coins`, `win`, `lose`, `golden` | chó sủa, sấm, tiếng mua hàng, chuông, xu, jingle Kenney |

Ba bus âm thanh (Master, Music, SFX) chỉnh riêng trong Cài đặt.

---

## 7. Kế hoạch kỹ thuật và phạm vi sản xuất

### 7.1 Engine và lý do chọn

**Godot 4.7 (renderer Forward+ / Vulkan trên PC, tự lùi về Compatibility / OpenGL 3; Web dùng WebGL 2).**

| Tiêu chí | Godot 4.7 | Unity 6 | Unreal 5 |
|---|---|---|---|
| Giấy phép | MIT, miễn phí | Cần tài khoản và kích hoạt license | Miễn phí tới ngưỡng doanh thu |
| Chạy và build không cần GUI (CI, máy không có GPU) | Có: `--headless --export-release` | Cần license trong batch mode | Nặng |
| Mạng có sẵn | High-level multiplayer (ENet, RPC) | Netcode for GameObjects (gói riêng) | Có, phức tạp |
| Vật lý | Jolt Physics tích hợp sẵn | PhysX | Chaos |
| Kích thước bản build | ~85 MB (Linux), ~120 MB (Windows) | 100+ MB | 300+ MB |
| Phù hợp game low-poly nhỏ, nhóm 3–4 người | Tốt | Tốt | Thừa |

Máy không hỗ trợ Vulkan tự chạy bằng OpenGL 3; ánh sáng có bộ thông số riêng cho từng renderer.

### 7.2 Kiến trúc

```mermaid
flowchart TB
    subgraph Autoload["Autoload (singleton)"]
        Game["Game: luồng màn hình, máy trạng thái MENU/LOBBY/PLAYING/RESULT"]
        Net["Net: phiên ENet, danh sách người chơi"]
        Audio["Audio: SFX pool, nhạc, bus"]
        Save["Save: sao, cài đặt, thế giới (ngày, pha, ví, nâng cấp, thử thách), hồ sơ"]
        Palette["Palette: token UI, Theme"]
    end
    subgraph Core["core/ (logic thuần, test được)"]
        Pendulum[SwingPendulum]
        Carrier[Carrier]
        Loco[Locomotion]
        Balance[Balance]
        Levels[Levels]
        FSM[StateMachine]
        Nav[GridNav A*]
        Perks[Perks]
        Profile[Profile]
    end
    subgraph World["world/ (node trong cảnh)"]
        Level --> Shift
        Level --> Hazards
        Level --> Player
        Level --> Stall & Customer
        Hazards --> Motorbike & Patrol & CoopTray
        Level --> MapBuilder --> StaticBatcher
        Hub["Hub (Xóm trọ)"] --> HubFixture
        Hub --> Player
        Hub --> MapBuilder
    end
    subgraph UI["ui/"]
        HUD & Menus["MainMenu, Lobby, LevelSelect, Pause, Result"]
    end
    Game --> Level
    Game --> Hub
    Player --> Carrier --> Pendulum
    Player --> Loco
    Patrol --> FSM & Nav
    Level --> HUD
```

**Mô hình mạng (host-client, ENet, cổng 7777, tối đa 4 người):**

| Dữ liệu | Ai quyết định | Cách gửi |
|---|---|---|
| Vị trí, hướng, góc lắc của từng người bán | Máy của chính người đó | RPC unreliable_ordered 30 Hz; máy khác nội suy với trễ 100 ms |
| Đổ hàng | Máy chủ của nhân vật phát hiện, gửi lên host | RPC reliable; host kiểm tra món có trong thúng rồi phát lại |
| Thúng hàng (inventory) | Host | RPC reliable sau mỗi thay đổi |
| Đồng hồ, tiền, số lần bị bắt | Host | RPC 4 Hz + ngay khi thay đổi |
| Đơn khách | Host | RPC reliable khi tạo / cập nhật / xoá |
| Xe máy, dân phòng, mâm cỗ | Host mô phỏng AI và vật lý | Snapshot 20 Hz; máy khác nội suy (xe máy có dead reckoning) |
| Lấy / giao / khiêng | Máy người chơi gửi yêu cầu | Host kiểm tra khoảng cách và sức chứa trước khi áp dụng |

Chơi đơn dùng `OfflineMultiplayerPeer`, nên code chơi đơn và chơi mạng chạy cùng một đường. Người vào sau khi ca đã bắt đầu bị từ chối kèm lý do; host rời thì mọi người về menu kèm thông báo.

### 7.3 Danh sách asset

| Asset | Nguồn | Giấy phép |
|---|---|---|
| Nhà phố, đường, cây, đồ ăn, bàn ghế, nhân vật, đèn lồng | Kenney (9 bộ) | CC0 1.0 |
| Xe máy (2 mẫu) | MiniPoly qua Poly Pizza | CC BY 3.0 |
| Nón lá, đòn gánh, sạp chợ, mái bạt, bố cục | Dựng bằng code (`world/*.gd`) | Của nhóm |
| Nền menu | Cảnh 3D thật (`world/menu_diorama.gd`) | Của nhóm |
| Biểu tượng HUD (món hàng, sao) | Vẽ bằng code (`ui/widgets.gd`) | Của nhóm |
| Nhạc và hiệu ứng âm thanh | Tổng hợp bằng `tools/gen_audio.py` | Của nhóm |
| Font Baloo 2 (tiêu đề), Nunito (nội dung) | Google Fonts | SIL Open Font License 1.1 |
| Engine Godot | godotengine.org | MIT |

Chi tiết ở [CREDITS.md](../CREDITS.md).

### 7.4 Phạm vi MVP (mốc nghiệm thu A02)

| # | Hạng mục MVP | Trạng thái |
|---|---|---|
| M1 | Vòng lặp lấy → gánh → giao → trả tiền, đồng hồ ca, thắng/thua, sao | Xong |
| M2 | Con lắc hai thúng theo công thức 3.1, đổ món dễ vỡ nhất, giữ thăng bằng, lệch cân | Xong |
| M3 | 4 màn ở mục 4.3 với hướng dẫn 6 bước | Xong |
| M4 | Xe máy AI (làn, arrive, còi, va chạm) | Xong |
| M5 | Dân phòng AI (FSM 5 trạng thái, vùng nhìn, tia nhìn, A*), mái hiên | Xong |
| M6 | Chơi mạng LAN 2–4 người, chơi đơn offline | Xong |
| M7 | Mâm cỗ hai người (lò xo-damper) | Xong |
| M8 | Menu, sảnh, chọn màn, HUD, tạm dừng, kết quả, cài đặt âm lượng và rung | Xong |
| M9 | Nhạc 3 bài, 14 hiệu ứng âm thanh | Xong |
| M10 | Bản build Windows và Linux, README, credits | Xong |
| M11 | (sau A02) Ví, lịch ngày, tiền vốn hàng, 6 nâng cấp, 12 thử thách phụ (mục 3.7) | Xong |
| M12 | (sau A02) Xóm trọ đi lại tự do, chơi được qua LAN; vòng lặp ngày sáng/tối, một ca mỗi ngày (mục 3.8) | Xong |
| M13 | (sau A02) Hồ sơ cá nhân: nhân vật và nón, thống kê cả đời, 17 huy hiệu, danh hiệu (mục 3.8) | Xong |
| M14 | (sau A02) Dừa, phở, nước mía; thời tiết theo lịch; giờ vàng, khách sộp, mưa rào; chó hẻm gọi dân phòng; đèn giao thông; màn Ngã Tư và Hẻm Sâu (mục 3.9) | Xong |
| M15 | (sau A02) Thay âm thanh tổng hợp bằng bản thu CC0 | Xong |

**Ngoài MVP (stretch, không cam kết):** thêm món (phở: đổ thì bỏng); kết nối qua Internet (relay); chơi mạng trên Web (WebRTC); bảng xếp hạng; giọng rao thu âm thật.

### 7.5 Mốc thời gian và vai trò

| Tuần | Mốc | Đầu ra |
|---|---|---|
| 1–2 | Tiền sản xuất | GDD này, prototype con lắc (mục 3.1), bảng mô phỏng |
| 3–4 | Core loop | M1, M2, Hẻm Nhà + Chợ Sáng chơi được một mình |
| 5 | **Playtest giữa kỳ trên lớp** | Bản core loop; thu phản hồi vào PLAYTEST.md |
| 6–7 | Hệ thống | M4, M5, M6, M7 |
| 8 | Nội dung và UI | M3, M8, M9 |
| 9 | Cân bằng | Playtest với người ngoài nhóm, chỉnh bảng 3.2/4.2, ghi CHANGELOG |
| 10 | Đóng gói | M10, sửa lỗi, chuẩn bị demo và vấn đáp |

| Vai trò | Phụ trách | Thư mục chính |
|---|---|---|
| Gameplay & vật lý | Con lắc, di chuyển, mâm cỗ, cân bằng | `core/pendulum.gd`, `core/carrier.gd`, `core/locomotion.gd`, `world/tray.gd`, `tests/balance_sim.gd` |
| AI | Xe máy, dân phòng, bot kiểm thử | `world/motorbike.gd`, `world/patrol.gd`, `core/grid_nav.gd`, `core/state_machine.gd`, `world/bot.gd` |
| Mạng & kiến trúc | Phiên ENet, đồng bộ, luồng màn hình, build | `autoload/net.gd`, `autoload/game.gd`, `world/level.gd`, `world/shift.gd`, `world/hazards.gd` |
| Màn chơi, UI, âm thanh | Bản đồ, HUD, menu, hệ thống thiết kế, âm thanh | `core/levels.gd`, `world/map_builder.gd`, `ui/`, `tools/gen_audio.py` |

> Nhóm điền tên thành viên vào bảng vai trò trước khi nộp. Mỗi người phải giải thích được code trong thư mục mình phụ trách khi vấn đáp.

### 7.6 Rủi ro

| Rủi ro | Ảnh hưởng | Giảm thiểu |
|---|---|---|
| Mạng lỗi lúc demo | Không demo được co-op | Chơi đơn offline chạy cùng core loop; test tự động 3 máy trên 127.0.0.1 |
| Vật lý đồng bộ lệch giữa các máy | Thúng lắc khác nhau | Mỗi máy tự mô phỏng thúng của mình; host chỉ quyết định inventory |
| Cân bằng sai khi người thật chơi | Quá khó / quá dễ | Mọi số ở một file (`balance.gd`); bảng mô phỏng chạy lại trong 1 giây |
| Máy chấm không có GPU rời / không có Vulkan | FPS thấp | Godot tự lùi về OpenGL; gộp mesh tĩnh theo vật liệu (~500 draw call ở Chợ Đêm) |

---

## 8. Thuật ngữ

| Thuật ngữ | Nghĩa |
|---|---|
| Ca (shift) | Một lượt chơi một màn, có đồng hồ |
| Thúng | Giỏ treo ở mỗi đầu đòn gánh; *Trước* là thúng phía mặt, *Sau* là thúng phía lưng |
| Góc lắc | Góc của thúng so với phương thẳng đứng |
| Góc đổ / ngưỡng | Góc lắc mà món hàng văng ra |
| Giữ thăng bằng (brace) | Giữ Space: đi chậm, damping cao |
| Chủ phòng (host) | Máy mở phòng LAN, quyết định luật chơi |
| Mâm cỗ | Đơn hai người, khiêng bằng lò xo |
| Ví | Tiền tích luỹ qua các ca (lãi), dùng mua nâng cấp |
| Tiền vốn | Giá sạp của món đã lấy; trừ vào lãi cuối ca |
| Thử thách | Mục tiêu phụ của màn, mỗi màn ba cái, thưởng tem và 40.000đ lần đầu |
| Xóm trọ (hub) | Khu đi lại giữa các ca: cổng, tiệm, chõng tre, tủ đồ, bảng tin |
| Pha ngày | Sáng (được đi bán) hoặc tối (đã bán, ngủ để sang ngày mới) |
| Hồ sơ | Ngoại hình, thống kê và huy hiệu của riêng một người chơi |
