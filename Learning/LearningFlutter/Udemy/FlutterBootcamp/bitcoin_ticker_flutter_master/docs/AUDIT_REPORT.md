# Audit report — bitcoin_ticker

Audit theo [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md), ngày 2026-12-23, trước khi phát hành **1.1.0** (so với tag `bitcoin_ticker-v1.0.0`: thêm F9, F10, F11, tầng integration test, end-to-end, `tool/release.sh`). Lần audit trước: 2026-12-15, trước 1.0.0; kết quả lần đó nằm trong lịch sử git.

## Môi trường & kết quả lệnh

FVM `3.50.1` (ghim trong `.fvmrc`) → Flutter 3.50.1, Dart 3.14.0. Nền tảng mục tiêu: Windows. Cây làm việc sạch lúc bắt đầu (HEAD `8905541`).

| Lệnh | Kết quả |
| --- | --- |
| `bash tool/check.sh` (chạy 2 lần) | Xanh cả hai lần, 31,5 s. Format: 35 file, 0 đổi. Analyze: `No issues found!`. Unit + widget: 54/54 pass. Integration: 27/27 pass. Độ phủ domain + data: unit + widget **100,0%** (58/58), integration **79,3%** (46/58) |
| `fvm flutter pub get` | `Got dependencies!` |
| `fvm flutter pub outdated` | Trực tiếp: `flutter_bloc` 9.1.3 → 9.1.4 (bản vá, không cần làm). Dev: đã mới nhất. Transitive: `material_color_utilities`, `analyzer`, `test*`: do SDK ghim, không cần làm gì |
| `fvm flutter --version` | Flutter 3.50.1 • stable • Dart 3.14.0 |

Bảng phiên bản trong ARCHITECTURE.md mục 1 khớp `pubspec.lock` (`material_ui` 1.14.0, `flutter_bloc` 9.1.3 / `bloc` 9.2.3, `equatable` 3.0.0, `fpdart` 1.2.0, `get_it` 9.3.0, `http` 1.7.0, `intl` 0.20.3, `bloc_test` 10.0.2, `mocktail` 1.0.5, `flutter_lints` 6.0.0). Số test ở ARCHITECTURE.md dòng 17 (54 + 27) khớp output của cổng.

**CoinGecko, gọi trực tiếp `GET /api/v3/simple/price`** (đúng endpoint app gọi), ngày 2026-12-23:

- `ids=bitcoin,ethereum,litecoin&vs_currencies=<cả 21 loại tiền của currenciesList>` → `200`, đủ 21 khoá số cho cả ba coin, **kể cả `ron`** (BTC 236945). Lý do giữ `RON` vẫn đúng.
- `ids=bitcoin,notacoin&vs_currencies=xyz` → `200 {"bitcoin":{}}`: loại tiền không hỗ trợ cho ra object rỗng, coin không tồn tại thì mất khoá. Khớp LESSONS và các ca trong `coin_rate_remote_data_source_test.dart`.
- `vs_currencies=usd` → `{"bitcoin":{"usd":47305},"ethereum":{"usd":1525.12},"litecoin":{"usd":41.83}}`: cùng cấu trúc với `test/fixtures/coin_rates_usd.json`.
- Số đo F11: BTC vẫn là giá lớn nhất. BTC theo RUB 3,910,927 (7 chữ số), IDR 871,761,364, INR 4,390,845. Thêm một chữ số thì `99,999,999.99 RUB`, `99,999,999.99 INR` và `9,999,999,999 IDR` có cùng số chữ số và dấu phân cách; mã `RUB` rộng nhất. Kết luận "dài nhất là RUB" ở ARCHITECTURE.md mục 7 vẫn đúng.

**Tái hiện bằng test tạm** (để trong scratchpad, đã xoá):

- Danh sách loại tiền mở ra ở cỡ tối thiểu 350×470 (Segoe UI, nền Windows): cuộn được (`maxScrollExtent` 650 trên khung 374), thanh cuộn luôn hiện (`Scrollbar(thumbVisibility: true)`, `material_ui-1.14.0/lib/src/dropdown.dart:370-371`). Ở 1280×720 cũng vậy: 400 trên 624. Xem 6.2.
- Chạy riêng `coin_rate_remote_data_source_test.dart` nhưng bỏ cả hai test `throws NetworkException …`: data source vẫn **30/30** dòng. Xem 7.3.

**Độ phủ lúc 98,3% lúc 100%** (lần chạy cổng trước của người điều phối ra 57/58), tái hiện được:

- Danh sách file unit + widget đúng như cổng chạy, `fvm flutter test --concurrency=1 --coverage ...`: **57/58 cả 2/2 lần**, `get_coin_rates.dart` 7/8. Chạy song song (mặc định, 16 lõi, hoặc `--concurrency=8`): **58/58 cả 12/12 lần**, kể cả sau khi chạy xen `test/integration` và sau khi `touch` file nguồn hay file test để buộc biên dịch lại.
- Chỉ chạy hai file, `--concurrency=1`: thứ tự `get_coin_rates_test.dart` → `coin_rates_cubit_test.dart` ra 10/58; thứ tự ngược lại ra 11/58. Dòng đó được tính là có chạy chỉ khi isolate của test cubit báo độ phủ của `get_coin_rates.dart` trước isolate của test use case.
- Cách giải thích có khả năng nhất: `flutter_tools` dùng chung một `coverableLineCache` cho mọi isolate test (`packages/flutter_tools/lib/src/test/coverage_collector.dart:50,122` của SDK 3.50.1), nên kết quả của một dòng chỉ được gọi dạng const phụ thuộc vào isolate nào báo trước; khi chạy song song thì thứ tự xong của các isolate đổi theo tải máy. Dòng đó khớp với B22: `GetCoinRatesParams.empty()` (`get_coin_rates.dart:20`), chỉ được gọi dạng `const` ở `coin_rates_cubit_test.dart:22`. `lib/` không đổi; lần ra 57/58 là do thứ tự chạy, không phải code bị mất test.
- Hệ quả cho B22: tiêu chí "chạy cổng 5 lần liên tiếp đều ra 100%" **đạt được ngay cả khi chưa sửa gì** (lần này 12/12 lần chạy song song ra 100%). Phép thử quyết định là `--concurrency=1`, hiện ra 98,3% mà không lần nào khác.

## Tổng kết

**Kết luận: SẴN SÀNG PHÁT HÀNH 1.1.0.** Không có High hay Medium. Mọi "Quyết định có chủ đích" đều được kiểm lại. Riêng một vế của quyết định "Không dùng `ConnectionChecker`" (map `SocketException`) không còn xảy ra với `http` 1.7.0 (xem 4.1); bản thân quyết định vẫn đúng.

- **High (0)**, **Medium (0)**.
- **Low (6)**, mới: 3.7, 4.1, 5.3, 6.2, 7.3, 9.1. Gom thành mục **B32** trong BACKLOG.
- **Won't fix (2)**: 1.3, 4.3; lý do vẫn đúng (RON vẫn có giá qua `/simple/price` ngày 2026-12-23).
- **5.2 chuyển từ Won't fix sang OK**: F10 (B18) bỏ qua mọi lần tải khi đang có request chạy, nên A → B → A nhanh không còn xảy ra.
- Các mục backlog còn mở, đã biết từ review, **không tính lại thành phát hiện**: B22 (cổng độ phủ; xem 7.3), B23 (tài liệu còn tả một ngưỡng độ phủ và `lcov.info`, khối Lệnh thiếu `tool/release.sh`; xem 7.3, 9.1), B26 (rào chắn tag của `tool/release.sh`), B27 (integration test F9), B28 (số test, câu chữ, bài integration F10 khi đổi loại tiền giữa lúc tải), B31 (tài liệu và comment runner ghi đúng hai tầng test F11). Tất cả đều Low theo review và không chặn phát hành.

Thứ tự sửa đề xuất (mọi thứ đều Low, không chặn bản này; tất cả nằm trong B32 và làm thành một commit):

1. **6.2** (ca ST-F1-03, thao tác 2): sửa trước smoke 1.1.0 nếu kịp. Nếu không kịp thì khi giao smoke, dặn người dùng rằng "không có thanh cuộn" ở ca này là nói màn hình chính; danh sách đã mở luôn có thanh cuộn riêng. Đọc theo nghĩa đen thì ca Trung bình này không thể đạt.
2. **5.3**, **4.1**: mỗi cái một test nhỏ, có đủ công cụ sẵn (`bloc_test`, `MockClient`).
3. **7.3**: ghi điểm mù của độ phủ dòng vào TESTING.md mục 7; khi làm B22 thì dùng `--concurrency=1` làm phép thử.
4. **3.7**, **9.1**: đồng bộ tài liệu và comment; làm cùng đợt với B23 thì gọn hơn.

## Chi tiết

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 1.1 | OK | — | `lib/features/coin_rates/domain/**`, `lib/core/**` | `domain` chỉ import `equatable`, `fpdart`, `core/` và chính nó; không có `flutter`, `http`, `data`, `presentation`. |
| 1.2 | OK | — | `injection_container.dart:17-29` | Repository và data source đi qua interface. Cubit phụ thuộc use case cụ thể `GetCoinRates`, đúng template. |
| 1.3 | Won't fix | Low | `domain/constants/coin_constants.dart:3` | Như lần trước: giữ hằng số ở `domain` là chấp nhận được cho app cỡ này. `currenciesList` phụ thuộc nhà cung cấp (4.3). |
| 1.4 | OK | — | `coin_rate_remote_data_source_test.dart:27-36` | Test `knows the CoinGecko id of every coin the app shows` vẫn giữ `cryptoList` ⊆ `coinGeckoIds`. |
| 1.5 | OK | — | `data/mappers/coin_rate_mapper.dart`, `injection_container.dart:17`, `pubspec.yaml` | Đúng template: mapper dạng extension, `_initCoinRates()`, `fpdart`. |
| 1.6 | OK | — | `injection_container.dart`, `main.dart:25` | Repository trả `Either`; `UseCase.call` duy nhất; data/domain lazy singleton, Cubit factory; `sl` chỉ dùng ở `injection_container.dart` và `main.dart`. F10 đặt cơ chế "một lần tải một lúc" ở đúng một chỗ (`coin_rates_cubit.dart:19`). |
| 2.1 | OK | — | `coin_rate_remote_data_source.dart` (110 dòng), `price_screen.dart` | Data source tăng từ 84 lên 110 dòng vì phải kiểm response tường minh; vẫn chưa đáng tách. `PriceScreen` chỉ đọc state; định dạng nằm ở `formatters/`. |
| 2.2 | OK | — | `coin_rate_remote_data_source.dart:18-22` | `http.Client` và `timeout` vào qua constructor. |
| 2.3 | OK | — | ARCHITECTURE.md mục 8 | Chỉ ghi nhận. Thêm coin: `coin_constants.dart` + `coinGeckoIds`. Thêm loại tiền: `coin_constants.dart`, rồi đo lại chuỗi giá cho F11 (fixture của hai test F11, có thể cả `kMinClientWidth` trong runner; tài liệu thiếu một nơi, xem 9.1). Đổi nhà cung cấp, cache/retry: không đụng `domain`. |
| 3.1 | OK | — | `README.md:56-58`, CONVENTIONS.md, `analysis_options.yaml` | Quy ước có ghi và có link. |
| 3.2 | OK | — | `analysis_options.yaml` | Đủ ba chế độ strict và sáu rule của checklist; không bật `require_trailing_commas`. Analyze sạch, kể cả `integration_test/` và `tool/`. |
| 3.3 | OK | — | — | `dart format` không đổi file nào (35 file). |
| 3.4 | OK | — | — | Tên file và hậu tố nhất quán; file test integration đặt tên theo luồng (`*_flow_test.dart`). |
| 3.5 | OK | — | — | `lib/` chỉ dùng `package:bitcoin_ticker/...` (ngoài `dart:`). Import tương đối `fixtures/fixture_reader.dart` trong `test/` chấp nhận được. |
| 3.6 | OK | — | `test/features/coin_rates/` | Mirror đúng `lib/`; `test/integration/` theo luồng người dùng, đúng TESTING.md mục 1. |
| 3.7 | Issue | Low | `crypto_card.dart:12`; `crypto_card_test.dart:17,19` | Comment của `price` lấy ví dụ `€41,080.00`, kiểu ký hiệu mà app không còn tạo ra từ khi sửa 6.3 (app ghi mã ISO, `41,080.00 EUR`). Test dùng lại đúng chuỗi đó, nên người đọc tưởng đây là định dạng thật. Đề xuất: đổi ví dụ thành `41,080.00 EUR` ở cả comment và test. (Comment runner `flutter_window.cpp:12` chỉ nêu widget test: đã có B31.) |
| 4.1 | Issue | Low | `coin_rate_remote_data_source.dart:76-79`; `http-1.7.0/lib/src/io_client.dart:27-28,253`; AUDIT_CHECKLIST.md:30 | `ClientException` → `NetworkException` → `NetworkFailure`, `ServerException` → `ServerFailure`, đúng và có test. Nhưng nhánh `on SocketException` (dòng 78-79) **không có test nào** và không thể chạm tới với client thật: `IOClient` của `http` 1.7.0 gói `SocketException` thành `_ClientSocketException extends ClientException implements SocketException`, nên nhánh `on http.ClientException` ở trên đã bắt nó. Lý do cho vế "map `SocketException`" trong "Quyết định có chủ đích" vì vậy không còn đúng với `http` hiện tại; quyết định "không dùng `ConnectionChecker`" thì vẫn đúng. Không ảnh hưởng người dùng. Đề xuất rẻ nhất: thêm unit test với `MockClient` ném `SocketException` (`MockClient` không gói lại, nên chạm được nhánh này), để nhánh còn giữ cho client khác vẫn có test bảo vệ. Muốn bỏ nhánh (và `dart:io`, ARCHITECTURE.md mục 8) thì đó là việc của mục Web sau này. |
| 4.2 | OK | — | `coin_rate_remote_data_source.dart:90-105`, `coin_rate_model.dart:20` | Body không phải JSON, không phải object, thiếu coin, coin không phải object, thiếu loại tiền, giá không phải số: cả 6 đều ra `Unexpected response from CoinGecko`, không status. Ghi chú: `CoinRateModel.fromJson` còn `as num`, chỉ an toàn vì `_coinEntry` đã kiểm từ trước. Nếu F7 (B09) đọc giá đã lưu qua `fromJson` thì phải kiểm ở đó; tiêu chí "dữ liệu lưu bị hỏng" của B09 đã buộc việc này. |
| 4.3 | Won't fix | Low | `coin_constants.dart:19` | Gọi lại ngày 2026-12-23: cả 21 loại tiền, kể cả `RON`, đều có giá. Giữ quyết định. |
| 4.4 | OK | — | `coin_rates_cubit.dart:29`, `price_screen.dart:24` | UI chỉ hiện `Failure.message`. Integration test 429 khẳng định không có `429` nào trên màn hình (`price_flow_test.dart:97`). |
| 4.5 | OK | — | `coin_rate_remote_data_source.dart:56-62` | Có message riêng cho 429, có Retry và Refresh. F10 chặn request chồng nhau, nên bấm liên tục không tăng số lần gọi. Chưa đáng có backoff tự động. |
| 5.1 | OK | — | `coin_rates_state.dart` | `sealed` Initial/Loading/Loaded/Error, `final`, `Equatable`, mọi state mang `currency`. |
| 5.2 | OK | — | `coin_rates_cubit.dart:19`; `coin_rates_cubit_test.dart:66-88` | Trước đây là Won't fix. F10 bỏ qua `fetchRates` khi đang `CoinRatesLoading`, nên A → B → A nhanh không còn gửi được request thứ hai; có test cubit và integration (`stale_error_flow_test.dart:183-237`). Câu kiểm `state.currency != currency` sau `await` (dòng 26) hiện không thể đúng; ARCHITECTURE.md mục 4 ghi rõ đây là lưới an toàn có chủ đích. |
| 5.3 | Issue | Low | `coin_rates_cubit.dart:26`; `coin_rates_cubit_test.dart`; TESTING.md:30; CONVENTIONS.md:54 | Code có kiểm `isClosed` sau `await`, nhưng **không test nào bảo vệ**: không bài nào trong `test/` đóng Cubit khi request đang chạy. TESTING.md mục 2 ghi test Cubit phải kiểm "không `emit` sau khi đóng". Xoá `isClosed` thì cổng vẫn xanh, dù `emit` sau `close` ném `StateError`. Hôm nay không ảnh hưởng người dùng: đóng cửa sổ Windows là kết thúc tiến trình. F8 (B10) sẽ thêm timer và làm việc đóng Cubit quan trọng hơn. Đề xuất: một `blocTest` giữ response bằng `Completer`, gọi `close()`, rồi trả lời; khẳng định chỉ có `[CoinRatesLoading]` và không có lỗi. |
| 6.1 | OK | — | `price_screen.dart:14-55,90-94` | Thanh tiến trình, Refresh tắt khi tải, Retry trên SnackBar. F9: dropdown tắt khi tải. F10: SnackBar lỗi bị ẩn khi bắt đầu tải. Có widget test và integration test cho từng điều. |
| 6.2 | Issue | Low | MANUAL_TEST.md:279 (ST-F1-03 thao tác 2); `material_ui-1.14.0/lib/src/dropdown.dart:370-371` | Bố cục đạt: cửa sổ không nhỏ hơn 350×470 (runner); ở đó không có gì cuộn được (widget test và integration test F11); các cỡ nhỏ hơn trong test vẫn cuộn được. Nhưng kết quả mong đợi của ST-F1-03 thao tác 2 viết "Danh sách nằm trọn trong cửa sổ, **không có thanh cuộn**; mở ra và chọn được", mà ngay trong ca, "danh sách" dùng cho cả nút chọn lẫn danh sách mở ra. Danh sách mở ra ở cỡ tối thiểu luôn cuộn và luôn hiện thanh cuộn (test tạm: 650 trên 374; ở 1280×720 cũng có, 400 trên 624). Đọc theo nghĩa đen thì ca Trung bình này **không thể đạt** trong smoke. Đề xuất: viết "Thanh chọn loại tiền nằm trọn trong cửa sổ; màn hình không có thanh cuộn. Danh sách mở ra (có thanh cuộn riêng) và chọn được". |
| 6.3 | OK | — | `price_formatter.dart` | Mã ISO, thập phân theo loại tiền, phân cách nghìn, locale `en_US`. |
| 6.4 | OK | — | — | Một `BlocConsumer`; chưa đo được rebuild thừa. |
| 6.5 | OK | — | USER_MANUAL.md mục 6, CHANGELOG "Giới hạn đã biết", ARCHITECTURE.md mục 7 | Cỡ chữ Windows lớn hơn 100% làm dòng giá xuống dòng ở cỡ tối thiểu, nhưng vẫn cuộn tới được. Đây là giới hạn đã ghi rõ ở cả ba nơi. Refresh có tooltip. |
| 7.1 | OK | — | `test/features/**`, `test/integration/**`, `integration_test/app_test.dart` | Mọi lớp đều có test; có thêm tầng integration (27 bài) và end-to-end (1 bài). Phần cần làm chặt hơn đã có B27 (F9), B28 (F10). Chỗ hở về đóng Cubit: xem 5.3. |
| 7.2 | OK | — | `coin_rate_remote_data_source_test.dart` | 429, non-200, timeout, mất mạng (`ClientException`), 6 kiểu response 200 hỏng, coin không hỗ trợ, loại tiền không hỗ trợ (`{"bitcoin": {}}`, khớp response thật hôm nay). Nhánh `SocketException`: xem 4.1. |
| 7.3 | Issue | Low | `tool/check.sh:49-53`; TESTING.md:88; `coin_rate_remote_data_source.dart:76-81` | Cổng xanh: unit + widget 100% (≥ 90%), integration 79,3% (≥ 70%). Phát hiện mới: độ phủ dòng **không thấy các nhánh `catch` chỉ gồm `throw const ...`**. Bỏ cả hai test `throws NetworkException …` thì data source vẫn 30/30 (đã chạy thử), nên xoá test timeout hay test mất mạng thì cổng không báo gì. TESTING.md mục 7 mới chỉ nêu trường hợp `? :`. Đề xuất: TESTING.md mục 7 ghi thêm điểm mù này (nhánh `catch` hay `?:` chỉ có hằng; constructor chỉ gọi dạng const), để reviewer đòi test cho từng nhánh lỗi thay vì dựa vào con số. Không đổi cổng. Lý do lúc 98,3% lúc 100%: xem "Môi trường"; dòng đó đã có B22. Khi làm B22, nên lấy `fvm flutter test --concurrency=1` trên danh sách file unit + widget làm phép thử, vì 5 lần chạy cổng song song có thể đều ra 100% dù chưa sửa. Tài liệu còn trỏ `coverage/lcov.info`: đã có B23. |
| 7.4 | OK | — | `test/fixtures/coin_rates_usd.json` | Cùng cấu trúc với response thật hôm nay. Body giả trong integration test cũng cùng dạng. |
| 8.1 | OK | — | `pubspec.yaml` | Không có bản major nào bị bỏ lỡ; `flutter_bloc` 9.1.4 chỉ là bản vá. Không còn `cupertino_icons`. |
| 8.2 | OK | — | `.fvmrc`, `pubspec.yaml:6` | Ghim `3.50.1` (Dart 3.14.0), thoả `sdk: ^3.10.0`. |
| 8.3 | OK | — | — | Không có secret; chỉ gọi `Uri.https`. |
| 8.4 | N/A | — | — | Chỉ build Windows. |
| 9.1 | Issue | Low | REQUIREMENTS.md:33, :76; LESSONS.md:34; MANUAL_TEST.md:315; ARCHITECTURE.md:202 | README đủ nội dung và đã mô tả cổng hai báo cáo (commit `8905541`). USER_MANUAL và CHANGELOG khớp code (F9, F10, F11 và giới hạn cỡ chữ; dòng "Áp dụng cho phiên bản" do `/release` bước 7 sửa). Ngoài những gì B23, B28, B31 đã ghi, còn các chỗ tài liệu đi sau code: (a) REQUIREMENTS.md:33 vẫn ghi "Giai đoạn 1c … **(chưa làm)**" dù F9–F11 đã xong và sắp phát hành; không bước nào của quy trình chuyển yêu cầu sang "Đã có". (b) REQUIREMENTS.md:76 "File … không xuất hiện trong `lcov.info` được tính là 0%" và LESSONS.md:34 "`check_coverage.dart` tính các file vắng mặt là 0%": thực tế file thuần khai báo được bỏ qua, file khác thì cổng đỏ bất kể tỉ lệ (`check_coverage.dart:13-25`; TESTING.md mục 7 ghi đúng). (c) MANUAL_TEST.md:315: "Đã chốt cùng yêu cầu F6–F11", trong khi mục 7 chỉ còn F6–F8. (d) ARCHITECTURE.md:202 (Thêm currency) chỉ nêu fixture F11 trong `price_screen_test.dart`, bỏ sót `min_window_size_flow_test.dart:28-36,215`, nơi cũng ghi cứng giá RUB dài nhất. Câu "kiểm tra CoinGecko có hỗ trợ trong `vs_currencies`" dễ đọc thành `supported_vs_currencies`, đúng cái bẫy LESSONS.md:15 đã nêu; nên viết "gọi thử `/simple/price` với loại tiền đó". Đề xuất: sửa cả bốn chỗ; REQUIREMENTS và MANUAL_TEST cần vai trò `requirement` hoặc người dùng duyệt. |
