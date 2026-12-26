# Mở bảng chọn loại tiền thì trình đọc màn hình không thấy bảng, terminal in lỗi `ui::AXTree`

- Ngày: 2026-12-26 · Phát hiện bởi: người dùng, đọc terminal lúc chạy sanity B43 · Mức độ: Medium
- Yêu cầu bị ảnh hưởng: F13 (bảng chọn loại tiền). Chưa phát hành.

## 1. Triệu chứng

Chạy `fvm flutter run -d windows`, mở bảng chọn thì terminal in lặp lại, số thay đổi theo từng lần mở:

```text
[ERROR:flutter/shell/platform/common/accessibility_bridge.cc(114)] Failed to update ui::AXTree, error: 16 will not be in the tree and is not the new root
```

Trên màn hình không thấy gì sai; cả năm ca sanity đều đạt. Mong đợi: không có lỗi, và trình đọc màn hình đọc được 21 mã.

## 2. Cách tái hiện

Windows 11, Flutter 3.50.1, bản debug, có mạng. Engine chỉ dựng cây accessibility khi có một chương trình hỏi tới (trình đọc màn hình, công cụ tự động hoá), nên không phải máy nào cũng thấy lỗi.

1. Mở app, dùng một client MSAA (`AccessibleObjectFromWindow` trên cửa sổ con `FLUTTERVIEW`) đọc tên mọi phần tử.
2. Cũng bằng client đó, bấm nút `Currency AUD` (`accDoDefaultAction`), đọc lại.

Trước khi sửa: 2 lỗi `AXTree`, client đọc được 0/21 mã và vẫn thấy cây cũ. Client UI Automation của .NET không nhìn vào trong được (chỉ thấy `FLUTTERVIEW`), nên phải dùng MSAA.

## 3. Giả thuyết và thí nghiệm

Test thăm dò ghi lại mọi `SemanticsUpdate` và đếm node không nối được về gốc, chạy ở bề rộng 1264 và 350.

| # | Giả thuyết | Thí nghiệm | Kết quả | Kết luận |
| --- | --- | --- | --- | --- |
| 1 | Lỗi có sẵn từ trước B43 | Chạy trên code B42 | 0 node lạc | Sai, do B43 |
| 2 | Tooltip `Refresh` nằm trong `OverlayPortal` của bảng nên hai định danh bị gộp ([flutter#197194](https://github.com/flutter/flutter/issues/197194)) | Cho nút Refresh node riêng; cho cả thanh đáy node riêng | Vẫn 24 node lạc, và chỉ lúc mở bảng, không phải lúc hiện tooltip | Sai |
| 3 | `ModalBarrier` che semantics của thanh đáy, là "cha" của bảng | Thay bằng `GestureDetector` | 0 node lạc | Đúng |

Lần thăm dò đầu cho số sai vì dữ liệu giả chỉ có giá BTC, màn hình dựng hỏng; phải đủ ba coin.

## 4. Nguyên nhân gốc

`ModalBarrier` bọc mình trong `BlockSemantics`: mọi thứ vẽ trước nó biến khỏi cây semantics. `OverlayPortal` lại treo bảng vào node của `child`, ở đây là `BottomBar`, và `BottomBar` nằm sau lớp chắn (`price_screen.dart`, `overlayChildBuilder`). Cha biến mất, cả bảng thành node không có đường về gốc. Engine Windows từ chối cập nhật đó, nên trình đọc màn hình kẹt ở cây cũ.

Test cũ không bắt được vì `getSemantics` đọc node của từng ô, và `currency_panel_test.dart` dựng bảng một mình, không có thanh đáy hay lớp chắn. Không test nào hỏi "đi từ gốc có tới được không".

## 5. Cách sửa và kiểm chứng

Trong `price_screen.dart`:

- `GestureDetector` trong suốt thay `ModalBarrier`, vẫn đóng bảng với chuột trái, phải, giữa; bỏ qua với trình đọc màn hình.
- Thanh đáy nay còn trong cây, nên trình đọc màn hình bấm được nút loại tiền khi bảng mở: bấm thì đóng bảng, đúng F13.
- Thông báo lỗi giữ chỗ dưới bảng bọc `ExcludeSemantics`: trước đây chính `ModalBarrier` che nó.

Đánh đổi: khi bảng mở, trình đọc màn hình vẫn đi tới được thẻ giá và Refresh.

Test bảo vệ, trong `price_screen_test.dart`: `lets a screen reader reach all 21 currencies` (đỏ trước khi sửa: `Actual: []`), `closes when a screen reader presses the button again` (đỏ trước khi sửa), `hides the error under the panel from a screen reader` (đỏ khi chưa có `ExcludeSemantics`).

Tái hiện lại bằng client MSAA trên bản build mới: 0 lỗi `AXTree`, đọc đủ 21 mã, bấm lại nút thì bảng đóng.

Người dùng chạy lại sanity ST-F2-01, ST-F13-03 bằng `fvm flutter run -d windows` ngày 2026-12-26: đạt, terminal không còn lỗi.

## 6. Nhìn lại

- Bản thiết kế và `tester` đều ghi "chưa thử trên cửa sổ Windows thật". Log của `flutter run` là chỗ duy nhất lộ ra lỗi.
- Tìm trên mạng ra ngay một lỗi Flutter khớp thông báo (giả thuyết 2) nhưng sai nguyên nhân. So với B42 trước giúp khoanh đúng thay đổi.

## 7. Đầu ra

- [x] Test tái hiện: `test/features/coin_rates/presentation/pages/price_screen_test.dart`
- [x] Bài học trong LESSONS.md
- [x] Test chặn cả lớp lỗi: `_reachableLabels` đi từ gốc cây như trình đọc màn hình, dùng lại được cho lớp nổi khác
- [x] Ca thủ công: không cần, chưa phát hành và người dùng bản zip không thấy terminal
- [x] Bảng lỗi ở ARCHITECTURE mục 5: không đổi, không có message mới
