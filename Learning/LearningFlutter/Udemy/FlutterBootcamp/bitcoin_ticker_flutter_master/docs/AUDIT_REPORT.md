# Audit report — bitcoin_ticker

Audit theo [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md), ngày 2026-12-25, trước khi phát hành **1.2.0** (so với tag `bitcoin_ticker-v1.1.0`: thêm F6 nhớ loại tiền, F7 lưu giá, F8 tự làm mới 60 giây, F12 nhãn giờ của giá, và các mục nội bộ B21–B25, B30, B32–B37). Lần audit trước: 2026-12-23, trước 1.1.0; kết quả lần đó nằm trong lịch sử git.

## Môi trường & kết quả lệnh

FVM `3.50.1` (ghim trong `.fvmrc`) → Flutter 3.50.1, Dart 3.14.0. Nền tảng mục tiêu: Windows. Cây làm việc sạch lúc bắt đầu (HEAD `9f9e87c`).

| Lệnh | Kết quả |
| --- | --- |
| `bash tool/check.sh` | Xanh, 64 s. Format không đổi file nào; analyze sạch; 170 test unit + widget và 141 test integration đều pass. Độ phủ domain + data: unit + widget **100,0%** (174/174), integration **93,1%** (162/174) |
| `fvm flutter pub get` | `Got dependencies!`; `git status` vẫn sạch, kể cả `windows/` |
| `fvm flutter pub outdated` | Trực tiếp: `flutter_bloc` 9.1.3 → 9.1.4 (bản vá). Dev: đã mới nhất. Transitive: `material_color_utilities`, `analyzer`, `_fe_analyzer_shared`, `test*`; không cần làm gì |
| `fvm flutter --version` | Flutter 3.50.1 • stable • Dart 3.14.0 |

End-to-end không chạy lại trong lần audit này; người điều phối đã chạy, xanh 1/1 (lần đầu đỏ lúc build, xem cuối mục này).

Bảng phiên bản ở ARCHITECTURE.md mục 1 khớp `pubspec.lock`; số test ở đó (311 = 170 + 141, và 1 end-to-end) khớp cổng. `windows/` không đổi gì so với `bitcoin_ticker-v1.1.0`.

**CoinGecko, gọi trực tiếp `GET /api/v3/simple/price`** (đúng endpoint app gọi), ngày 2026-12-25:

- `ids=bitcoin,ethereum,litecoin` với cả 21 loại tiền của `currenciesList` → `200`, đủ 21 giá là số cho cả ba coin, **kể cả `ron`** (BTC 249699). Lý do giữ `RON` vẫn đúng.
- `ids=bitcoin,notacoin&vs_currencies=xyz` → `200 {"bitcoin":{}}`, khớp LESSONS và ca test `the currency is missing`.
- `vs_currencies=usd` → `{"bitcoin":{"usd":49994},"ethereum":{"usd":1593.05},"litecoin":{"usd":42.61}}`, cùng cấu trúc với `test/fixtures/coin_rates_usd.json`.

**Phá code có chủ ý** trên bản sao của HEAD ngoài project, mỗi lần một chỗ, chạy cả bộ 311 test. 11 chỗ, 8 chỗ có test đỏ:

| Chỗ phá | Test |
| --- | --- |
| Bỏ câu kiểm loại tiền trong `_showSaved` | đỏ |
| Bỏ câu kiểm `snapshot == null` trong `_showSaved` | đỏ |
| Lần tự làm mới không được đánh dấu `isAutoRefresh` | đỏ (14) |
| Lỗi im lặng vẫn bật SnackBar | đỏ (14) |
| Mở danh sách loại tiền không đếm lại 60 giây | đỏ (6) |
| `close()` không huỷ timer | đỏ (152) |
| `loadedAt` không đổi sang UTC | đỏ (3) |
| `saveSelectedCurrency` chạy ngoài hàng đợi | đỏ (1: chỉ bài trên đĩa thật) |
| `getSelectedCurrency` chạy ngoài hàng đợi | **xanh**, xem 7.1 |
| Lưu loại tiền trước khi đọc giá đã lưu | xanh; chỉ làm việc đọc đợi thêm một lần ghi, không đổi kết quả |
| Bỏ `flush: true` khi ghi file | xanh; độ bền khi mất điện không kiểm được bằng test |

**Test tạm** (trên bản sao, đã xoá):

- Bốn lần đổi loại tiền, mỗi lần mở danh sách ở giây 59, có một lần tự làm mới xen giữa: thứ tự request đúng (`usd, sgd, sgd, sek, sek, rub, rub, ron, ron`), file lưu có đủ giá và giờ của cả năm loại tiền cùng `selected_currency` đúng.
- Kịch bản của B28 (bấm Retry của lỗi `USD` khi thanh lỗi đang trượt ra và request `SGD` đang chạy): không có request thừa, màn hình kết thúc ở `SGD`. B28 là thiếu test, không phải lỗi của app.
- File lưu hỏng ngoài các ca đã có test: JSON lồng 20.000 tầng cho ra `?`; file có BOM vẫn đọc được loại tiền. Một giờ tải nằm sát giới hạn của `DateTime` (năm 275760) làm `formatPricesFrom` ném `RangeError` khi vẽ. App không bao giờ ghi ra giá trị đó, chỉ có thể do sửa tay, nên không đáng xử lý.

**Lỗi build end-to-end lần đầu** (`error C1083 … cpp_client_wrapper`, cùng lúc `flutter test` báo `PathNotFoundException` ở `native_assets.json`): **không tái hiện được** trên bản sao. Hai lệnh `flutter test` cùng lúc: 6/6 vòng xanh. `flutter build windows --debug` cùng lúc với `flutter test`: 2/2 lần build và 10/10 lần test xanh. Giải thích "hai lệnh Flutter dùng chung `build/`" vì vậy vẫn là suy đoán, chưa nên ghi vào LESSONS như một nguyên nhân. Không có dấu hiệu nào là lỗi của app.

## Tổng kết

**Kết luận: SẴN SÀNG PHÁT HÀNH 1.2.0.** Không có High hay Medium.

- **High (0)**, **Medium (0)**.
- **Low (3)**: 3.7, 7.1, 9.1. Gom thành mục **B39** trong BACKLOG.
- **Won't fix (2)**: 1.3, 4.3; lý do vẫn đúng.
- Các "Quyết định có chủ đích" đều còn đúng.
- Sáu phát hiện Low của lần trước (3.7, 4.1, 5.3, 6.2, 7.3, 9.1) đã đóng ở B32. Riêng một ý của 9.1 tái diễn: yêu cầu đã cài đặt vẫn nằm dưới tiêu đề "chưa làm", vì quy trình phát hành không có bước chuyển.
- B26, B27, B28, B31 còn mở. Đã xét lại, đều vẫn là Low và không chặn bản này. Số dòng ghi trong B31 đã trôi: ARCHITECTURE "dòng ~194/~195" nay là 309/310, `price_screen_test.dart` "dòng ~205" nay là 419. Ý đầu của B28 (số test ở ARCHITECTURE mục 1) hiện đã khớp.

Các chỗ tính năng gặp nhau, theo yêu cầu soát của bản này:

| Chỗ gặp nhau | Kết luận |
| --- | --- |
| Request chồng nhau (F8, F9, F10) | Mọi lần tải đi qua một câu chặn ở `coin_rates_cubit.dart:54`; request quá 30 giây bị huỷ, ngắn hơn chu kỳ 60 giây. Test đo được nhiều nhất một request mở cùng lúc, cả khi server treo |
| Ghi file chồng nhau (F6, F7) | Mọi lượt đọc, ghi đi qua một hàng đợi trong một singleton; mỗi lần lưu giữ các khoá khác |
| Timer khi đóng app | `close()` huỷ timer; `fetchRates` tạo timer sau `emit`, nên Cubit đã đóng không tạo được timer mới |
| Nhãn sau lỗi | Giờ và giá nằm trong cùng `snapshot`; màu suy từ state. Lỗi thì hổ phách, giữ qua lần tải lại, về màu thường khi tải xong |

Thứ tự sửa đề xuất (đều Low, không chặn, làm chung trong B39):

1. **9.1 (b)**, câu hướng dẫn ở MANUAL_TEST: nên sửa trước smoke 1.2.0, vì nó đụng một ca Cao. Không kịp thì dặn người dùng khi giao smoke.
2. **7.1**: thêm một test.
3. **3.7**: sửa bốn comment.
4. **9.1 (a)**: thêm bước vào `/release tag`; bản thân việc chuyển F6, F7, F8, F12 làm sau khi 1.2.0 có tag.

## Chi tiết

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 1.1 | OK | — | `lib/features/coin_rates/domain/**`, `lib/core/**` | `domain` chỉ import `equatable`, `fpdart`, `core/` và chính nó. `package:file` chỉ có ở `data` và `injection_container.dart`. |
| 1.2 | OK | — | `injection_container.dart:45-57` | Repository và hai data source đi qua interface. Cubit chỉ biết use case. |
| 1.3 | Won't fix | Low | `domain/constants/coin_constants.dart` | Giữ hằng số ở `domain` là chấp nhận được cho app cỡ này. `currenciesList` nay còn là luật của F6 (mã đã lưu có hợp lệ không), nên càng hợp với `domain`. |
| 1.4 | OK | — | `coin_rate_remote_data_source_test.dart` | Test `knows the CoinGecko id of every coin the app shows` giữ hai danh sách khớp nhau. |
| 1.5 | OK | — | `data/mappers/coin_rate_mapper.dart`, `injection_container.dart:29` | Mapper dạng extension, `_initCoinRates()`, `fpdart`. Chỗ lệch template (`SaveSelectedCurrency` nhận thẳng `String`) đã ghi lý do ở ARCHITECTURE mục 7. |
| 1.6 | OK | — | `injection_container.dart`, `main.dart:19,36` | Lifetime đúng: data source local giữ hàng đợi nên là singleton, Cubit là factory. `sl` chỉ dùng ở `injection_container.dart` và `main.dart`. |
| 2.1 | OK | — | `coin_rate_local_data_source.dart` (159 dòng), `coin_rate_remote_data_source.dart` (134), `coin_rates_cubit.dart` (109), `price_screen.dart` (156) | Bốn file lớn nhất đều còn một trách nhiệm rõ; chưa đáng tách. `PriceScreen` chỉ đọc state và gọi formatter. |
| 2.2 | OK | — | constructor của hai data source, repository, Cubit | `http.Client`, timeout, `FileSystem`, `LOCALAPPDATA`, `Clock`, chu kỳ đều vào qua constructor. `DateTime.now` chỉ có ở DI. |
| 2.3 | OK | — | ARCHITECTURE.md mục 8 | Chỉ ghi nhận. Thêm cache đã làm được mà không đổi hướng phụ thuộc; `domain` chỉ đổi vì yêu cầu hiển thị giờ của giá. |
| 3.1 | OK | — | `README.md`, CONVENTIONS.md, `analysis_options.yaml` | Có ghi, có link. |
| 3.2 | OK | — | `analysis_options.yaml` | Đủ ba chế độ strict và sáu rule; không có `// ignore` nào. |
| 3.3 | OK | — | — | `dart format` không đổi file nào. |
| 3.4 | OK | — | — | Tên file và hậu tố nhất quán, đúng bảng ở CONVENTIONS mục 1. |
| 3.5 | OK | — | — | `lib/` không có import tương đối. |
| 3.6 | OK | — | `test/features/coin_rates/` | Mirror đúng `lib/`; `test/integration/` theo luồng người dùng. |
| 3.7 | Issue | Low | `test/integration/currency_picker_flow_test.dart:14`, `min_window_size_flow_test.dart:16`, `price_flow_test.dart:12`, `stale_error_flow_test.dart:14` | Comment đầu file nói chỉ `http.Client` (hoặc "the HTTP boundary") bị thay, nhưng từ B08 cả bốn file cũng thay `FileSystem`. Ai chép mẫu theo comment mà quên thay `FileSystem` thì bài đọc đĩa thật và treo tới timeout (TESTING mục 4). Bốn file viết từ B08 trở đi ghi đúng. Đề xuất: thêm `FileSystem` vào bốn câu đó. |
| 4.1 | OK | — | `coin_rate_repository_impl.dart` | `ServerException`, `NetworkException`, `CacheException` ra đúng `Failure`, mỗi nhánh có test. Nhánh `SocketException` trần đã có test từ B32. |
| 4.2 | OK | — | `coin_rate_remote_data_source.dart:114-129`, `coin_rates_snapshot_model.dart:15-39` | Response hỏng: 6 kiểu đều ra `Unexpected response from CoinGecko`. File lưu hỏng: kiểm kiểu từng bước, coi như không có, có test. `as num` duy nhất còn lại (`coin_rate_model.dart:20`) chỉ nhận dữ liệu đã kiểm; giá đã lưu không đi qua nó. |
| 4.3 | Won't fix | Low | `coin_constants.dart:19` | Gọi lại ngày 2026-12-25: cả 21 loại tiền, kể cả `RON`, đều có giá. Giữ quyết định. |
| 4.4 | OK | — | `coin_rates_cubit.dart:84-90`, `price_screen.dart:24-35` | UI chỉ hiện `Failure.message`. Message của `CacheFailure` không tới được UI. |
| 4.5 | OK | — | `coin_rate_remote_data_source.dart:56-63` | Có message riêng, Retry, Refresh. Từ F8 app tự thử lại sau 60 giây, nên càng không cần backoff. |
| 5.1 | OK | — | `coin_rates_state.dart` | `sealed`, bất biến, `Equatable`; `hasFreshPrices` và `isSilent` đều nằm trong `props`. |
| 5.2 | OK | — | `coin_rates_cubit.dart:54,78,82,101-104` | Một lần tải một lúc. Giá đã lưu về muộn không đè giá mới và không hiện dưới loại tiền khác; phá từng câu kiểm thì có test đỏ. |
| 5.3 | OK | — | `coin_rates_cubit.dart:44-47,78,82,102` | Mỗi `await` đều kiểm `isClosed` trước khi `emit`. Có test đóng Cubit lúc đang tải, lúc đợi đọc file, và lúc đang tự làm mới. |
| 6.1 | OK | — | `price_screen.dart:18-38,76-91` | Thanh tiến trình, Refresh, Retry. Lỗi tự làm mới im lặng và chỉ đổi màu nhãn, đúng F8, F12. |
| 6.2 | OK | — | `flutter_window.cpp:13-14`, `price_screen.dart:51-53` | Nhãn, tên app và nút Refresh trọn vẹn ở 350×470, đo bằng font thật. Chuỗi giá dài nhất vẫn vừa: BTC theo RUB 4,099,913, theo IDR 920,955,935. IDR sắp thành 10 chữ số; `9,999,999,999 IDR` có cùng số chữ số và dấu phân cách với chuỗi RUB đã đo, nên không phải đổi cỡ cửa sổ. |
| 6.3 | OK | — | `price_formatter.dart`, `load_time_formatter.dart` | Giá: mã ISO, thập phân theo loại tiền. Giờ: 24 giờ, độ lệch GMT lấy theo lúc tải, có test cho múi giờ lẻ và múi giờ âm. |
| 6.4 | OK | — | — | Một `BlocConsumer`; chưa đo được rebuild thừa. |
| 6.5 | OK | — | `price_screen.dart:66-74` | Hai màu nhãn có test tương phản từ 4,5:1. Màu không phải dấu hiệu duy nhất: giờ trên nhãn cũng cho biết giá cũ. Cỡ chữ Windows lớn: nhãn và Refresh vẫn trọn ở 225%, tên app bị rút gọn từ khoảng 120%, đã ghi ở USER_MANUAL và CHANGELOG. |
| 7.1 | Issue | Low | `coin_rate_local_data_source.dart:53`; `coin_rate_local_data_source_test.dart:225` | Mọi lớp và mọi yêu cầu F1–F12 đều có test tự động và ca thủ công. Còn một chỗ hở: đưa `getSelectedCurrency` ra ngoài hàng đợi thì cả 311 test vẫn xanh, trong khi CONVENTIONS mục 2 đòi mọi hàm public đi qua hàng đợi và ba hàm còn lại đều có test giữ. Hôm nay vô hại, vì app chỉ gọi nó một lần trước khi có lần ghi nào. Đề xuất: thêm bài "đọc loại tiền khi lần lưu còn đang chạy", cùng dạng với bài của giá ở dòng 225. |
| 7.2 | OK | — | `coin_rate_remote_data_source_test.dart`, `coin_rate_local_data_source_test.dart` | Đủ ca biên của checklist, thêm: body dừng giữa chừng, request bị huỷ, file không đọc được, không ghi được, không phải UTF-8, thiếu `LOCALAPPDATA`. |
| 7.3 | OK | — | `tool/check.sh` | 100,0% và 93,1%, cách xa ngưỡng 90% và 70%. |
| 7.4 | OK | — | `test/fixtures/coin_rates_usd.json` | Cùng cấu trúc với response thật hôm nay. |
| 8.1 | OK | — | `pubspec.yaml` | Không bỏ lỡ bản major nào. `file` chuyển từ phụ thuộc bắc cầu sang trực tiếp, vẫn 7.0.1; lock không thêm package. |
| 8.2 | OK | — | `.fvmrc`, `pubspec.yaml:6` | Dart 3.14.0 thoả `sdk: ^3.10.0`. |
| 8.3 | OK | — | — | Không có secret; chỉ gọi `Uri.https`. File lưu chỉ có loại tiền, giá và giờ tải. |
| 8.4 | N/A | — | — | Chỉ build Windows. |
| 9.1 | Issue | Low | (a) `REQUIREMENTS.md:36`, `.claude/skills/release/SKILL.md:45-51`; (b) `MANUAL_TEST.md:41` | README, ARCHITECTURE, USER_MANUAL, CHANGELOG khớp code; LESSONS không có mục nào hết đúng. Hai chỗ cần sửa. **(a)** F6, F7, F8, F12 đã xong nhưng nằm dưới "Giai đoạn 2 (chưa làm)". Audit 1.1.0 đã báo đúng lỗi này cho F9–F11 và chỉ sửa kết quả; `/release tag` không có bước chuyển yêu cầu sang "Đã có", nên bản nào cũng lặp lại. Đề xuất: thêm bước đó vào lượt hai của skill. **(b)** Thanh lỗi biến mất vì tự làm mới thì tài liệu bảo "làm lại từ thao tác 1". Với ST-F4-02 (Cao), điều đó xảy ra khi người dùng bật mạng quá chậm ở thao tác 2; lúc ấy mạng đã có, làm lại thao tác 1 không ra lỗi và ca bị ghi nhầm là không đạt. Đề xuất: thêm "với ST-F4-02 thì tắt mạng lại trước". Các ca còn lại đều có thể đạt và có thể hỏng với code hiện tại. |
