# B61 — F18: Câu mô tả mức log có màu theo mức

Yêu cầu: F18, ý "Câu mô tả mức log" và "Tương phản" (trừ ý "Bản Sáng", thuộc B49; giữ F13, F16) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: chưa xét

## Giao diện

Chỉ đổi màu một câu, ở cả hai bảng `Settings` và `Console log level`. Thay chỗ [B60](B60-dim-behind-panels.md) nói câu này màu `#CECFCC` ở cả năm mức; mọi thứ khác của hai bảng theo B60 và [B56](B56-settings-panel.md).

### Bố cục

Không đổi: vẫn cỡ chữ, độ đậm và chỗ đặt cũ ở Nhỏ, Vừa và Rộng, không thêm hình hay chấm màu.

### Trạng thái

| Trạng thái | Thấy gì | Bấm được gì |
| --- | --- | --- |
| Mở bảng | Ngay khung hình đầu, cả câu đã mang màu của mức đang chọn | Như B56 |
| Chọn mức khác | Câu và màu đổi ở cùng khung hình, không chuyển dần | Như B56 |
| Di chuyển bằng phím mũi tên hay rê chuột qua ngăn khác, chưa chọn | Câu và màu giữ theo mức đang chọn | Như B56 |
| Mức của file và của console khác nhau | Mỗi bảng theo mức của chính nó | Như B56 |
| Đang tải, lỗi tải giá, chưa có dữ liệu, dữ liệu cũ | Không ảnh hưởng tới màu câu | Như B56 |
| Không ghi được log | Câu vẫn theo mức; dòng cảnh báo vẫn cam kèm tam giác. Ở `Warning` có hai dòng cùng màu cam, phân biệt bằng hình và chỗ đứng (F18) | Như B56 |

Năm ngăn (ngăn đang chọn vẫn nền tím), nhãn `Log level`, `Version`… và các giá trị giữ màu cũ.

### Chữ

Không đổi.

### Màu

Một mã mới: đỏ `#FE7674`, là `#FF5555` 80% pha với `#F8F8F2` 20%, nên vẫn đúng luật "pha từ bảng Dracula" của F13. Mã nằm ở `dracula_colors.dart` như mọi mã khác. Chấm đỏ của thông báo lỗi giữ `#FF5555`.

| Mức | Màu câu | Xấu nhất, nền `#33343C` | Trên `#24252F` | Quanh câu, app thật, thấp nhất |
| --- | --- | --- | --- | --- |
| `Debug`, `Off` | `#CECFCC` | 7,91:1 | 9,72:1 | 10,09:1 |
| `Info` | `#50FA7B` | 9,02:1 | 11,08:1 | 11,51:1 |
| `Warning` | `#FFB86C` | 7,26:1 | 8,93:1 | 9,27:1 |
| `Error` | `#FE7674` | **4,75:1** | 5,84:1 | 6,06:1 |
| (không dùng) đỏ gốc | `#FF5555` | 3,94:1 | 4,84:1 | — |

Cách tính, để làm lại được:

1. Lấy màu phía sau là `#F8F8F2` nguyên chất. Lớp phủ: `#191A21` × 0,6 + màu đó × 0,4.
2. Tăng màu 1,7 lần bằng ma trận `_saturate` trong `glass_panel.dart`; làm mờ một mảng đều màu thì không đổi gì.
3. Lớp kính: `#21222C` × 0,78 + kết quả × 0,22, ra `#33343C`. Làm tròn từng kênh sau mỗi bước, bỏ qua bóng (bóng chỉ làm nền tối thêm).
4. Tương phản theo WCAG 2: (L sáng + 0,05) / (L tối + 0,05), L là độ sáng tương đối sRGB.

Thử `#F8F8F2` và 11 màu khác của app ở bước 1: không màu nào cho nền sáng hơn `#33343C`. `#24252F` là chỗ sáng nhất của nền bảng đo ở B60. Cột cuối đọc điểm ảnh sát trên và sát dưới câu, app dựng với đúng các màu này, Segoe UI thật: năm cỡ cửa sổ 350 × 470 tới 1920 × 1080, bốn trạng thái (giá, chưa có dữ liệu, lỗi, đang tải), cả hai bảng, chữ 100%.

Vì sao pha 20%:

| Phần `#F8F8F2` | Mã | Xấu nhất | Nhận xét |
| --- | --- | --- | --- |
| 14% | `#FE6C6B` | 4,46:1 | không đạt |
| 16% | `#FE6F6E` | 4,55:1 | đạt sát ngưỡng |
| **20%** | `#FE7674` | 4,75:1 | dư 0,25, vẫn rõ là đỏ |
| 30% | `#FD8684` | 5,26:1 | ngả hồng nhạt |

So với cam `#FFB86C` của `Warning`: sắc độ 1° so với 31°, độ lệch màu CIEDE2000 là 27,9 (đỏ gốc: khoảng 30). So với hồng `#FF79C6` của ETH: 20,6. Màu không phải dấu hiệu duy nhất: ngăn đang chọn và chính câu chữ đã nói mức nào.

### Bàn phím và trình đọc màn hình

Không đổi. Màu không được đọc lên; tên ngăn và câu mô tả đủ nghĩa.

### Cỡ chữ lớn (tới 225%)

Không đổi. Câu xuống dòng thì mọi dòng cùng màu.

### Người dùng quyết

Không có điểm nào chờ. Màu theo mức, việc tô cả câu và đổi tức thì: người dùng chốt ngày 2026-12-29 trong F18; mã đỏ F18 giao cho bản này. Khác mockup F16 (câu màu `#F8F8F2`) là do F18.
