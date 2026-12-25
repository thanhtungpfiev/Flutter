# B38 — F12: Luôn hiện giờ của giá

Yêu cầu: F12 (giữ F2, F7, F8, F10, F11) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không — đối chiếu WORKFLOW mục 3.2: không thêm hay nâng package, không thêm thư mục con, không sửa `lib/core/`; state, DI, cách xử lý lỗi và file lưu giữ nguyên, không có loại hạ tầng mới

## Quyết định đáng chú ý

- Thẻ có giá thì luôn có nhãn `Prices from 24 Dec, 14:05:32 GMT+7`, chữ 11 px, sát bên trái nút Refresh như hiện nay. Thẻ hiện `?` thì không có nhãn.
- Cửa sổ hẹp hơn 420 px thì nhãn tách thành hai dòng, giữ đủ chữ, canh phải: `Prices from 24 Dec,` và `14:05:32 GMT+7`. Từ 420 px trở lên, kể cả cỡ mở app 1280, nhãn là một dòng. *(Người dùng chọn.)*
- Màu bình thường là màu chữ sẵn có của thanh tiêu đề, `#E6E0E9`, tương phản 14,3:1. Màu cảnh báo là vàng hổ phách `#FFC107`, 11,4:1. *(Người dùng chọn.)*
- Mở app hoặc đổi loại tiền mà có giá đã lưu: nhãn màu cảnh báo trong lúc chờ, tải xong thì sang giờ mới và màu bình thường, đúng F12.
- Phần tải và lưu giá không đổi: từ F7, giá và giờ tải đã đi chung một gói, và app đã phân biệt được giá vừa tải với giá cũ. Chỉ sửa màn hình và hàm viết giờ.
- Đã loại: bỏ chữ `Prices from` khi hẹp (ở 11 px vẫn thiếu 1 px với `GMT+5:30`, phải giảm xuống 10 px); để chữ tự ngắt dòng (chỗ ngắt tuỳ bề rộng, có thể rơi vào giữa giờ và múi giờ); màu lỗi có sẵn của theme (`#F2B8B5`, khó phân biệt với màu bình thường); đăng ký múi giờ trong DI (một tham số có giá trị mặc định là đủ cho test).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `formatters/load_time_formatter.dart` | `git mv` từ `saved_time_formatter.dart`, sửa | `formatPricesFrom` nhận thêm `gmtOffset` và `twoLines`; thêm `machineGmtOffsetAt`. Tên file cũ sai nghĩa: nhãn nay có cả cho giá vừa tải |
| presentation | `pages/price_screen.dart` | sửa | `gmtOffsetAt` qua constructor. Có `snapshot` là có nhãn. `showsTime` thành `isFresh`: `Loaded` là `true`, `Loading` lấy `hasFreshPrices`, còn lại `false`. `twoLines` là `MediaQuery.sizeOf(context).width < MediaQuery.textScalerOf(context).scale(420)`. Nhãn: `textAlign: TextAlign.end`, cỡ 11, `letterSpacing: 0`, `height: 1.1`, màu `isFresh ? null : Colors.amber` (`null` là theo `AppBar`). Comment ghi lý do của 420, của `scale` và của 1.1 (mục số đo) |
| domain, data, cubit, state, DI, `main.dart` | — | không đổi | |

```dart
// How far the machine's clock is ahead of GMT at [time]; daylight saving changes it.
Duration machineGmtOffsetAt(DateTime time);
// "Prices from 24 Dec, 14:05:32 GMT+7"; with [twoLines], '\n' instead of the space after the date's comma.
String formatPricesFrom(DateTime loadedAt, {required Duration gmtOffset, bool twoLines = false});
const PriceScreen({super.key, this.gmtOffsetAt = machineGmtOffsetAt});
final Duration Function(DateTime time) gmtOffsetAt; // the machine's time zone, injected so tests can fix it
```

- Tách dòng bằng ký tự xuống dòng tường minh. Hai dạng chỉ khác nhau đúng một ký tự: dấu cách hay `\n` sau dấu phẩy.
- Ngày giờ và phần `GMT` cùng tính từ `gmtOffset`: lấy `loadedAt` theo UTC cộng `gmtOffset`, không gọi `toLocal()` trong `formatPricesFrom`. Độ lệch luôn có dấu: `GMT+0`, `GMT+7`, `GMT-3:30` (dấu `-` ASCII); giờ không đệm số 0, phút chỉ ghi khi khác 0.

## Luồng

Giờ của giá: response về → repository gọi `Clock` → `CoinRatesSnapshot.loadedAt` (UTC, có giây; file lưu cũng vậy) → `state.snapshot` → `PriceScreen` → nhãn. Giá và giờ nằm trong cùng một `snapshot` nên luôn đổi cùng lúc, kể cả khi con số không đổi.

| Tình huống | State | Giờ trên nhãn | Màu |
| --- | --- | --- | --- |
| Mở app, đổi loại tiền, chưa có giá đã lưu; hoặc tải lỗi mà không có giá | `Loading`, `Error` không có `snapshot` | không có nhãn | — |
| Mở app, đổi loại tiền, đọc được giá đã lưu | `Loading`, `hasFreshPrices` là `false` | lần tải đã lưu của loại tiền đó | cảnh báo |
| Tải xong, bằng bất kỳ cách nào | `Loaded` | lần tải này | bình thường |
| Tải lại cùng loại tiền ngay sau lần tải thành công | `Loading`, `hasFreshPrices` là `true` | giữ nguyên | giữ bình thường |
| Tải lỗi, kể cả lần tự làm mới lỗi im lặng | `Error` có `snapshot` | giữ nguyên | cảnh báo |
| Tải lại cùng loại tiền sau lỗi | `Loading`, `hasFreshPrices` là `false` | giữ nguyên | giữ cảnh báo |

## Bố cục và màu (số đo)

Đo bản thử trên engine Windows thật và bằng widget test với hai font thật; hai cách khớp nhau. Đủ 12 tháng, ngày hai chữ số, dài nhất là tháng 5. Tên app 143,7 px, hai lề 32, nút Refresh 40, nên ở cửa sổ 350 nhãn được tối đa 134,3 px.

| Dạng nhãn, 11 px | `GMT+7` | `GMT+5:30` | `GMT+12:45` (dài nhất) | Kết quả |
| --- | --- | --- | --- | --- |
| Hai dòng: `Prices from 28 May,` / `23:59:59 GMT…` | 95,4 / 80,0 | 95,4 / 94,3 | 95,4 / 100,2 | vừa ở 350, dư ít nhất 34,2 px |
| Một dòng | 178,4 | 192,7 | 198,6 | cần cửa sổ từ 415 px; ngưỡng 420, dư 5,7 px |

- **Chiều cao**: hai dòng cao 24 px, nằm ở y 16–40 trong 56 px của thanh tiêu đề. `AppBar` vẫn cao 60 px, màn hình vẫn không phải cuộn (F11).
- **Cỡ chữ Windows trên 100%, cửa sổ tối thiểu** (ngoài F11):

| Cỡ chữ | Tên app ở 350 px, `GMT+7` | Hai dòng cao (chỗ có 56 px) | Tên app đọc trọn khi cửa sổ rộng từ |
| --- | --- | --- | --- |
| tới 115% | trọn | 28 | 350 |
| 125% | rút gọn bằng `…`, thiếu 18 px | 30 | 371 |
| 150% | rút gọn | 36 | 408 |
| 225% (lớn nhất) | chỉ còn emoji và `…` | 54, không bị cắt | 480 |

- **Vì sao `height: 1.1`**: khoảng dòng mặc định (1,43) cần 62 px ở 200% và 70 px ở 225%, quá 56 px; ở 225% dòng giờ bị cắt ngang giữa chữ số. **Vì sao ngưỡng nhân theo cỡ chữ**: ngưỡng cố định 420 thì ở 225%, cửa sổ rộng 420, nhãn một dòng đẩy nút Refresh ra ngoài cửa sổ 16 px.

| Màu | Trên nền `AppBar` `#141218` | Trên nền lúc nội dung cuộn `#211F26` (chỉ gặp khi cỡ chữ Windows trên 100%) |
| --- | --- | --- |
| Bình thường `#E6E0E9` | 14,35:1 | 12,57:1 |
| Cảnh báo `#FFC107` | 11,41:1 | 10,00:1 |

## Test cần viết

| Tầng · test | Tiêu chí F12 |
| --- | --- |
| Formatter, bảng `writes the load time at <độ lệch>`, cùng thời điểm `2026-12-24T07:05:32Z`, phần sau chữ `Prices from` là: +7 `24 Dec, 14:05:32 GMT+7`; +5:30 `24 Dec, 12:35:32 GMT+5:30`; +12:45 `24 Dec, 19:50:32 GMT+12:45`; 0 `24 Dec, 07:05:32 GMT+0`; −3:30 `24 Dec, 03:35:32 GMT-3:30`; −9:30 `23 Dec, 21:35:32 GMT-9:30` (lùi ngày) · `pads the time but not the day` | dạng nhãn, giây, múi giờ lẻ, âm, 0 |
| Formatter: `breaks the line after the date when asked for two lines`: đúng `Prices from 24 Dec,\n14:05:32 GMT+7` | dạng nhãn khi hẹp |
| Page: `uses the machine's time zone unless told otherwise` (không truyền `gmtOffsetAt`; một ngày mùa đông, một ngày mùa hè) | giờ và múi giờ của máy |
| Page, bảng năm state có giá ở mục Luồng, tính cả `isSilent`: `shows the load time in the <normal / warning> colour <khi nào>`. Màu bình thường là màu của tên app; màu cảnh báo khác nó và giống nhau ở mọi dòng cảnh báo | luôn hiện; hai màu; giữ giờ và màu khi tải lại |
| Page: `shows placeholders and no time when there are no prices`, cả `Loading` lẫn `Error` | `?` thì không có nhãn |
| Page: `changes the time with the new load even when no price changed`: `Loaded` → `Loading` (giờ cũ) → `Loaded` cùng giá, giờ sau 60 giây | nhãn đổi cùng giá |
| Page: `keeps both label colours readable on the app bar`: dựng `MyApp` thật với Cubit giả đăng ký qua `sl` để có đúng theme; đọc màu chữ và màu `Material` của `AppBar` trên màn hình, hai màu không trong suốt, tỉ lệ từ 4,5 trở lên | tương phản |
| Page, hai font thật, `GMT+12:45`, `28 May, 23:59:59`, cửa sổ rộng tối thiểu (đọc từ runner), 419, 420: mở rộng bài `fits the app name, the label and Refresh…`: đủ chữ `Prices from`, ngày, giây, múi giờ; hai cỡ đầu đúng hai dòng, 420 đúng một dòng (đếm bằng `TextPainter` với `text` của `RenderParagraph`); tên app và nhãn không bị cắt ngang hay dọc, nhãn nằm trong 56 px của thanh; đúng thứ tự; không phải cuộn. Đỏ khi luôn một dòng, và khi hạ ngưỡng | cửa sổ tối thiểu; F11 |
| Page, hai font thật, `textScaleFactorTestValue = 2.25`, cửa sổ rộng tối thiểu và 420: `keeps the whole label and Refresh in the window at the largest Windows text size`. Không khẳng định gì về tên app. Đỏ khi bỏ `height: 1.1`, và khi ngưỡng không nhân theo cỡ chữ | nhãn và Refresh không bị cắt |
| Integration, sửa bài có sẵn (dưới): giờ mới sau mở app, Refresh, Retry, đổi loại tiền, tự làm mới | mỗi lần tải thành công; theo loại tiền mới |

- **Tìm nhãn ở cả hai dạng**: đổi `\n` trong chữ của `Text` thành dấu cách rồi so với dạng một dòng, hoặc dùng regex có `,\s` giữa ngày và giờ. `find.text` với dạng một dòng không khớp khi cửa sổ hẹp.
- **Test hiện có** (đã chạy trên bản thử): 57 bài đỏ trong đúng ba file, cộng hai bài của formatter được viết lại; mọi file khác xanh.
  - `price_screen_test.dart`, 6 bài: bốn bài F7 về nhãn thay bằng bảng năm state; bài F11 về `AppBar`; bài F8 lỗi im lặng.
  - `cached_prices_flow_test.dart`, 39 bài: sửa hàm `label()` thành khớp `^Prices from <when>:00 GMT[+-]\d{1,2}(:\d{2})?$` thì 30 bài xanh lại (cửa sổ test rộng 800 nên nhãn một dòng). Chín bài còn lại đòi "không có nhãn" sau khi tải xong, hoặc dạng cũ (`writes a one-digit day…`): đòi nhãn có giờ của lần tải đó, đổi tên bài cho khớp.
  - `auto_refresh_flow_test.dart`, 12 bài: hai chuỗi `Prices from 24 Dec, 14:0x` thêm `:00 GMT…` thì sáu bài xanh lại; sáu bài còn lại sửa như trên.
  - Bài nào kiểm giờ mới thì đổi giờ của `Clock` trước lần tải đó, nếu không giờ mới trùng giờ cũ.
- **End-to-end**: ghi `DateTime.now()` ngay trước `app.main()`. Đạt khi có giá BTC **và** nhãn, sau khi đổi `\n` thành dấu cách, bằng `formatPricesFrom(t, gmtOffset: machineGmtOffsetAt(t))` với một giây `t` nằm giữa lúc đó và hiện tại. Giá đã lưu có giờ cũ hơn nên không bao giờ được tính. Đã chạy thử với file lưu có giá hôm trước, ở cả hai dạng nhãn: bài bỏ qua nhãn cũ và đạt khi giá mới về.
- **Bằng chứng về múi giờ**: chạy lại toàn bộ test một lần với `TZ=IST-5:30` và một lần với `TZ=NST3:30` trước lệnh `fvm.bat flutter test`; không đưa vào cổng. Dart trên Windows theo biến này (đã thử). Tên phải đúng ba chữ cái, dấu ngược với GMT; sai dạng thì thành GMT+0 mà không báo.
- **Nhắc `tester`**: cửa sổ test mặc định rộng 800 nên nhãn một dòng; hẹp hơn 420 px thì hai dòng, vẫn đủ chữ, tìm như gạch đầu dòng đầu tiên. Chữ mong đợi tính từ `timeZoneOffset` của máy; cần múi giờ khác thì dùng `TZ` như trên. Màu: lấy màu nhãn lúc vừa tải xong làm chuẩn rồi so, không ghi mã màu. Bề rộng tên app chỉ đúng khi nạp cả font emoji (TESTING mục 3).

"Xong khi" của B38: mọi tiêu chí F12 → bảng trên; ca `ST-F12-*` và các ca nói nhãn biến mất → mục dưới; end-to-end → gạch đầu dòng End-to-end; USER_MANUAL, CHANGELOG, cổng → mục dưới và `bash tool/check.sh`.

## Tài liệu phải cập nhật

- REQUIREMENTS F12 (phiên chính sửa, trước khi giao `tester`): câu "không vừa thì được bỏ chữ `Prices from`" thành "không vừa thì tách thành hai dòng, giữ đủ chữ", theo lựa chọn của người dùng.
- ARCHITECTURE: mục 1 (câu về F7: nhãn luôn hiện, F12; số test); mục 2 (tên file formatter); mục 4 "Nhãn giờ" (khi nào có, hai màu, một hay hai dòng); mục 7 dòng "Nhãn giờ…" (viết lại theo số đo ở trên, kèm lý do của 420, `scale` và 1.1) và dòng "Lỗi im lặng…" (nay là đổi màu nhãn); mục 9 các dòng Formatter, Page, hai file integration, End-to-end.
- TESTING: mục 3 (`gmtOffsetAt`; nhãn của F12; tìm nhãn ở cả hai dạng), mục 4 (`TZ`), mục 5 (cách nhận ra giá mới).
- MANUAL_TEST:
  - ST-F12-01 thành `Áp dụng`, dời lên mục 6 sau ST-F8-01. Bước 1: ví dụ thành `Prices from 24 Dec, 14:05:32 GMT+7`. Bước 5: "Nhãn tách thành hai dòng, vẫn đủ chữ `Prices from`, ngày, giờ, phút, giây và múi giờ. Tên app, cả hai dòng của nhãn và nút Refresh đều hiện đủ, không bị cắt".
  - ST-F12-02 thành `Áp dụng`, sau ST-F8-03; mục 7 ghi lại "Hiện không có ca nào chờ.".
  - Sửa ca nói nhãn mất: ST-F7-01 bước 2, ST-F2-01 bước 2, ST-F4-02 bước 3 (nhãn sang giờ mới, màu bình thường). Sửa dạng nhãn, thêm màu cảnh báo: ST-F1-01 bước 1, ST-F7-01 bước 1, ST-F2-01 bước 2, ST-F5-01 bước 5, ST-F7-02 bước 1, ST-F8-02 bước 2.
  - ST-F7-01 và ST-F7-02: điều kiện trước là đọc giờ trên nhãn ngay trước khi đóng app, và giờ hiện lại phải đúng tới giây. ST-F7-03: "không có nhãn giờ cạnh nút Refresh".
- USER_MANUAL: mục 2 (nhãn luôn có khi có giá; cửa sổ hẹp thì hai dòng), mục 3 (dạng nhãn, múi giờ, hai màu; "Giá mới tải xong thì nhãn biến mất" thành nhãn sang giờ mới; lúc tải lỗi nhãn đổi màu), mục 4, 5 (dạng nhãn), mục 6 (cỡ chữ Windows từ khoảng 120%: ở cửa sổ nhỏ nhất, hễ có giá là tên ứng dụng bị rút gọn bằng `…`; nhãn vẫn đọc trọn). CHANGELOG "Chưa phát hành": thêm dòng F12, sửa dạng nhãn ở dòng F7 và F8. BACKLOG: tick B38. `design/README.md`: thêm dòng B38.

## Ngoài phạm vi

- Đồng hồ đếm tuổi của giá; bấm hay rê chuột lên nhãn; đổi định dạng ngày theo vùng của Windows; báo hiệu khác ngoài màu; giữ trọn tên app khi cỡ chữ Windows trên 100%; `Cubit`, `Clock`, file lưu, `windows/`, `tool/`.

## Rủi ro và câu hỏi mở

Không còn câu hỏi mở.

**Người dùng đã quyết (2026-12-25):**

- **Q1 = B**: cửa sổ hẹp thì tách nhãn thành hai dòng, giữ đủ chữ, 11 px. Đã loại A: bỏ `Prices from` và giảm chữ xuống 10 px.
- **Q2 = A**: màu cảnh báo `#FFC107`. Đã loại B: cam `#FFA726`, 9,6:1.

**Chấp nhận:**

- Cỡ chữ Windows trên khoảng 115%: ở cửa sổ tối thiểu tên app bị rút gọn. Trước đây chỉ khi giá cũ, nay hễ có giá là vậy vì nhãn luôn hiện. So cùng lúc có nhãn thì tên app được nhiều chỗ hơn trước, vì hai dòng hẹp hơn một dòng cũ (100,2 so với 124,5 px). F11 chỉ tính cho cỡ 100%.
- Nơi có giờ mùa hè: nhãn ghi độ lệch của lúc tải, nên giờ và `GMT` luôn khớp nhau. Đổi múi giờ của Windows khi app đang mở: chưa thử.
- Bản thử end-to-end chạy 18 lần, đỏ một lần, ở lần chạy đầu tiên, sau khi thân bài đã đạt; không giữ lại được thông báo lỗi và không gặp lại ở 17 lần sau. Nếu gặp lại khi cài đặt thì đọc log đầy đủ trước khi chạy lại.
