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

Trang này cho biết app có gì và yêu cầu nào đang chờ. Tiêu chí chấp nhận của từng yêu cầu nằm trong [requirements/](requirements/), chia theo chủ đề; mỗi tiêu chí kiểm được. Tài liệu khác ghi "REQUIREMENTS" là nói cả trang này lẫn các file đó.

| Mã | Yêu cầu | Trạng thái | Tiêu chí |
| --- | --- | --- | --- |
| F1 | Xem giá BTC, ETH, LTC theo loại tiền đang chọn | Có từ 1.0.0 | [prices](requirements/prices.md#f1--xem-giá-3-coin-theo-loại-tiền-đang-chọn) |
| F2 | Đổi loại tiền | Có từ 1.0.0 | [currency](requirements/currency.md#f2--đổi-loại-tiền) |
| F3 | Biết app đang tải | Có từ 1.0.0 | [prices](requirements/prices.md#f3--biết-app-đang-tải) |
| F4 | Tải lại bằng Refresh và Retry | Có từ 1.0.0 | [prices](requirements/prices.md#f4--tải-lại-thủ-công) |
| F5 | Thông báo lỗi dễ hiểu | Có từ 1.0.0 | [prices](requirements/prices.md#f5--thông-báo-lỗi-dễ-hiểu) |
| F6 | Mở lại app vẫn dùng loại tiền lần trước | Có từ 1.2.0 | [currency](requirements/currency.md#f6--nhớ-loại-tiền-đã-chọn) |
| F7 | Hiện giá đã lưu khi mở app hoặc khi tải lỗi | Có từ 1.2.0 | [prices](requirements/prices.md#f7--hiện-giá-đã-lưu) |
| F8 | Tự làm mới giá mỗi 60 giây | Có từ 1.2.0 | [prices](requirements/prices.md#f8--tự-làm-mới-giá) |
| F9 | Khóa chọn loại tiền khi đang tải | Có từ 1.1.0 | [currency](requirements/currency.md#f9--khóa-chọn-loại-tiền-khi-đang-tải) |
| F10 | Ẩn thông báo lỗi cũ khi tải lại | Có từ 1.1.0 | [prices](requirements/prices.md#f10--không-còn-thông-báo-lỗi-cũ-khi-tải-lại) |
| F11 | Kích thước cửa sổ tối thiểu | Có từ 1.1.0 | [appearance](requirements/appearance.md#f11--kích-thước-cửa-sổ-tối-thiểu) |
| F12 | Luôn hiện giờ của giá | Có từ 1.2.0 | [prices](requirements/prices.md#f12--luôn-hiện-giờ-của-giá) |
| F13 | Giao diện Dracula, kính | Có từ 1.3.0 | [appearance](requirements/appearance.md#f13--giao-diện-dracula--kính) |
| F14 | Chọn giao diện Sáng, Tối hoặc theo hệ thống | Có từ 1.4.0 | [appearance](requirements/appearance.md#f14--chọn-giao-diện-sáng-tối-hoặc-theo-hệ-thống) |
| F15 | Ghi log ra file để chẩn đoán lỗi | Có từ 1.4.0 | [settings-and-log](requirements/settings-and-log.md#f15--ghi-log-ra-file-để-chẩn-đoán-lỗi) |
| F16 | Bảng cài đặt và chọn mức log | Có từ 1.4.0 | [settings-and-log](requirements/settings-and-log.md#f16--bảng-cài-đặt-và-chọn-mức-log) |
| F17 | Log ghi vị trí trong mã nguồn, console có màu theo mức | Có từ 1.4.0 | [settings-and-log](requirements/settings-and-log.md#f17--log-ghi-vị-trí-trong-mã-nguồn-console-có-màu-theo-mức) |
| F18 | Tối nền phía sau bảng `Settings` và `Console log level` | Có từ 1.4.0 | [settings-and-log](requirements/settings-and-log.md#f18--tối-nền-phía-sau-bảng-settings-và-console-log-level) |

Yêu cầu đang chờ có thể đổi một yêu cầu đã có. Khi đó mục của nó có bảng "Đang ghi → Thành"; mục backlog nào đổi hành vi thì sửa tiêu chí cũ ở cùng commit. Bảng được bỏ ở bước `/release tag`, sau khi mọi dòng của nó đã áp dụng.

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
- Chỉ lưu cục bộ dữ liệu không nhạy cảm: loại tiền đã chọn, giá và thời điểm tải, giao diện đã chọn (F14), mức log đã chọn của file và của console (F16), và log chẩn đoán theo F15; log chỉ nằm trên máy, app không tự gửi đi.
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
