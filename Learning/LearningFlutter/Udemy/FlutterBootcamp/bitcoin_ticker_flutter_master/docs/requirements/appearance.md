# Yêu cầu: Giao diện

Cỡ cửa sổ, phong cách, Sáng và Tối. Trạng thái của từng yêu cầu ở [REQUIREMENTS.md](../REQUIREMENTS.md) mục 2.

## F11 — Kích thước cửa sổ tối thiểu

- Windows không cho kéo cửa sổ nhỏ hơn một kích thước tối thiểu.
- `architect` đo con số (rộng × cao) trên app thật và ghi vào ARCHITECTURE.md.
- Ở đúng kích thước đó:
  - Nút cài đặt, ba thẻ giá và thanh đáy nằm trọn trong cửa sổ, không cần cuộn.
  - Chuỗi giá dài nhất trong 21 loại tiền (ví dụ BTC theo `RUB`) không bị cắt và không xuống dòng.
  - Bảng chọn loại tiền mở được và chọn được.
- Kích thước lúc mở app (1280 × 720) không đổi.
- Bố cục được kiểm bằng widget test ở đúng kích thước tối thiểu.
- Giới hạn kéo cửa sổ được kiểm bằng ca thủ công.

## F13 — Giao diện Dracula + kính

Mockup người dùng đã chọn ngày 2026-12-25: [hướng A](../design/mockups/F13-dracula-glass.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](../design/mockups/F13-dracula-glass.png). Mockup minh họa phong cách; chỗ nào lệch thì các tiêu chí dưới là chuẩn.

- **Màu** (bản Tối; bản Sáng theo F14)
  - Mọi màu lấy từ bảng Dracula (`#282A36`, `#21222C`, `#191A21`, `#44475A`, `#F8F8F2`, `#BD93F9`, `#FF79C6`, `#8BE9FD`, `#50FA7B`, `#FFB86C`, `#FF5555`) hoặc pha từ các màu đó.
  - BTC, ETH, LTC mỗi coin một màu nhận diện: tím, hồng, xanh cyan.
  - Mọi chữ có tương phản từ 4,5:1 trở lên, kể cả chữ trên kính khi phía sau là chỗ sáng nhất có thể; phần tử đang bị khóa không tính.
- **Thẻ giá**
  - Mỗi coin một thẻ, nền đặc, gồm tên coin (`Bitcoin`), mã (`BTC`), giá và mã loại tiền, tách riêng nhau; giá là chữ lớn nhất trên thẻ.
  - Chưa có giá thì chỗ giá hiện `?`.
  - Định dạng số như F1.
  - Có hình ký hiệu coin trang trí, trình đọc màn hình bỏ qua hình này.
- **Bố cục**
  - Ba cột khi chuỗi giá dài nhất của F11 (`99,999,999.99`) nằm trọn một dòng trong cột ở cỡ chữ giá lớn; hẹp hơn thì ba hàng.
  - `ui-designer` đo ngưỡng (ước tính 1160 px) và ghi vào UI_GUIDELINES.md.
  - Mọi tiêu chí của F11 vẫn đúng ở 350 × 470.
  - Nội dung cao hơn cửa sổ thì cuộn được, và cuộn tới cuối thì thanh đáy không che thẻ nào.
- **Thanh đáy**
  - Một thanh kính nổi sát đáy, luôn thấy, gồm nút loại tiền, nhãn giờ của F12 và nút Refresh; thanh tiến trình của F3 nằm trên thanh này.
  - Trong cửa sổ không còn `AppBar` và dòng `Coin Ticker`; tên app chỉ ở thanh tiêu đề Windows.
  - Khi nhãn mang màu cảnh báo thì có thêm một dấu hiệu không phải màu (biểu tượng hoặc hình dạng khác lúc bình thường).
- **Bảng chọn loại tiền**
  - Bấm nút loại tiền thì mở bảng kính ngay trên thanh đáy, hiện đủ 21 mã cùng lúc, không cuộn, kể cả ở 350 × 470; mã đang dùng được tô màu.
  - Đóng khi chọn xong, bấm ra ngoài, bấm lại nút, hoặc Esc; ba cách sau không đổi loại tiền và không tải lại.
  - Bàn phím: Tab tới nút, Enter mở, phím mũi tên di chuyển giữa các mã, Enter chọn; luôn thấy rõ đang đứng ở mã nào.
  - Khóa khi đang tải như F9; mở bảng thì đếm lại 60 giây như F8.
- **Thông báo lỗi**: một thanh kính ngay trên thanh đáy, có câu lỗi và nút `Retry`; không che giá trên thẻ nào và không che thanh đáy, ở mọi cỡ cửa sổ từ 350 × 470. Câu chữ như F5, lúc hiện và lúc ẩn như F8 và F10.
- **Kính**: chỉ thanh đáy, bảng chọn, thông báo lỗi, bảng `Settings` và bảng `Console log level` (F16) là kính (nền mờ nhìn xuyên thấy màu phía sau, có viền: sáng ở bản Tối, sẫm ở bản Sáng), làm bằng `BackdropFilter` của Flutter. Không thêm package, không mô phỏng khúc xạ.

Cố ý không làm:

- Giao diện sáng hay chọn theme.
- Biểu đồ.
- % thay đổi 24 giờ.
- Gõ chữ để nhảy tới loại tiền.
- Đổi cỡ mở app (1280 × 720).

## F14 — Chọn giao diện Sáng, Tối hoặc theo hệ thống

Mockup người dùng đã chọn ngày 2026-12-27: [hướng B](../design/mockups/F14-theme.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](../design/mockups/F14-theme.png). Mockup này còn đúng về màu và hiệu ứng; ngày 2026-12-28 người dùng chuyển công tắc vào bảng `Settings`, xem [mockup F16](../design/mockups/F16-settings.html). Mockup chỉ minh họa; chỗ nào lệch thì các tiêu chí dưới là chuẩn.

- **Công tắc**
  - Ba ngăn `System`, `Light`, `Dark`, mỗi ngăn có hình và chữ, dưới nhãn `Theme` ở trên cùng trong bảng `Settings` của F16; ngăn đang chọn được tô nền.
  - Bấm một ngăn là đổi ngay, bảng vẫn mở.
  - Thêm phần này thì bảng vẫn nằm trọn trong cửa sổ như tiêu chí của F16.
- **Bàn phím và trình đọc màn hình**: như các ngăn mức log của F16.
- **Theo hệ thống**
  - Chọn `System` thì app theo chế độ ứng dụng của Windows (app mode).
  - Windows đổi chế độ trong lúc app mở thì app đổi theo trong vòng 1 giây, không cần mở lại.
  - Đang chọn `Light` hoặc `Dark` thì Windows đổi gì app cũng giữ nguyên.
- **Nhớ lựa chọn**
  - Mở lại app thì dùng lựa chọn lần trước, đúng ngay từ khung hình đầu tiên, không nháy qua giao diện khác.
  - Chưa từng chọn (cài mới hoặc nâng từ 1.3.0), hoặc giá trị đã lưu không đọc được hay không phải một trong ba lựa chọn, thì dùng `System`.
  - Lưu thất bại thì giao diện vẫn đổi cho tới khi đóng app, không hiện lỗi.
  - Loại tiền và giá đã lưu từ bản trước còn nguyên.
- **Bản Tối**: mọi màu giữ nguyên như F13 ở 1.3.0; chỉ thêm công tắc trong bảng `Settings` và lớp phủ phía sau hai bảng, theo F18.
- **Bản Sáng**
  - Mọi màu lấy từ Alucard Classic, bảng màu sáng chính thức của Dracula ([đặc tả](https://draculatheme.com/spec)): `#FFFBEB`, `#EFEDDC`, `#ECE9DF`, `#DEDCCF`, `#CECCC0`, `#BCBAB3`, `#CFCFDE`, `#1F1F1F`, `#6C664B`, `#644AC9`, `#A3144D`, `#036A96`, `#14710A`, `#A34D14`, `#846E15`, `#CB3A2A`, hoặc pha từ các màu đó.
  - Nền cửa sổ sáng hơn nền thẻ.
  - BTC, ETH, LTC giữ ba màu nhận diện tím, hồng, xanh cyan của bảng này.
  - Mọi chữ có tương phản từ 4,5:1 trở lên, kể cả chữ trên kính khi phía sau là chỗ tối nhất có thể; phần tử đang bị khóa không tính.
  - Bố cục, cỡ chữ và chất kính như bản Tối.
  - Nền phía sau bảng `Settings` và `Console log level` cũng tối đi, theo F18.
- **Chuyển màu**
  - Đổi giao diện, do bấm công tắc hay do Windows đổi, thì màu trong cửa sổ chuyển dần trong 200 mili giây.
  - Windows tắt hiệu ứng động (Animation effects) thì đổi ngay, không chuyển dần.
  - Lúc mở app không có hiệu ứng này.
  - Thanh tiêu đề không cần chuyển dần.
- **Thanh tiêu đề Windows**: tối khi app đang hiện bản Tối, sáng khi app đang hiện bản Sáng, kể cả khi trái với chế độ của Windows; đúng ngay lúc cửa sổ hiện ra, và đổi trong vòng 1 giây sau khi app đổi. Màu cụ thể là màu sáng, tối chuẩn của Windows.
- **Độc lập với việc tải giá**: đổi được ở mọi trạng thái, kể cả đang tải và đang có lỗi. Đổi giao diện không gửi request, không đếm lại 60 giây của F8, không ẩn thông báo lỗi, không đổi giá và nhãn giờ.

F14 đổi các dòng đã duyệt sau, người dùng duyệt ngày 2026-12-27. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| F12 | Tương phản của nhãn tính khi phía sau kính là chỗ sáng nhất | Bản Sáng tính với chỗ tối nhất |
| F13, Màu | Mọi màu lấy từ bảng Dracula | Chỉ áp dụng cho bản Tối; bản Sáng theo F14 |
| F13, Cố ý không làm | Giao diện sáng hay chọn theme | Bỏ khỏi danh sách |
| REQUIREMENTS mục 3, Bảo mật | Chỉ lưu loại tiền đã chọn, giá và thời điểm tải | Thêm giao diện đã chọn |

Cố ý không làm:

- Hẹn giờ đổi sáng, tối.
- Tự chọn màu hoặc thêm bảng màu.
- Phím tắt riêng.
- Hỗ trợ riêng cho chế độ High Contrast của Windows.
