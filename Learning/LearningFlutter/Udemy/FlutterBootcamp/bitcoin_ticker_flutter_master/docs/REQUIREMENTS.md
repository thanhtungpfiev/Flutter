# Yêu cầu — bitcoin_ticker

Tài liệu này chốt app phải làm gì và đạt ngưỡng nào. Kiến trúc nằm ở [ARCHITECTURE.md](ARCHITECTURE.md), việc cần làm nằm ở [BACKLOG.md](BACKLOG.md).

## 1. Mục đích và phạm vi

App desktop một màn hình, hiển thị giá BTC, ETH, LTC theo một loại tiền pháp định do người dùng chọn. Dữ liệu lấy từ CoinGecko `GET /api/v3/simple/price`, không cần API key.

Project này đồng thời là **app mẫu**: quy trình và bộ tài liệu ở đây sẽ được rút thành template cho các app khác trong repo.

| Trong phạm vi | Ngoài phạm vi |
| --- | --- |
| Windows desktop | Android, iOS, macOS, Web |
| Xem giá hiện tại của 3 coin | Biểu đồ, lịch sử giá, cảnh báo giá |
| 21 loại tiền trong `currenciesList` | Người dùng tự thêm coin hoặc loại tiền |
| Giao diện tiếng Anh | Đa ngôn ngữ |
| Lưu cục bộ trên máy | Tài khoản, đồng bộ giữa các máy |

## 2. Yêu cầu chức năng

Mỗi yêu cầu có tiêu chí chấp nhận kiểm được bằng test tự động.

### Đã có

| Mã | Yêu cầu | Tiêu chí chấp nhận |
| --- | --- | --- |
| F1 | Xem giá 3 coin theo loại tiền đang chọn | Mỗi coin một thẻ gồm tên coin, mã, giá dạng `46,942.50` và mã loại tiền, tách riêng nhau; số thập phân theo từng loại tiền; có phân cách hàng nghìn |
| F2 | Đổi loại tiền | Chọn trong bảng chọn loại tiền thì tải lại giá; kết quả của loại tiền cũ về muộn không ghi đè loại tiền mới |
| F3 | Biết app đang tải | Thanh tiến trình trên thanh đáy; nút Refresh bị tắt trong lúc tải |
| F4 | Tải lại thủ công | Nút Refresh trên thanh đáy; nút Retry trên thông báo lỗi |
| F5 | Thông báo lỗi dễ hiểu | Đúng bảng message ở mục 5 của ARCHITECTURE.md; không bao giờ hiện status code hay `e.toString()` |
| F6 | Nhớ loại tiền đã chọn | Mở lại app thì nút loại tiền và giá dùng loại tiền lần trước. Giá trị đã lưu không nằm trong `currenciesList` thì dùng `defaultCurrency`. Lưu thất bại không chặn việc xem giá |
| F7 | Hiện giá đã lưu | Mỗi lần tải thành công thì lưu giá kèm thời điểm, theo từng loại tiền. Mở app hoặc đổi loại tiền: nếu có giá đã lưu thì hiện ngay kèm nhãn giờ (F12), rồi thay bằng giá mới khi tải xong. Tải lỗi thì giữ giá đã lưu và nhãn. Tải lại cùng loại tiền khi đang có giá (Refresh, Retry): giá ở nguyên trên thẻ trong lúc tải. Chưa từng tải được thì hiện `?` như hiện tại. Dữ liệu lưu bị hỏng thì coi như không có |
| F8 | Tự làm mới giá | Tự tải lại mỗi 60 giây khi app đang mở. Không bao giờ có hai request chạy cùng lúc. Bấm Refresh hoặc đổi loại tiền thì đếm lại từ đầu; mở bảng chọn loại tiền cũng đếm lại từ đầu, để app không tự làm mới trong lúc người dùng đang chọn. Lần tự làm mới bị lỗi thì giữ giá đang hiện, **không** bật thông báo lỗi; chỉ lỗi do người dùng chủ động (mở app, Refresh, Retry, đổi loại tiền) mới bật thông báo lỗi. Timer dừng khi Cubit đóng |
| F9 | Khóa chọn loại tiền khi đang tải | Trong lúc tải (thanh tiến trình đang chạy), nút loại tiền bị tắt giống nút Refresh: mờ đi, vẫn hiện loại tiền đang tải, bấm vào không mở bảng chọn. Tải xong, dù thành công hay lỗi, nút bật lại. Tiêu chí của F2 (kết quả của loại tiền cũ về muộn không ghi đè) vẫn giữ |
| F10 | Không còn thông báo lỗi cũ khi tải lại | Ngay khi bắt đầu một lần tải mới (Refresh, Retry, đổi loại tiền hay tự làm mới của F8), thông báo lỗi đang hiện bị ẩn. Khi đang có một request chạy, mọi yêu cầu tải khác bị bỏ qua, không có request thứ hai. Như bản 1.0.0, thông báo lỗi (có nút Retry) không tự ẩn theo thời gian: nó ở lại cho tới khi người dùng bấm Retry hoặc một lần tải mới bắt đầu |
| F11 | Kích thước cửa sổ tối thiểu | Windows không cho kéo cửa sổ nhỏ hơn một kích thước tối thiểu. `architect` đo con số (rộng × cao) trên app thật và ghi vào ARCHITECTURE.md. Ở đúng kích thước đó: ba thẻ giá và thanh đáy nằm trọn trong cửa sổ, không cần cuộn; chuỗi giá dài nhất trong 21 loại tiền (ví dụ BTC theo `RUB`) không bị cắt và không xuống dòng; bảng chọn loại tiền mở được và chọn được. Kích thước lúc mở app (1280 × 720) không đổi. Bố cục được kiểm bằng widget test ở đúng kích thước tối thiểu; giới hạn kéo cửa sổ được kiểm bằng ca thủ công |
| F12 | Luôn hiện giờ của giá | Trên thẻ có giá thì luôn có nhãn ghi giá đó được tải lúc nào, ở mọi trạng thái (tải xong, đang tải, tải lỗi, giá lấy từ bản lưu); thẻ hiện `?` thì không có nhãn. Nhãn nằm trên thanh đáy, cạnh nút Refresh, có ngày, giờ, phút, giây theo giờ của máy (24 giờ) và múi giờ của máy viết theo độ lệch GMT, dạng `Prices from 24 Dec, 14:05:32 GMT+7` (múi giờ lẻ thì `GMT+5:30`); ở kích thước cửa sổ tối thiểu (F11) không vừa thì tách nhãn thành hai dòng (`Prices from 24 Dec,` và `14:05:32 GMT+7`), giữ đủ chữ. Mỗi lần tải thành công (mở app, Refresh, Retry, đổi loại tiền, tự làm mới), nhãn đổi sang giờ của lần tải đó cùng lúc với giá, kể cả khi con số không đổi. Đổi loại tiền thì nhãn theo giá của loại tiền mới. Nhãn có màu bình thường khi giá đến từ lần tải gần nhất; có màu cảnh báo khi giá lấy từ bản lưu hoặc lần tải gần nhất bị lỗi. Trong lúc tải lại cùng loại tiền, giờ và màu của nhãn giữ nguyên tới khi có kết quả. Cả hai màu có độ tương phản với nền kính, kể cả khi phía sau là chỗ sáng nhất, từ 4,5:1 trở lên; màu cảnh báo đi kèm hình tam giác. Nhãn và nút Refresh không bị cắt ở kích thước cửa sổ tối thiểu |

### Giai đoạn 2b (chưa làm)

Mockup người dùng đã chọn ngày 2026-12-25: [hướng A](design/mockups/F13-dracula-glass.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](design/mockups/F13-dracula-glass.png). Mockup minh họa phong cách; chỗ nào lệch thì bảng dưới là chuẩn.

| Mã | Yêu cầu | Tiêu chí chấp nhận |
| --- | --- | --- |
| F13 | Giao diện Dracula + kính | Xem các nhóm tiêu chí ngay dưới bảng |

Tiêu chí của F13:

- **Màu**: mọi màu lấy từ bảng Dracula (`#282A36`, `#21222C`, `#191A21`, `#44475A`, `#F8F8F2`, `#BD93F9`, `#FF79C6`, `#8BE9FD`, `#50FA7B`, `#FFB86C`, `#FF5555`) hoặc pha từ các màu đó. BTC, ETH, LTC mỗi coin một màu nhận diện: tím, hồng, xanh cyan. Mọi chữ có tương phản từ 4,5:1 trở lên, kể cả chữ trên kính khi phía sau là chỗ sáng nhất có thể; phần tử đang bị khóa không tính.
- **Thẻ giá**: mỗi coin một thẻ, nền đặc, gồm tên coin (`Bitcoin`), mã (`BTC`), giá và mã loại tiền, tách riêng nhau; giá là chữ lớn nhất trên thẻ. Chưa có giá thì chỗ giá hiện `?`. Định dạng số như F1. Có hình ký hiệu coin trang trí, trình đọc màn hình bỏ qua hình này.
- **Bố cục**: ba cột khi chuỗi giá dài nhất của F11 (`99,999,999.99`) nằm trọn một dòng trong cột ở cỡ chữ giá lớn; hẹp hơn thì ba hàng. `ui-designer` đo ngưỡng (ước tính 1160 px) và ghi vào UI_GUIDELINES.md. Mọi tiêu chí của F11 vẫn đúng ở 350 × 470. Nội dung cao hơn cửa sổ thì cuộn được, và cuộn tới cuối thì thanh đáy không che thẻ nào.
- **Thanh đáy**: một thanh kính nổi sát đáy, luôn thấy, gồm nút loại tiền, nhãn giờ của F12 và nút Refresh; thanh tiến trình của F3 nằm trên thanh này. Trong cửa sổ không còn `AppBar` và dòng `Coin Ticker`; tên app chỉ ở thanh tiêu đề Windows. Khi nhãn mang màu cảnh báo thì có thêm một dấu hiệu không phải màu (biểu tượng hoặc hình dạng khác lúc bình thường).
- **Bảng chọn loại tiền**: bấm nút loại tiền thì mở bảng kính ngay trên thanh đáy, hiện đủ 21 mã cùng lúc, không cuộn, kể cả ở 350 × 470; mã đang dùng được tô màu. Đóng khi chọn xong, bấm ra ngoài, bấm lại nút, hoặc Esc; ba cách sau không đổi loại tiền và không tải lại. Bàn phím: Tab tới nút, Enter mở, phím mũi tên di chuyển giữa các mã, Enter chọn; luôn thấy rõ đang đứng ở mã nào. Khóa khi đang tải như F9; mở bảng thì đếm lại 60 giây như F8.
- **Thông báo lỗi**: một thanh kính ngay trên thanh đáy, có câu lỗi và nút `Retry`; không che giá trên thẻ nào và không che thanh đáy, ở mọi cỡ cửa sổ từ 350 × 470. Câu chữ như F5, lúc hiện và lúc ẩn như F8 và F10.
- **Kính**: chỉ thanh đáy, bảng chọn và thông báo lỗi là kính (nền mờ nhìn xuyên thấy màu phía sau, có viền sáng), làm bằng `BackdropFilter` của Flutter. Không thêm package, không mô phỏng khúc xạ.

F13 đổi cách hiển thị của các yêu cầu đã có, người dùng duyệt ngày 2026-12-25. Mục backlog nào đổi hành vi thì sửa dòng tương ứng trong bảng "Đã có" ở cùng commit:

| Yêu cầu | Đang ghi | Thành |
| --- | --- | --- |
| F1 | Thẻ dạng `1 BTC = 46,942.50 USD` | Tên coin, mã, giá, loại tiền tách riêng |
| F2, F9 | Dropdown | Nút loại tiền và bảng chọn; quy tắc khóa giữ nguyên |
| F3, F4 | Thanh tiến trình dưới `AppBar`; Refresh trên `AppBar`; Retry trên SnackBar | Cả hai trên thanh đáy; Retry trên thông báo kính |
| F11 | Ba thẻ và dropdown nằm trọn trong cửa sổ | Ba thẻ và thanh đáy; con số 350 × 470 không đổi |
| F12 | Nhãn trên `AppBar`, tương phản tính với nền `AppBar`, tên app không bị cắt | Nhãn trên thanh đáy, tương phản tính với kính, không còn tên app; câu chữ, cách tách hai dòng và quy tắc đổi màu giữ nguyên |

Cố ý không làm trong F13: giao diện sáng hay chọn theme, biểu đồ, % thay đổi 24 giờ, gõ chữ để nhảy tới loại tiền, đổi cỡ mở app (1280 × 720).

## 3. Yêu cầu phi chức năng

### Hiệu năng

- Một lần làm mới = đúng **một** request HTTP cho cả 3 coin.
- Tự làm mới không nhanh hơn 60 giây một lần; không có request chồng nhau.
- Timeout request: 30 giây (lý do ở ARCHITECTURE.md mục 7).
- Không rebuild thừa đo được: chỉ tối ưu (`buildWhen`, `BlocSelector`) khi có số đo.

### Bảo mật

- Chỉ gọi HTTPS. Không có secret, API key hay token trong code và trong git.
- Mọi dữ liệu từ ngoài vào (response API, dữ liệu đã lưu trên máy) phải được kiểm tra kiểu tường minh trước khi dùng, không ép kiểu `as` trực tiếp.
- Message cho người dùng không chứa chi tiết kỹ thuật (stack trace, tên exception, URL, status code).
- Chỉ lưu cục bộ dữ liệu không nhạy cảm: loại tiền đã chọn, giá và thời điểm tải.
- Dependency: không thêm package khi chưa cần; `fvm flutter pub outdated` không có bản major bị bỏ lỡ mà không ghi lý do.

### Dễ kiểm thử

- Mọi dependency (HTTP client, timeout, đồng hồ, timer, kho lưu trữ) được truyền qua constructor, test thay được mà không cần `get_it`.
- Viết test trước khi viết code (đỏ → xanh) cho mọi thay đổi hành vi.
- Độ phủ dòng của `domain` + `data` từ **90%** trở lên. File trong hai thư mục này không xuất hiện trong file lcov của báo cáo được bỏ qua nếu thuần khai báo (interface trừu tượng, hằng số `const`); file vắng mặt khác làm cổng đỏ, bất kể tỉ lệ.
- Mỗi lớp có test; thư mục `test/` mirror `lib/`.

### Dễ bảo trì

- `fvm flutter analyze` không còn bất kỳ thông báo nào (kể cả `info`), với bộ lint nghiêm ở `analysis_options.yaml`.
- `fvm dart format --set-exit-if-changed .` không đổi file nào.
- Phiên bản Flutter được ghim cụ thể trong `.fvmrc`, không dùng channel trôi.
- Thay đổi cấu trúc hoặc hành vi thì cập nhật ARCHITECTURE.md trong cùng commit.

### Dễ mở rộng

- `domain` không import `flutter`, `http`, package lưu trữ, hay bất cứ thứ gì trong `data` và `presentation`.
- Thêm nguồn dữ liệu, cache hay nhà cung cấp giá mới không phải sửa `domain` và `presentation` (trừ khi yêu cầu hiển thị thay đổi).
- Không thêm tầng, interface hay pattern khi chưa có nhu cầu thật (xem nguyên tắc ở AUDIT_CHECKLIST.md).

## 4. Cổng chất lượng

Một lệnh duy nhất, chạy từ thư mục project, phải xanh trước mỗi commit:

```bash
bash tool/check.sh
```

Lệnh này chạy lần lượt: kiểm tra format, `analyze` (coi `info` là lỗi), test unit + widget kèm coverage, test integration kèm coverage, rồi kiểm tra độ phủ dòng của `domain` + `data` theo hai báo cáo: unit + widget ít nhất 90%, integration ít nhất 70%.
