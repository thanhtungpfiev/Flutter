# B58 — F17: Log ghi vị trí trong mã nguồn, console có màu theo mức

Yêu cầu: F17 trong [settings-and-log.md](../requirements/settings-and-log.md) · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — sửa `lib/core/logging/`, thêm một tham số vào `AppLogger.log()`; không thêm package, thư mục, DI hay state

## Quyết định đáng chú ý

- **Vị trí được tự lấy từ stack trace lúc ghi**, nơi ghi không phải gõ tên file hay hàm, nên sửa code thì vị trí không cũ đi.
- **Hàm chỉ ghi hộ thì nói rõ bằng `forCaller: true`**, và dòng log trỏ vào hàm gọi nó. Có bốn hàm như vậy: `onChange`, `_logLoad`, `_logDone`, `_warn`. Dòng đổi mức log trỏ vào nơi gọi đổi mức.
- **Bản release của app có đủ vị trí** (thử 2026-12-28 trên bản sao tạm, build release Windows, đọc file log thật): cả bốn mức, đổi state, đọc và ghi file lưu, tải lỗi, lỗi không ai bắt có và không có stack trace đều đúng. Chỉ khác bản debug là stack trace không có số cột.
- **Màu là mã ANSI, tô từng dòng riêng**, không mở một lần ở đầu sự kiện: `flutter run` in chữ của nó xen vào giữa các dòng của app, tô riêng thì không lem. Đã chạy `flutter run -d windows`: mã màu ra tới terminal nguyên vẹn, file log không có mã nào.
- **Giá phải trả**: 145 trong 976 test hiện có đỏ vì dạng dòng đổi; tắt riêng hai phần định dạng thì cả 976 xanh, nên không hành vi nào khác bị đụng.
- Đã loại: gõ tay tên hàm ở mỗi chỗ ghi (dễ cũ); đếm số khung cần bỏ (closure và `fold` làm số đó đổi); danh sách tên hàm ghi hộ nằm trong logger (đổi tên hàm là sai âm thầm); `@pragma('vm:invisible')` (ẩn hàm khỏi cả stack trace của lỗi thật); package `stack_trace` (chỉ cần một biểu thức chính quy).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `logging/source_location.dart` | thêm | Hai hàm thuần: chuỗi stack trace vào, `<file>:<dòng> <hàm>` hoặc `null` ra. Tách khỏi logger để test được bằng stack của bản release, thứ `flutter test` không sinh ra được. Phần bên trong của `core/logging/`, nơi khác không import |
| core | `logging/app_logger.dart` | sửa | Lấy vị trí, chèn `[…] ` trước nội dung; `forCaller`; tô màu lúc gọi `_console`. `LogEntry`, `LogFileWriter`, `uncaught_errors.dart` không đổi: hai loại dòng đầu file không đi qua chỗ chèn nên tự không có vị trí |
| core | `storage/local_store.dart` | sửa | `_logDone`, `_warn` truyền `forCaller: true` |
| presentation | `cubit/coin_rates_cubit.dart` | sửa | `onChange` và cả hai lời gọi trong `_logLoad` truyền `forCaller: true` |

Data source remote và `createApp()` ghi thẳng trong hàm làm việc nên giữ nguyên. Không xoá file nào.

```dart
// core/logging/source_location.dart
String? callSiteIn(String stackTrace, {bool forCaller = false}); // của StackTrace.current lúc ghi
String? errorSiteIn(String stackTrace);                          // của stack trace đi kèm lỗi

// AppLogger; forCaller: hàm gọi log() chỉ ghi hộ hàm đã gọi nó
void log(LogLevel level, String message, {Object? error, StackTrace? stackTrace, bool forCaller = false});
```

## Luồng

1. **Đọc một khung.** Dạng `#4      Lớp.hàm.<anonymous closure> (package:bitcoin_ticker/a/b.dart:24:47)`; bản release không có `:47`. Biểu thức nhiều dòng `^#\d+ +(.+) \((.+?):(\d+)(?::\d+)?\)$`. Dòng không khớp (`<asynchronous suspension>`, khung không có số dòng, stack đã lược ký hiệu) thì bỏ qua. Tên file là phần sau dấu `/` cuối.
2. **Tên hàm.** Cắt từ `.<anonymous closure>` đầu tiên trở đi. Constructor: `new Foo.named` thành `Foo.named`, `new Foo` thành `Foo.new`. Mọi dạng khác giữ như máy ảo ghi, vì đã đúng `Lớp.hàm` hoặc `hàm`: đã thử top-level, static, getter, extension, enum, mixin, lớp và hàm generic (không kèm kiểu), `async` trước và sau `await`, `async*`, `sync*`; JIT và AOT ra như nhau.
3. **`callSiteIn`.** Bỏ các khung ở đầu thuộc `package:bitcoin_ticker/core/logging/app_logger.dart`, khung kế là nơi ghi. `forCaller`: từ đó lấy khung đầu tiên vừa thuộc app vừa có tên hàm (sau bước 2) khác nơi ghi. Nhờ so tên mà closure trong `_logLoad` và khung của `fpdart`, `bloc` ở giữa đều được bỏ qua. Không thấy khung nào như vậy thì trả `null`, không lùi về hàm ghi hộ: trỏ sai hàm còn tệ hơn thiếu vị trí. "Thuộc app" là URI bắt đầu bằng `package:bitcoin_ticker/`, hoặc `file:` (code trong `test/`; bản chạy thật không có).
4. **`errorSiteIn`**, cho `logUncaught`: khung đầu tiên thuộc app; không có thì khung đầu tiên đọc được; không có nữa thì `null`.
5. **Ghi một sự kiện.** Chỉ sau câu kiểm `wanted` có sẵn trong `_record` mới lấy `StackTrace.current`, nên sự kiện bị lọc không tốn gì (chi phí đo được ở ARCHITECTURE mục 7). `log()` luôn dùng `StackTrace.current`, kể cả khi có `stackTrace` của lỗi: dòng tải lỗi trỏ vào `fetchRates`, nơi phát sinh nằm ở stack ngay dưới. `setFileLevel` cũng dùng `callSiteIn`.
6. **Trước `start()`**: vị trí nằm trong nội dung được dựng ngay lúc gọi, nên sự kiện đang giữ không mất vị trí.
7. **Không ra vị trí**: `null` thì không chèn gì. `callSiteIn`, `errorSiteIn` nhận chuỗi nên không ném, và không có `try`/`catch` riêng quanh chúng. Chỉ `toString()` của stack trace đi kèm mới có thể ném: `_record` đổi nó ra chữ đúng một lần, ở một chỗ có `catch` trả chuỗi rỗng, rồi dùng chuỗi đó cho cả vị trí (`errorSiteIn`) lẫn phần stack trace của nội dung. Sự kiện khi đó được ghi như lỗi không có stack trace; trước đây nó bị mất.
8. **Màu.** Tại chỗ gọi `_console`, mỗi dòng của `entry.text` thành `\x1B[<mã>m<dòng>\x1B[0m`: `DEBUG` 90, `INFO` 32, `WARNING` 33, `ERROR` 31. Không cần cờ mới: bản release có `console: null`, còn file nhận `entry.bytes`, không qua bước này.

## Điểm chạm cho test

- Dựng app: `await init(console: lines.add)` rồi gỡ và đăng ký lại trong `sl` (`lib/injection_container.dart`) `http.Client`, `FileSystem`, `Clock` (`DateTime Function()`) trước `await createApp()` (`lib/main.dart`); `tearDown` gọi `sl.reset()`. Không truyền `console` là cách bản release dựng. Log ở `<Platform.environment['LOCALAPPDATA']>\bitcoin_ticker\logs`, file lưu ở `bitcoin_ticker\local_store.json`, khoá mức `log_level`, `console_log_level` (giá trị `debug`, `info`…).
- `console` nhận mỗi sự kiện một chuỗi, stack trace nằm trong cùng chuỗi. Màu là mã ANSI: mỗi dòng trong chuỗi mở bằng `\x1B[<số>m` và đóng bằng `\x1B[0m`; số của xám là `90`, đỏ `31`, xanh lá `32`, vàng `33`.
- Dựng riêng logger: `AppLogger` (`lib/core/logging/app_logger.dart`), `start([LogLevels levels])`, `setFileLevel(LogThreshold level)`, `logUncaught(Object error, StackTrace? stackTrace)`, và `log(LogLevel level, String message, {Object? error, StackTrace? stackTrace, bool forCaller = false})`; tham số mới `forCaller: true` là cách một hàm khai rằng nó chỉ ghi hộ hàm đã gọi nó. Sự kiện chỉ ra file và console sau `start()`.
- Helper có sẵn ở `test/helpers/log_disk.dart`: `MemoryFileSystem memoryDisk()` (đĩa giả kiểu Windows); `class TestClock { DateTime now; Duration offset; }` (đồng hồ bài test tự chỉnh, `TestClock()` là 14:05:32.123 ngày 2026-12-28, GMT+7); `AppLogger buildLogger(FileSystem fileSystem, TestClock clock, {String? folderPath = logFolder, String? localAppDataPath = localAppData, void Function(String event)? console})`, chưa `start()`; `Future<void> settle(WidgetTester tester)` chờ ghi xong; `List<String> logNames(FileSystem fileSystem)` là tên các file trong `logFolder`; `List<String> logLines(FileSystem fileSystem, String name)` là các dòng của một file. `logFolder`, `localAppData` là hằng ở cùng file, dành cho logger dựng riêng; app dựng bằng `init()` ghi vào thư mục ở gạch đầu dòng thứ nhất.
- Tên hàm trong `lib/`: "hàm tải giá" của F17 là `CoinRatesCubit.fetchRates`, không phải `getCoinRates` (hàm gửi request). Lớp `CoinRatesCubit` (`coin_rates_cubit.dart`) có `fetchRates`, `_showSaved` (hiện giá đã lưu), `onChange`, `_logLoad`; lớp `LocalStore` (`local_store.dart`) có `read`, `update`, và `_readForSave` (đọc nội dung cũ trong lúc lưu); lớp `CoinRateRemoteDataSourceImpl` (`coin_rate_remote_data_source.dart`) có `getCoinRates`; `createApp` ở `main.dart`. Số dòng thì đọc file nguồn để đối chiếu, không ghi cứng; lời gọi trải nhiều dòng thì số dòng là dòng có tên hàm được gọi (`log(`, `emit(`).
- Khung stack: code của app có URI `package:bitcoin_ticker/…`, code trong file test có URI `file:///…`; logger coi cả hai là code của app. Hàm khai báo ngay trong `main` của file test mang tên `main.<hàm>`. Hàm khai báo trong thân một `test(...)` chỉ mang tên `main`: hàm ghi hộ đặt ở đó trùng tên với nơi gọi nên dòng log mất vị trí. Khai báo ở top-level hoặc trong một lớp để tránh.
- Stack trace dựng sẵn: `StackTrace.fromString(...)`, mỗi khung một dòng dạng `#0      Foo.bar (package:flutter/src/a.dart:12:3)`. Lỗi không ai bắt đi qua `logUncaughtErrors(AppLogger logger, {bool printsToConsole = true})` (`lib/core/logging/uncaught_errors.dart`); gọi `FlutterError.onError` hoặc `PlatformDispatcher.instance.onError` trực tiếp, và trả cả hai về giá trị cũ trong thân test.
- Helper mới, `implementer` viết ở `test/helpers/log_disk.dart`: `String withoutColor(String event)` bỏ mọi mã ANSI; `String withoutLocation(String log)` bỏ phần `[…] ` ngay sau mức ở mỗi dòng đầu sự kiện.
- Bài mới của `tester` đặt ở file mới `test/integration/log_location_flow_test.dart`; các file integration có sẵn do `implementer` sửa.

## Test cần viết

| Test (unit) | Tiêu chí |
| --- | --- |
| `source_location_test`, bảng khung có và không có số cột: `reads file, line and function` (hàm của lớp, top-level, closure lồng nhau, constructor có và không có tên, extension) · `skips lines that are not frames` | Vị trí; hàm không tên; bản release |
| `source_location_test`: `forCaller skips the writer, its closures and other packages` · `forCaller gives nothing when no other function of the app is on the stack` · `gives nothing for an empty, stripped or unreadable stack trace` · `takes the first frame of the app for an error, else the first frame` | Trỏ vào đâu; Không có vị trí |
| `app_logger_test`: `writes the line that called log, at each level, to the file and the console` (đọc chính file test để đối chiếu số dòng) · `keeps the location of an event from before start` · `writes no location on the two first lines of a file, but one on the level change` | Vị trí; Không có vị trí |
| `app_logger_test`: `writes an uncaught error without brackets when it has no stack trace` · `keeps an event whose stack trace cannot be printed` | Không có vị trí |
| `app_logger_test`: `colors every line of an event by its level and resets it` (bốn mức, có stack trace) · `prints the file content once the colors are taken out` · `writes no color to the file` | Màu |
| `local_store_test`, logger thật với `console`: đọc, lưu, đọc trong lúc lưu, đọc lỗi, lưu lỗi trỏ vào `read`, `update`, `_readForSave` | Dòng đọc, ghi |
| `coin_rates_cubit_test`, logger thật với `console`: đổi state trong `fetchRates` và `_showSaved`; tải được, tải lỗi, tự làm mới lỗi trỏ vào `fetchRates` | Dòng đổi state; dòng tải lỗi |

- **Test có sẵn phải sửa** (145 bài: `app_logger` 39, `log_file_writer` 7, `log_limits` 7, `log_level_flow` 50, `price_load_log_flow` 34, `log_file_flow` 4, `log_file_app_flow` 3, `main_test` 1): chỉ đổi cách so dạng dòng bằng hai helper trên, không bớt `expect` nào. Bài đếm byte (`infoLineBytes`) ghi sự kiện qua một hàm top-level chung trong `log_disk.dart` để độ dài vị trí cố định, và tính độ dài đó từ một dòng thật. `FakeAppLogger` thêm `forCaller`.
- Integration (`tester`): bốn mức trong file và trên console qua app thật; đổi state; đọc, ghi `local_store.json`; tải lỗi ở cả `ERROR` và `WARNING`; lỗi không ai bắt đủ ba trường hợp; sự kiện trước khi log khởi động; màu, và console bỏ màu giống file; file không có mã màu; bản release không in. End-to-end không thêm bài: bài có sẵn chỉ đọc dòng đầu của file.

## Kiểm trên bản chạy thật

1. `fvm.bat flutter build windows --release`, rồi chạy file `.exe` với biến `LOCALAPPDATA` trỏ vào một thư mục tạm (đã có `bitcoin_ticker\local_store.json` chứa `{"log_level":"debug"}`), đợi giá hiện, đóng app, đọc file log: mọi dòng trừ dòng đầu có vị trí, không dòng `State changed to …` nào ghi `onChange`.
2. `fvm.bat flutter run -d windows`, chuyển output ra file: dòng `INFO` có `\x1B[32m` và `\x1B[0m`. Màu nhìn bằng mắt để người dùng kiểm ở ST-F17-02.
3. Bước 1 khác kết quả đã thử (thiếu vị trí, sai hàm): dừng, không commit, báo lại kèm vài dòng stack trace thô của bản đó. Không thêm đường dự phòng đoán mò.

## Tài liệu phải cập nhật

- ARCHITECTURE và CONVENTIONS: `architect` đã viết (2026-12-28), đi cùng commit cài đặt. `implementer` đối chiếu với code, rồi sửa số test ở ARCHITECTURE mục 1 và bảng mục 9.
- `implementer`: dòng F15 (Dạng dòng), F16 (Console) theo bảng của F17; ST-F17-01, ST-F17-02 sang `Áp dụng` và dời lên mục 6; USER_MANUAL, CHANGELOG, TESTING mục 2 và 4 (console có màu, hai helper); BACKLOG tick B58. LESSONS: khung stack của bản release không có số cột.

## Ngoài phạm vi

- Tắt hay đổi màu, tô màu lỗi do Flutter tự in, vị trí bấm được, bảng `Settings` (B56).

## Rủi ro và câu hỏi mở

- Build bằng `--split-debug-info` hoặc `--obfuscate` thì mất vị trí: stack chỉ còn địa chỉ, dòng log không có ngoặc nhưng vẫn được ghi (đã thử dạng stack bằng `dart compile exe -S`). `tool/release.sh` không dùng cờ nào trong hai cờ đó (ARCHITECTURE mục 7).
- Extension không đặt tên hiện là `_extension#0.hàm`, theo cách máy ảo đặt tên. App chưa ghi log từ extension nào.
- Kiến trúc: đạt (2026-12-28). Thử lại độc lập bằng một bản cài đặt nháp của đúng thiết kế này, trên bản sao tạm, ở `flutter test` và ở bản release Windows: dòng đổi state, tải giá (được và lỗi), request, đọc và ghi file lưu đều ra đúng hàm, kể cả sau `await`. Lỗi đọc, lỗi ghi file lưu chỉ thử ở `flutter test`; chưa chạy `_warn` trong `_readForSave` và dòng quá hạn 5 giây của `createApp()`, hai chỗ này cùng dạng với các chỗ đã thử.
