# B19 — F11: Kích thước cửa sổ tối thiểu

Yêu cầu: F11 (giữ F1) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — lần đầu app có code native riêng trong runner Windows (`windows/runner/flutter_window.cpp`, sửa phải được người dùng đồng ý), và lần đầu một widget test đo chữ bằng font Segoe UI của máy. Cỡ tối thiểu `350 × 470` do `architect` đo, ghi ở ARCHITECTURE mục 7

## Quyết định đáng chú ý

- Không thêm package. Giới hạn nằm trong runner C++: `FlutterWindow` xử lý message `WM_GETMINMAXINFO`, message Windows gửi mỗi khi cửa sổ sắp đổi kích thước (kéo viền, snap, `SetWindowPos`, sang màn hình có DPI khác). Chỉ sửa một file `windows/runner/flutter_window.cpp`. `main.cpp` (cửa sổ lúc mở 1280 × 720) giữ nguyên.
- `350 × 470` là cỡ **vùng nội dung** (phần Flutter vẽ, không gồm thanh tiêu đề và viền), tính bằng pixel logic, tức đúng `MediaQuery.size` mà widget test dựng. Runner đổi số này ra cỡ cửa sổ theo DPI hiện tại, nên ở 100%, 150% hay ở màn hình khác, bố cục bên trong vẫn đúng như trong test.
- Không sửa code Dart của app. Từ `350 × 470` trở lên nội dung vừa cửa sổ, nên `CustomScrollView` hiện có không còn gì để cuộn. Nó được giữ lại cho các cỡ nhỏ trong test và cho cỡ chữ Windows lớn hơn 100%; màn hình nhỏ hơn cỡ đó thì cửa sổ vẫn không nhỏ hơn mức tối thiểu mà vượt ra ngoài màn hình. Nhờ vậy cỡ lúc mở và cách hiển thị khi phóng to không đổi.
- Con số chỉ nằm ở một chỗ: hai hằng trong `flutter_window.cpp`. Widget test và integration test của F11, cùng integration test của F12 (`test/integration/price_time_label_flow_test.dart`), đọc thẳng hai hằng này từ file, nên test luôn chạy ở đúng cỡ mà runner áp (CONVENTIONS mục 3: hai nơi lệch nhau phải bị test bắt).
- Test ở cỡ tối thiểu chạy với nền Windows và nạp font Segoe UI của máy (`%WINDIR%\Fonts\segoeui.ttf`). Font test mặc định vẽ mỗi ký tự rộng 1 em, gần gấp đôi Segoe UI, nên nếu dùng font đó thì con số đo trên app thật sẽ làm test đỏ.
- Đã loại: package `window_manager` (thêm plugin chỉ để đặt một giới hạn); đặt giới hạn từ Dart qua platform channel (thêm hạ tầng, và trước khi Dart chạy cửa sổ chưa bị giới hạn); bỏ `CustomScrollView` (tràn trên màn hình nhỏ); thu nhỏ chữ bằng `FittedBox` (đổi giao diện, yêu cầu không đòi); đo bằng font test mặc định (phải nới chiều rộng lên khoảng 600, không còn là số đo trên app thật).

## Số đo của architect: `350 × 470`

Chi tiết, lý do và phương án đã loại ở ARCHITECTURE mục 7. Tóm tắt:

1. Rộng. Chuỗi giá dài nhất hôm nay (lấy từ giá BTC thật của 21 loại tiền) là `1 BTC = 3,888,529.00 RUB`, rộng 232,1 px khi vẽ bằng Segoe UI cỡ 20. RUB có phần thập phân nên dài hơn IDR (`866,516,826 IDR`, 221,6 px). Fixture thêm một chữ số và viết toàn số 9: rate `99999999.99` cho ra `1 BTC = 99,999,999.99 RUB`, rộng 243,1 px. Các chữ số của Segoe UI cùng bề rộng (11,03 px), nên giá trị cụ thể của các chữ số không ảnh hưởng. Cộng 100 (2 × 18 + 2 × 4 + 2 × 28) được 344, làm tròn lên 350.
2. Cao: AppBar 60 (56 + thanh tiến trình 4), ba thẻ 3 × 85 (dòng chữ cao 29), thanh chọn 150, tổng 465, làm tròn lên 470.
3. Đã kiểm: ở 350 × 470 cả ba test bên dưới xanh; ở 340 × 470 dòng BTC xuống dòng; ở 350 × 460 màn hình cuộn 5 px. Trên app thật ở 125% DPI, bề rộng chữ khớp với widget test.

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| runner Windows | `windows/runner/flutter_window.cpp` | sửa | Thêm vào namespace ẩn danh hai dòng `constexpr int kMinClientWidth = 350;` và `constexpr int kMinClientHeight = 470;`, viết sát đầu dòng, không thụt lề. Comment ghi: đơn vị là pixel logic của vùng nội dung, đây là F11, lý do ở ARCHITECTURE mục 7, widget test và integration test của F11, cùng integration test của F12 (`test/integration/price_time_label_flow_test.dart`), đọc hai dòng này. Trong `switch` sẵn có của `MessageHandler` thêm `case WM_GETMINMAXINFO:` làm các bước sau: lấy DPI bằng `FlutterDesktopGetDpiForHWND(hwnd)`; đổi hai hằng ra pixel vật lý, làm tròn lên; cộng khung bằng `AdjustWindowRectExForDpi` với style, ex-style hiện tại của cửa sổ và `bMenu = FALSE`; ghi kết quả vào `ptMinTrackSize` của `MINMAXINFO*` lấy từ `lparam`, giữ nguyên các trường khác; `return 0` |
| test | `test/features/coin_rates/presentation/pages/price_screen_test.dart` | sửa | Thêm nhóm `F11 minimum window size` (test 1–3). Hàm private đọc `windows/runner/flutter_window.cpp` theo đường dẫn tính từ gốc package (thư mục chạy `flutter test`). Regex khớp cả dòng, `^constexpr int kMinClientWidth = (\d+);$` với `multiLine: true`, và phải khớp đúng một lần; không thì `fail` với message nêu tên file và dòng mong đợi. Hằng chiều cao đọc giống vậy. File trên máy dùng CRLF, nên regex phải khớp được cả CRLF lẫn LF. Font theo TESTING mục 3: `setUpAll` lấy đường dẫn từ `Platform.environment['WINDIR']` (`%WINDIR%\Fonts\segoeui.ttf`) và nạp bằng `FontLoader('Segoe UI')`; thiếu file thì `fail` với message nêu đường dẫn, không `skip`. Mỗi test dùng `variant: TargetPlatformVariant.only(TargetPlatform.windows)` và hàm `resizeWindow` sẵn có |
| presentation, domain, data, core, DI | — | không đổi | — |

Không có interface, entity hay state mới. `AdjustWindowRectExForDpi` cần Windows 10 bản 1607 trở lên; mọi bản Windows 10, 11 còn được hỗ trợ đều có (Flutter chỉ hỗ trợ Windows 10, 11). `tool/check.sh` không biên dịch runner, nên người cài đặt phải chạy `fvm flutter build windows --debug` và tự kéo cửa sổ thử một lần trước khi commit.

## Luồng

1. Mở app: cửa sổ 1280 × 720 như cũ. `WM_GETMINMAXINFO` đầu tiên tới trước `WM_NCCREATE`; lúc đó `WndProc` chưa có `this` nên chuyển cho `DefWindowProc`, cỡ lúc mở không bị đụng tới.
2. Kéo viền hoặc góc vào trong (cả cạnh trái, cạnh trên): Windows hỏi `WM_GETMINMAXINFO`, nhận cỡ cửa sổ ứng với vùng nội dung `350 × 470` và dừng ở đó. Bố cục lúc ấy là bố cục của test 1–3.
3. Snap hoặc `SetWindowPos`: Windows cũng gửi `WM_GETMINMAXINFO` (theo tài liệu Win32), nên cùng giới hạn.
4. Sang màn hình có DPI khác: handler `WM_DPICHANGED` sẵn có gọi `SetWindowPos`, giới hạn được tính lại theo DPI mới; vùng nội dung vẫn là `350 × 470` pixel logic.
5. Phóng to: `ptMaxSize` không đổi, bố cục như F1 (đã có test `1280x720`).
6. Biên, màn hình nhỏ hơn `350 × 470` (laptop nhỏ đặt scale lớn): Windows không cho cửa sổ nhỏ hơn mức tối thiểu, cửa sổ vượt ra ngoài màn hình; cuộn không giúp gì. Cỡ chữ hệ thống trên 100% (ngoài F11): `CustomScrollView` cuộn thay vì tràn, như 1.0.0. Các cỡ nhỏ trong test (500×400, 300×300, 300×200) vẫn cuộn không tràn và giữ nguyên.

## Test cần viết

Widget, nhóm `F11 minimum window size`. Cửa sổ đặt đúng cỡ đọc từ runner (`350 × 470`), `devicePixelRatio` 1. State là `CoinRatesLoaded('RUB', …)`: BTC dùng fixture `99999999.99`; ETH và LTC giá khác nhau và ngắn hơn, ví dụ `1234567.89` và `45678.9`. Chuỗi mong đợi dựng bằng `formatPrice`, không gõ tay.

| # | Test | Thấy đỏ khi | Tiêu chí |
| --- | --- | --- | --- |
| 1 | `fits every price card and the currency picker without scrolling at the minimum window size`: không có lỗi tràn; mọi `Scrollable` có `maxScrollExtent == 0`; ba `CryptoCard` và dropdown nằm trong `Offset.zero & size`; dropdown `hitTestable` | runner chưa có hằng; tạm đặt chiều cao 460 (cuộn 5 px) | nằm trọn, không cần cuộn |
| 2 | `keeps the longest price on one line at the minimum window size`: dòng `1 BTC = 99,999,999.99 RUB` nằm trên đúng một dòng (đo bằng `RenderParagraph`) và không rộng hơn vùng chữ của thẻ | tạm đặt chiều rộng 340 | không bị cắt, không xuống dòng |
| 3 | `opens the currency picker and selects a currency at the minimum window size`: bấm dropdown, `pumpAndSettle`, chọn `RON`, mã đứng ngay **trên** `RUB`; `fetchRates('RON')` được gọi đúng một lần. Không chọn mã đứng dưới: ở cỡ tối thiểu, menu đặt `RUB` đúng chỗ nút, nên mã ngay dưới (`SEK`) bị mép dưới menu cắt và `tap` không trúng | tạm đặt `onChanged: null` | dropdown mở và chọn được |

Các test giữ nguyên và phải xanh: `1280x720: keeps the picker pinned to the bottom` (cỡ lúc mở và khi phóng to không đổi), ba test cỡ nhỏ (cuộn thay vì tràn). Giới hạn kéo cửa sổ được kiểm bằng ca thủ công ST-F11-01, đúng như F11 quy định. Integration test do `tester` viết sau. Khi giao việc phải nhắc bốn điều: đọc cỡ tối thiểu từ hai hằng của runner; đo bằng Segoe UI theo TESTING mục 3, nếu không font test sẽ làm dòng giá xuống dòng; chuỗi dài nhất là fixture RUB `99999999.99`, không phải IDR; khi thử dropdown, chọn mã đứng ngay trên loại tiền đang chọn (ví dụ `RON` khi đang là `RUB`).

## Tài liệu phải cập nhật

- ARCHITECTURE: mục 7 (ba dòng của F11) và mục 8 (thêm loại tiền thì đo lại) architect đã ghi, không sửa. Người cài đặt sửa: mục 1, dòng "Nền tảng đích" thêm giới hạn trong `flutter_window.cpp` (F11), và số test; mục 4, gạch `CustomScrollView`: cửa sổ không kéo nhỏ hơn `350 × 470` được nên không có gì để cuộn, cuộn được giữ cho cỡ nhỏ trong test và cỡ chữ Windows lớn hơn 100% (màn hình nhỏ hơn thì cửa sổ vượt ra ngoài); mục 9, dòng Page thêm "ở đúng cỡ tối thiểu đọc từ runner, font Segoe UI: không cuộn, chuỗi giá dài nhất trên một dòng, dropdown chọn được".
- MANUAL_TEST: mục 5, ST-F11-01 thành `Áp dụng`, dời dòng tới ngay sau ST-F1-03. Mục 6 thêm ca ST-F11-01 (chép nguyên từ mục 7) ngay sau ST-F1-03; mục 7 bỏ ca này. Thao tác 2 của ST-F1-03 đổi thành "Không cuộn, bấm vào danh sách chọn loại tiền ở đáy cửa sổ và chọn một loại tiền", kết quả mong đợi "Danh sách nằm trọn trong cửa sổ, không có thanh cuộn; mở ra và chọn được".
- USER_MANUAL, mục "Đổi kích thước cửa sổ": "Cửa sổ kéo to tuỳ ý. Kéo nhỏ thì cửa sổ dừng ở một kích thước tối thiểu; ở đó vẫn thấy trọn ba thẻ giá và thanh chọn loại tiền, không cần cuộn."
- CHANGELOG, mục "Chưa phát hành", nhóm **Đổi**: "Cửa sổ không kéo nhỏ được dưới một kích thước tối thiểu; ở kích thước đó vẫn đọc trọn giá của ba coin và chọn được loại tiền mà không phải cuộn (F11)."
- BACKLOG: tick B19. `design/README.md`: B19 thành `đã cài đặt`. TESTING mục 3 architect đã ghi quy tắc font. CONVENTIONS và LESSONS không đổi; LESSONS chỉ thêm nếu lúc cài đặt gặp sự cố thật.

## Ngoài phạm vi

- Đổi bố cục, cỡ chữ, padding; bỏ `CustomScrollView`; sửa `price_screen.dart` (comment trong đó vẫn đúng).
- Đổi cỡ lúc mở, giới hạn cỡ tối đa, nhớ vị trí và cỡ cửa sổ; sửa `main.cpp`, `win32_window.*`.
- Cỡ chữ của Windows (Accessibility > Text size) khác 100%: F11 giả định 100% (ARCHITECTURE mục 7). Integration test (việc của `tester`).

## Rủi ro và câu hỏi mở

- Test đọc file font của Windows, nên cổng chỉ chạy được trên máy Windows có Segoe UI. Architect đã chấp nhận vì project chỉ nhắm Windows và cổng chạy tại máy; quy tắc ở TESTING mục 3, lý do ở ARCHITECTURE mục 7. Thiếu font thì test đỏ với message rõ ràng, không lặng lẽ bỏ qua.
- Giá tăng: fixture đã có thêm một chữ số so với giá hôm nay của mọi loại tiền, nên giá còn tăng được hơn 10 lần. Chỉ phải đo lại khi giá có thêm hai chữ số, hoặc khi thêm loại tiền mới (ARCHITECTURE mục 8).
- Cỡ chữ hệ thống: architect đã kiểm, engine Windows áp cỡ chữ của Accessibility > Text size (`TextScaleFactor` trong HKCU). Ở 125% và cỡ tối thiểu, dòng BTC và ETH xuống dòng, màn hình cuộn 93 px. F11 giả định 100% (ghi ở ARCHITECTURE mục 7). Người dùng sẽ quyết có mở mục backlog riêng hay không; không nới F11 ở đây.
- `FlutterWindow` cho Flutter xử lý message trước (`HandleTopLevelWindowProc`). Nếu một bản Flutter sau này tự xử lý `WM_GETMINMAXINFO`, giới hạn sẽ mất; ca ST-F11-01 sẽ bắt được.
- Sửa `windows/` cần người dùng đồng ý: chỉ một file, `windows/runner/flutter_window.cpp`.
- Không có câu hỏi nào làm đổi yêu cầu.
- Kết luận soát của architect (2026-12-23): **YÊU CẦU SỬA**. Hướng kiến trúc đạt: giới hạn đặt trong runner, không thêm package, hai hằng C++ là nguồn duy nhất và test đọc chúng bằng regex, cổng đọc Segoe UI của máy (quy tắc đã thêm vào TESTING mục 3). `W × H` = **350 × 470**; số đo, lý do và phương án đã loại ở ARCHITECTURE mục 7. Đã thử ở widget test với Segoe UI và fixture dưới đây. Ở 350 × 470: không cuộn, dòng RUB nằm trên một dòng (rộng 243,1 trong vùng chữ 250), dropdown bấm được. Ở 340 × 470: dòng BTC xuống dòng, cuộn 24. Ở 350 × 460: cuộn 5. Như vậy hai cách làm test đỏ trong bảng vẫn làm test đỏ. Designer sửa các điểm sau trước khi giao cài đặt:
  1. Mục "Việc của architect": thay bằng kết quả `350 × 470`, trỏ tới ARCHITECTURE mục 7. Bỏ phép tính 471,8: AppBar thật cao 60, dòng chữ cao 29, tổng là 465.
  2. Fixture: BTC theo `RUB`, rate `99999999.99` (`1 BTC = 99,999,999.99 RUB`), state `CoinRatesLoaded('RUB', …)`. ETH và LTC khác nhau và ngắn hơn, ví dụ `1234567.89` và `45678.9` (đã thử). IDR không phải chuỗi dài nhất: hôm nay `1 BTC = 3,888,529.00 RUB` rộng 232,1 px, còn `1 BTC = 866,516,826 IDR` rộng 221,6 px, vì RUB có phần thập phân.
  3. Test 3: chọn `RON`, mã đứng ngay **trên** loại tiền đang chọn. Ở 350 × 470, menu đặt `RUB` đúng chỗ nút; mã ngay dưới (`SEK`) bị mép dưới menu cắt và `tap` không trúng (đã thử), `ILS` dưới `IDR` cũng vậy. Chọn `RON` thì `fetchRates('RON')` được gọi đúng một lần.
  4. Đọc hằng: đường dẫn `windows/runner/flutter_window.cpp` tính từ gốc package (thư mục chạy `flutter test`). Regex `^constexpr int kMinClientWidth = (\d+);$` với `multiLine: true` phải khớp đúng một lần, không thì `fail` với message nêu tên file và dòng mong đợi; hằng chiều cao làm tương tự. Font: đường dẫn lấy từ `Platform.environment['WINDIR']`; thiếu file thì `fail` với message nêu đường dẫn.
  5. Rủi ro: đổi dòng "Giá BTC theo IDR tăng thêm một chữ số…" thành: fixture đã có thêm một chữ số cho mọi loại tiền nên giá còn tăng được hơn 10 lần; thêm loại tiền thì đo lại (ARCHITECTURE mục 8). Dòng về cỡ chữ hệ thống đổi thành: đã kiểm, engine Windows có áp cỡ chữ này. Ở 125% và cỡ tối thiểu, dòng BTC và ETH xuống dòng, màn hình cuộn 93 px. Việc này ngoài F11 và đã báo người dùng để quyết có mở mục backlog mới không.
  6. Ghi chú giao việc cho `tester`: thay IDR bằng fixture RUB, và chọn mã đứng ngay trên loại tiền đang chọn.
- Designer (2026-12-23): đã sửa theo cả 6 điểm trên.
