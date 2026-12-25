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
| F1 | Xem giá 3 coin theo loại tiền đang chọn | Mỗi coin một thẻ dạng `1 BTC = 46,942.50 USD`; số thập phân theo từng loại tiền; có phân cách hàng nghìn |
| F2 | Đổi loại tiền | Chọn trong dropdown thì tải lại giá; kết quả của loại tiền cũ về muộn không ghi đè loại tiền mới |
| F3 | Biết app đang tải | Thanh tiến trình dưới `AppBar`; nút Refresh bị tắt trong lúc tải |
| F4 | Tải lại thủ công | Nút Refresh trên `AppBar`; nút Retry trên SnackBar lỗi |
| F5 | Thông báo lỗi dễ hiểu | Đúng bảng message ở mục 5 của ARCHITECTURE.md; không bao giờ hiện status code hay `e.toString()` |
| F9 | Khóa chọn loại tiền khi đang tải | Trong lúc tải (thanh tiến trình đang chạy), dropdown loại tiền bị tắt giống nút Refresh: hiện xám, vẫn hiện loại tiền đang tải, bấm vào không mở danh sách. Tải xong, dù thành công hay lỗi, dropdown bật lại. Tiêu chí của F2 (kết quả của loại tiền cũ về muộn không ghi đè) vẫn giữ |
| F10 | Không còn thông báo lỗi cũ khi tải lại | Ngay khi bắt đầu một lần tải mới (Refresh, Retry, đổi loại tiền hay tự làm mới của F8), SnackBar lỗi đang hiện bị ẩn. Khi đang có một request chạy, mọi yêu cầu tải khác bị bỏ qua, không có request thứ hai. Như bản 1.0.0, SnackBar lỗi (có nút Retry) không tự ẩn theo thời gian: nó ở lại cho tới khi người dùng bấm Retry hoặc một lần tải mới bắt đầu |
| F11 | Kích thước cửa sổ tối thiểu | Windows không cho kéo cửa sổ nhỏ hơn một kích thước tối thiểu. `architect` đo con số (rộng × cao) trên app thật và ghi vào ARCHITECTURE.md. Ở đúng kích thước đó: ba thẻ giá và dropdown nằm trọn trong cửa sổ, không cần cuộn; chuỗi giá dài nhất trong 21 loại tiền (ví dụ BTC theo `RUB`) không bị cắt và không xuống dòng; dropdown mở được và chọn được. Kích thước lúc mở app (1280 × 720) và cách hiển thị khi phóng to (F1) không đổi. Bố cục được kiểm bằng widget test ở đúng kích thước tối thiểu; giới hạn kéo cửa sổ được kiểm bằng ca thủ công |

### Giai đoạn 2 (chưa làm)

| Mã | Yêu cầu | Tiêu chí chấp nhận |
| --- | --- | --- |
| F6 | Nhớ loại tiền đã chọn | Mở lại app thì dropdown và giá dùng loại tiền lần trước. Giá trị đã lưu không nằm trong `currenciesList` thì dùng `defaultCurrency`. Lưu thất bại không chặn việc xem giá |
| F7 | Hiện giá đã lưu | Mỗi lần tải thành công thì lưu giá kèm thời điểm, theo từng loại tiền. Mở app hoặc đổi loại tiền: nếu có giá đã lưu thì hiện ngay kèm nhãn giờ (F12), rồi thay bằng giá mới khi tải xong. Tải lỗi thì giữ giá đã lưu và nhãn. Tải lại cùng loại tiền khi đang có giá (Refresh, Retry): giá ở nguyên trên thẻ trong lúc tải. Chưa từng tải được thì hiện `?` như hiện tại. Dữ liệu lưu bị hỏng thì coi như không có |
| F8 | Tự làm mới giá | Tự tải lại mỗi 60 giây khi app đang mở. Không bao giờ có hai request chạy cùng lúc. Bấm Refresh hoặc đổi loại tiền thì đếm lại từ đầu; mở danh sách loại tiền cũng đếm lại từ đầu, để app không tự làm mới trong lúc người dùng đang chọn. Lần tự làm mới bị lỗi thì giữ giá đang hiện, **không** bật SnackBar; chỉ lỗi do người dùng chủ động (mở app, Refresh, Retry, đổi loại tiền) mới bật SnackBar. Timer dừng khi Cubit đóng |
| F12 | Luôn hiện giờ của giá | Trên thẻ có giá thì luôn có nhãn ghi giá đó được tải lúc nào, ở mọi trạng thái (tải xong, đang tải, tải lỗi, giá lấy từ bản lưu); thẻ hiện `?` thì không có nhãn. Nhãn nằm trên `AppBar`, cạnh nút Refresh, có ngày, giờ, phút, giây theo giờ của máy (24 giờ) và múi giờ của máy viết theo độ lệch GMT, dạng `Prices from 24 Dec, 14:05:32 GMT+7` (múi giờ lẻ thì `GMT+5:30`); ở kích thước cửa sổ tối thiểu (F11) không vừa thì tách nhãn thành hai dòng (`Prices from 24 Dec,` và `14:05:32 GMT+7`), giữ đủ chữ. Mỗi lần tải thành công (mở app, Refresh, Retry, đổi loại tiền, tự làm mới), nhãn đổi sang giờ của lần tải đó cùng lúc với giá, kể cả khi con số không đổi. Đổi loại tiền thì nhãn theo giá của loại tiền mới. Nhãn có màu bình thường khi giá đến từ lần tải gần nhất; có màu cảnh báo khi giá lấy từ bản lưu hoặc lần tải gần nhất bị lỗi. Trong lúc tải lại cùng loại tiền, giờ và màu của nhãn giữ nguyên tới khi có kết quả. Cả hai màu có độ tương phản với nền `AppBar` từ 4,5:1 trở lên. Nhãn, tên app và nút Refresh không bị cắt ở kích thước cửa sổ tối thiểu |

Thứ tự làm giai đoạn 2, phát hành thành 1.2.0: F6 → F7 → F8 → F12 (F6 nhỏ nhất và đưa lớp lưu trữ cục bộ vào trước; F8 dựa trên hành vi giữ giá cũ của F7; F12 mở rộng nhãn giờ của F7).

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
