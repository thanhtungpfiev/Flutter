# B60 — F18: Tối nền phía sau bảng `Settings` và `Console log level`

Yêu cầu: F18 (trừ ý "Bản Sáng", thuộc B49; giữ F13, F16) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: chưa xét

## Giao diện

Chỉ thêm một lớp phủ và đổi màu một câu; mọi thứ khác của hai bảng theo [B56](B56-settings-panel.md). Thay câu "Phần còn lại của cửa sổ không tối đi" và các tỉ lệ "xấu nhất" ở B56. Đo bằng app thật dựng với lớp phủ này, Segoe UI thật: sáu cỡ cửa sổ 350 × 470 tới 1920 × 1080, chữ 100% và 225%, sáu trạng thái giá, cả hai bảng.

### Bố cục

Thứ tự từ dưới lên, như nhau ở Nhỏ, Vừa và Rộng:

```
thẻ, thanh tiến trình, thông báo lỗi, thanh đáy, nút bánh răng
  -> lớp phủ #191A21 60%, kín cả cửa sổ, không khoét lỗ
    -> bóng của bảng -> kính (làm mờ, tăng màu, #21222C 78%, viền) -> chữ và nút
```

- Lớp phủ trải **cả dưới bảng**. Kính vì vậy làm mờ phần đã tối, và nền bảng tối hơn trước một chút: chỗ sáng nhất đo được là `#24252F`, trước là `#2C2D37`. Không khoét lỗ theo hình bảng: ánh sáng của giá sẽ hắt vào mép kính.
- Bóng và chất kính của bảng giữ nguyên. Bóng nằm trên lớp phủ, nên quanh bảng (chủ yếu bên dưới) tối hơn chỗ khác một chút.
- Cỡ, chỗ đặt, đệm, khe của hai bảng: không đổi. 350 × 470, có lỗi tải giá: `Settings` cao 296, hoặc 321 khi không ghi được log, `Console log level` cao 136; không cuộn. Thông báo lỗi và thanh đáy giữ chỗ, phần lộ ra ngoài bảng tối đi.
- Kéo cửa sổ lúc bảng mở: lớp phủ luôn kín tới mép, kể cả khi qua ngưỡng đổi bố cục.

### Trạng thái

| Trạng thái | Thấy gì | Bấm được gì |
| --- | --- | --- |
| Không bảng nào mở, hoặc bảng chọn loại tiền đang mở | Không có lớp phủ | Như trước |
| Một trong hai bảng mở; giá bình thường, chưa có dữ liệu (`?`), dữ liệu cũ | Mọi thứ ngoài bảng tối đi, kể cả nhãn giờ màu cảnh báo | Trong bảng; bấm ra ngoài chỉ đóng bảng |
| Bảng mở, đang tải | Thêm: thanh tiến trình vẫn chạy, dưới lớp phủ | Như trên |
| Bảng mở, có lỗi, kể cả lỗi hiện ra hay mất đi lúc bảng đang mở | Thêm: thông báo lỗi hiện dưới lớp phủ, không sáng lên | Như trên; `Retry` không bấm được |
| `Ctrl + Shift + L` chuyển từ `Settings` sang bảng console | Vẫn một lớp, độ tối không đổi, không nháy sáng | Như trên |
| `Ctrl + Shift + L` lúc bảng chọn loại tiền đang mở | Bảng chọn mất, lớp phủ và bảng console hiện cùng lúc | Như trên |
| Đóng bảng, bằng cách nào cũng vậy | Sáng lại ngay ở cùng khung hình bảng mất | Như trước khi mở |

Không hiệu ứng: khung hình đầu tiên có bảng là lớp phủ đã đủ 60%. Chú thích khi rê chuột (`Settings`, `Refresh`) nằm trên mọi lớp và tự mất như hiện nay, trong khoảng 0,1–0,2 giây sau khi bảng mở; không xử lý thêm.

### Chữ

Không đổi.

### Màu

Không thêm mã màu: lớp phủ là màu nền màn hình `#191A21` ở 60%. Câu mô tả mức log đổi từ `#F8F8F2` sang `#CECFCC`, ở cả hai bảng và cả năm mức (đổi ở B61 ngày 2026-12-29: câu có màu theo mức, xem [B61](B61-log-level-colors.md)); giá trị bên dưới giữ `#F8F8F2`.

"Xấu nhất" là khi phía sau là `#F8F8F2` nguyên chất: qua lớp phủ và kính, nền bảng thành `#33343C` (không có lớp phủ: `#505158`). Đã thử cả 12 màu của app làm nền phía sau, không màu nào cho tỉ lệ thấp hơn. Cột cuối tính trên chỗ sáng nhất của nền bảng đo được trong app thật, `#24252F`.

| Phần tử trong hai bảng | Màu | Xấu nhất: trước → sau | App thật, thấp nhất |
| --- | --- | --- | --- |
| **Câu mô tả**; nhãn `Log level`, `Version`… | `#CECFCC` | 5,04 → 7,91:1 | 9,72:1 |
| Tiêu đề, giá trị | `#F8F8F2` | 7,41 → 11,61:1 | 14,27:1 |
| Hình ✕; ngăn chưa chọn, nền `#F8F8F2` 8% | `#F8F8F2` | 6,02 → 9,09:1 | 11,25:1 |
| Ngăn và `Open log folder` khi rê chuột, nền 12% | `#F8F8F2` | 5,45 → 8,03:1 | 9,97:1 |
| Ngăn chưa chọn trong lúc nhấn giữ chuột (theme phủ thêm 4%, 12%, 12%; tính, không đo) | `#F8F8F2` | 3,42 → 4,51:1 | 5,21:1 |
| `Open log folder`, nền 8% | `#8BE9FD` | 4,67 → 7,00:1 | 8,67:1 |
| Cảnh báo: chữ và hình | `#FFB86C` | 4,64 → 7,26:1 | 8,93:1 |
| Ngăn đang chọn, nền đặc `#BD93F9` | `#21222C` | 6,55:1, không đổi | 6,55:1 |
| Vòng focus, so với kính | `#8BE9FD` | 5,71 → 8,94:1 | 10,99:1 |
| Viền bảng (trang trí), so với kính | `#F8F8F2` 20% | 1,65 → 1,83:1 | — |

Màu ngoài bảng, ở chỗ không có bóng: nền màn hình giữ `#191A21`, nền thẻ `#1F2029`, giá `#727375` (3,41:1 trên thẻ: vẫn đọc được, không tính tương phản theo F18), nút loại tiền `#5B4A77`.

### Bàn phím và trình đọc màn hình

Không đổi, theo B56. Vòng focus chỉ có trong bảng nên không bị phủ. Lớp phủ không thêm gì cho trình đọc màn hình.

### Cỡ chữ lớn (tới 225%)

Không đổi. Bảng cao hết cỡ thì lớp phủ vẫn thấy ở lề 12 quanh bảng; bảng cuộn thì lớp phủ đứng yên.

### Người dùng quyết

Không có điểm nào chờ. Màu, độ đậm, việc không có hiệu ứng, màu câu mô tả và việc bảng chọn loại tiền không làm tối nền: người dùng chốt ngày 2026-12-29 trong F18. Khác mockup F16 (nền không tối, câu mô tả màu `#F8F8F2`) là do F18.
