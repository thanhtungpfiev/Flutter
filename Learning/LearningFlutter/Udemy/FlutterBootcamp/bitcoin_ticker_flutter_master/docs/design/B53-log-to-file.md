# B53 — F15: Ghi log ra file

Yêu cầu: F15 trong [settings-and-log.md](../requirements/settings-and-log.md), phần nền và hai nguồn đầu tiên · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — loại hạ tầng mới (logging), thư mục mới `lib/core/logging/`, thêm một đăng ký DI

## Quyết định đáng chú ý

- **Ghi log không bao giờ bắt app chờ.** Nơi phát sự kiện chỉ xếp nó vào hàng đợi trong bộ nhớ rồi đi tiếp; việc ghi chạy nền, bắt đầu ngay. Không có bộ đếm "gom 1 giây rồi ghi": đo trên đĩa thật, 500 sự kiện vào file sau 27 ms.
- **Tự viết một lớp nhỏ, không thêm package.** `logger` 2.8.0 có sẵn ghi file, nhưng dùng `dart:io` thẳng (không thay được bằng đĩa giả), kiểm cỡ file bằng `Timer.periodic` nên file vượt mức rồi mới đổi tên, và xoá theo số file chứ không theo ngày. Phần khó của F15 vẫn phải tự viết.
- **Phiên bản app lấy từ `appBuildName`, `appBuildNumber` có sẵn trong Flutter 3.50.1**, do công cụ build chép từ `pubspec.yaml`. Đã thử bản release: đổi `1.4.7+9` thành `1.5.0+10` rồi build lại, app báo đúng số mới, không phải sửa chỗ nào khác. Không có `version` thì ghi `unknown`. Log ghi cả số sau dấu cộng (`1.3.0+4`), vì F15 đòi trùng `version`.
- **Ổ đĩa treo**: quá 30 giây thì bỏ lượt ghi đó, sự kiện sau thử lại ở file mới. Không ghi được lâu dài thì giữ tối đa 10 MB sự kiện mới nhất trong bộ nhớ, cũ hơn thì bỏ.
- **`package:file` 7.0.1 (bản mới nhất) âm thầm bỏ qua yêu cầu "chỉ tạo nếu chưa có"**: thử 5 logger mở cùng lúc thì chúng ghi chung file. Riêng bước tạo file phải gọi thẳng `dart:io`; làm vậy thì 20 lượt thử đều ra đủ 5 file.
- Cách ghi dưới đây đã chạy thử trên bản sao tạm: 597 trong 598 test hiện có được chạy và đều xanh, không phải sửa bài nào; bài còn lại (`windows_runner_test.dart`) chỉ đọc `main.cpp`. Bốn điểm sửa sau khi `architect` soát (luồng 3, 4, 5 và `unknown`) chưa có trong bản thử đó; riêng cách tạo file ở luồng 4 đã thử riêng.

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `logging/log_entry.dart` | thêm | Khai báo `LogLevel`, `LogTime`, `LogEntry`: một sự kiện đã thành byte UTF-8. Phần bên trong |
| core | `logging/log_file_writer.dart` | thêm | Hàng đợi, chuyển file, giữ 5 ngày, tối đa 50 MB. Chỉ `AppLogger` dùng |
| core | `logging/app_logger.dart` | thêm | `export 'log_entry.dart' show LogLevel;`. File duy nhất nơi khác import: lọc mức, thay đường dẫn, dựng nội dung |
| core | `logging/uncaught_errors.dart` | thêm | Nối hai chỗ nhận lỗi không ai bắt vào logger |
| core | `utils/gmt_offset.dart` | thêm | `machineGmtOffsetAt` dời từ `load_time_formatter.dart` sang, không đổi nội dung; sửa import ở `price_screen.dart`, `integration_test/app_test.dart` |
| — | `injection_container.dart` | sửa | Hằng `const String appVersion`: `appBuildName`, thêm `+appBuildNumber` khi có; `appBuildName` là `null` thì là `unknown`; `registerLazySingleton<AppLogger>`; đọc `LOCALAPPDATA`, thiếu hoặc rỗng thì `folderPath` là `null`; thư mục log ghép ở đây |
| — | `main.dart` | sửa | `main()`: sau `init()` gọi `logUncaughtErrors(sl<AppLogger>())`. `createApp()`: dòng đầu là `sl<AppLogger>().start()`, không `await` |

```dart
// log_entry.dart; app_logger.dart exports LogLevel
enum LogLevel { debug, info, warning, error }
typedef LogTime = ({DateTime wall, Duration gmtOffset}); // wall: giờ máy, chứa trong DateTime UTC như formatPricesFrom

class LogEntry { LogEntry(LogTime time, LogLevel level, String text); LogTime get time; String get day; Uint8List get bytes; }

class LogFileWriter {
  LogFileWriter({required FileSystem fileSystem, required String folderPath, required String appVersion, required LogTime Function() now, required Duration stuckAfter});
  void start(LogTime at);   // xếp dòng mở app; đã có dòng đó thì không làm gì
  void add(LogEntry entry); // không ném, không trả Future
}

class AppLogger {
  AppLogger({required FileSystem fileSystem, required String? folderPath, required String? localAppDataPath, required String appVersion, required Clock now, Duration Function(DateTime time) gmtOffsetAt = machineGmtOffsetAt, Duration stuckAfter = const Duration(seconds: 30)});
  void start();
  void log(LogLevel level, String message, {Object? error, StackTrace? stackTrace});
}

void logUncaughtErrors(AppLogger logger);
```

`AppLogger` tự dựng `LogFileWriter`; `folderPath` là `null` thì không dựng và mọi lời gọi không làm gì. Không có interface: chỉ một cài đặt, test thay `FileSystem`. 10 MB, 50 MB, 5 ngày là hằng số.

## Luồng

1. **Một sự kiện.** `log()` bỏ mức dưới `INFO`; lấy giờ và độ lệch GMT ngay lúc gọi; gộp `message: <runtimeType>: <error>` thành một dòng (xuống dòng đổi thành dấu cách, để stack trace nằm ngay sau dòng lỗi và nội dung lạ không giả được một dòng log); stack trace ở các dòng dưới; thay đường dẫn trên cả khối; mã hoá; xếp hàng. Cả hàm nằm trong `try`/`catch` nuốt lỗi, vì `toString()` của lỗi cũng có thể ném.
2. **Vòng ghi.** Không có lượt nào đang chạy thì bắt đầu ngay; mỗi lúc một lượt nên đúng thứ tự. Mỗi lượt lấy mọi sự kiện đang chờ cùng ngày và còn vừa file, ghi bằng **một** `writeAsBytes(mode: append)`: mở, ghi, đóng, nên giữa hai lượt không giữ file và Notepad mở được. Vòng ghi là hàm `async` bật khi cần, **không** giữ `Future` có sẵn làm hàng đợi (LESSONS, bẫy FakeAsync), không dùng `Timer` nào ngoài hạn 30 giây của `Future.timeout` (tự huỷ khi lượt xong), không dùng `RandomAccessFile` ở đường bình thường (bản trong bộ nhớ của nó đặt `Timer`, làm đỏ các `testWidgets` khác).
3. **Mở file mới.** Tạo thư mục → liệt kê file đúng tên → xoá ngày cũ → tạo file → ghi dòng đầu cùng các sự kiện trong một lần. Dòng đầu tuỳ lần mở app này đã ghi được file nào chưa: chưa thì `App <phiên bản> started`, rồi thì `App <phiên bản>, continued from <file trước>` (mang giờ của sự kiện ngay sau). Dòng `started` là một sự kiện, mang giờ gọi `start()`, luôn đứng đầu hàng đợi và chỉ có **một** trong mỗi lần mở app: `start()` xếp nó; `log()` chạy trước `start()` thì `add` tự xếp nó ngay trước sự kiện đó, cùng giờ, và `start()` gọi sau không làm gì. File tạo rồi mà chưa ghi được gì, hoặc của lượt treo chưa biết kết quả, không tính là file trước. Tên file theo giờ lúc tạo; khác ngày với sự kiện đầu (sự kiện của hôm qua ghi được muộn) thì theo giờ của sự kiện, để tên và nội dung cùng ngày.
4. **Trùng tên.** Số thứ tự là số lớn nhất đang có của giây đó cộng 1 (không lấp chỗ file đã xoá, để thứ tự cũ mới không đảo). `LocalFileSystem`: gọi thẳng `create(exclusive: true)` của `File` trong `dart:io`, không `exists()` trước; `PathExistsException` thì thử số kế tiếp. File system khác: `existsSync()` rồi `createSync()` liền nhau, không `await` ở giữa; đã có thì thử số kế tiếp. Tách hai việc bằng `await` thì 5 lần mở cùng lúc trên `MemoryFileSystem` đều nhận một tên; làm liền nhau thì ra 5 tên, cả khi bọc trong `FaultyFileSystem` (đã thử).
5. **Khi nào chuyển.** Theo **ngày của sự kiện**, không theo lúc ghi: sự kiện 23:59:59,9 ghi lúc 00:00 vẫn vào file cũ. File mới ra đời cùng sự kiện đầu tiên sau nửa đêm, không có hẹn giờ. Kích thước cộng sự kiện kế tiếp vượt 10 MB thì chuyển; đúng bằng thì vẫn vừa. Sự kiện không vừa cả một file mới, tức **dòng đầu cộng sự kiện** vượt 10 MB, thì cắt cuối theo ranh giới ký tự và thêm ` [truncated]`, sao cho dòng đầu, phần còn lại, đuôi này và dấu xuống dòng không quá 10 MB; đúng bằng 10 MB thì không cắt. File đang ghi bị người dùng xoá thì sang file mới.
6. **Giữ 5 ngày.** Tên khớp `^\d{4}-\d{2}-\d{2}_\d{6}(-N)?\.log$` với N ≥ 2, ngày giờ có thật, là file, phân biệt hoa thường. File đã liệt kê mà không đọc được cỡ (cửa sổ khác vừa xoá) thì bỏ qua; tên có N quá lớn cho `int` cũng bỏ qua. Giữ ngày của file sắp mở và 4 ngày gần nhất trước nó; ngày trong tương lai (đồng hồ từng sai) không xoá. Thứ tự cũ mới so theo ngày, giờ, rồi số (`-10` sau `-9`), không so chuỗi.
7. **50 MB.** Trước mỗi lần ghi: tổng cộng phần sắp ghi vượt mức thì liệt kê lại, xoá từ cũ nhất, bỏ qua file đang ghi và file không xoá được. Vẫn vượt thì **không ghi**, coi như lượt lỗi. Tổng được nhớ từ lần liệt kê gần nhất cộng các lần ghi sau đó; một lượt treo trả về thì tổng đó hết tin được, lần ghi kế tiếp liệt kê lại (luồng 9).
8. **Lượt lỗi.** Sự kiện về lại đầu hàng, vòng ghi dừng; sự kiện kế tiếp kích hoạt thử lại. Ghi được nửa chừng thì file dài hơn số byte đã biết: lượt sau `truncate` về số cũ rồi ghi lại, nên không mất, không trùng. Lượt gần nhất lỗi thì hàng đợi tối đa 10 MB, bỏ từ cũ nhất, chừa dòng mở app; ổ đĩa ghi được thì không bao giờ bỏ.
9. **Treo.** Quá `stuckAfter` thì đánh dấu bỏ lượt: file của nó không dùng nữa, sự kiện về lại hàng; sau mỗi `await`, lượt bị bỏ tự dừng mà không đụng trạng thái. Sự kiện sau thử lại ở file mới. Tối đa 3 lượt treo cùng lúc rồi thôi thử tới khi một lượt trả về, để không chiếm luồng IO mà `local_store.json` cần. Lệnh ghi bị treo sau đó lại chạy xong thì vài dòng có thể nằm ở cả hai file; chấp nhận, thà trùng còn hơn mất. File của lượt đó không được coi là file trước, và byte nó ghi thêm được tính vào 50 MB ở lần ghi kế tiếp.
10. **Thay đường dẫn.** Một `RegExp` dựng từ `localAppDataPath`: tách theo `\` và `/`; giữa hai phần là một hay nhiều `\`, `/`, `%5C`, `%2F`; mỗi ký tự ngoài chữ và số ASCII khớp cả dạng `%XX` UTF-8; `caseSensitive: false`, `unicode: true`. Không đòi ranh giới ở cuối: `...\AppData\LocalLow` thành `%LOCALAPPDATA%Low`, vẫn giấu được tên. Đường dẫn rỗng thì không thay gì.
11. **Lỗi không ai bắt.** Giữ handler cũ của `FlutterError.onError` và `PlatformDispatcher.instance.onError`; ghi log rồi gọi handler cũ. Cái thứ hai trả đúng giá trị handler cũ trả, không có thì `false`, để engine vẫn in ra console như trước. Mỗi lỗi chỉ đi một trong hai đường. Mọi lỗi của vòng ghi bị nuốt tại chỗ, nên lỗi của logger không quay lại thành lỗi không ai bắt. Lỗi trước khi `init()` xong không ghi được.

B54 gọi `log` với `AppLogger` nhận qua constructor; B55 đổi ngưỡng `INFO` cố định thành mức chọn được và thêm nhánh console trong `log()`; bước 6 là hàm riêng để chạy được khi `Off`. Không làm trước gì cho hai mục đó.

## Điểm chạm cho test

- Import `lib/core/logging/app_logger.dart`, có `enum LogLevel { debug, info, warning, error }` và `AppLogger({required FileSystem fileSystem, required String? folderPath, required String? localAppDataPath, required String appVersion, required Clock now, Duration Function(DateTime time) gmtOffsetAt = machineGmtOffsetAt, Duration stuckAfter = const Duration(seconds: 30)})`; `void start()` (báo app vừa mở), `void log(LogLevel level, String message, {Object? error, StackTrace? stackTrace})`. `folderPath` là đường dẫn đầy đủ của thư mục `logs`; `Clock` là `DateTime Function()` ở `lib/core/utils/typedefs.dart`; `gmtOffsetAt` trả độ lệch múi giờ của máy tại một thời điểm; `stuckAfter` là hạn chờ một lần ghi.
- Dựng riêng: `AppLogger` với `MemoryFileSystem(style: FileSystemStyle.windows)`, `folderPath: r'C:\Users\An\AppData\Local\bitcoin_ticker\logs'`, `localAppDataPath: r'C:\Users\An\AppData\Local'`, `now` và `gmtOffsetAt` cố định. Hai `AppLogger` trên cùng một đĩa là hai lần mở hoặc hai cửa sổ.
- Dựng qua app: `init()` đăng ký `AppLogger` (lazy singleton) trên `FileSystem` và `Clock` của `sl`, gốc là `Platform.environment['LOCALAPPDATA']`; `createApp()` gọi `start()`. Cần múi giờ, gốc hay đĩa giả khác thì gỡ đăng ký `AppLogger` và đăng ký bản tự dựng trước `createApp()`.
- Phiên bản app của bản đang chạy: hằng `String appVersion` trong `lib/injection_container.dart`.
- Lỗi không ai bắt: `void logUncaughtErrors(AppLogger logger)` ở `lib/core/logging/uncaught_errors.dart`. `main()` gọi nó, `createApp()` thì không, nên bài test tự gọi `logUncaughtErrors(sl<AppLogger>())` trước `createApp()`. Phát lỗi giao diện: widget ném trong `build`, hoặc `FlutterError.reportError(...)`, rồi `tester.takeException()`. Phát lỗi bất đồng bộ: gọi `PlatformDispatcher.instance.onError!(error, stackTrace)`; lỗi ném thật trong `testWidgets` bị khung test giữ, không tới đó. Nhớ giá trị cũ của `FlutterError.onError` và `PlatformDispatcher.instance.onError`, trả lại khi xong.
- Chờ: `testWidgets` với `await tester.pump(const Duration(milliseconds: 10))` vài lần. Bài giả ổ đĩa treo phải `pump` quá `stuckAfter` trước khi hết thân test, nếu không khung test báo còn timer.
- Helper `test/helpers/faulty_file_system.dart`: `enum DiskFault { none, writeFails, writeStopsHalfway, hangs, deleteFails }`; `FaultyFileSystem(FileSystem delegate, {required String folder})` với `DiskFault fault` đổi được lúc chạy, chỉ ảnh hưởng thứ nằm trong `folder` (`folder` cũng có thể là một file). `writeFails`: tạo và ghi đều ném, kể cả hàm `...Sync`. `hangs`: thao tác bất đồng bộ bắt đầu lúc đó không xong cho tới khi gọi `releaseHung()`; hàm `...Sync` vẫn chạy; đặt thêm `onlyWritesHang = true` thì chỉ lệnh ghi treo. `vanished` là đường dẫn của một file vẫn được liệt kê nhưng đọc cỡ thì ném.
- Setup chung của unit test ở `test/helpers/log_disk.dart`.
- Chữ trong file: dòng đầu do mở app `App <phiên bản> started`; dòng đầu do ghi tiếp `App <phiên bản>, continued from <tên file>`; `Uncaught error: <kiểu lỗi>: <nội dung lỗi trên một dòng>`; đuôi ` [truncated]` khi một sự kiện cùng dòng đầu quá lớn cho một file.

## Test cần viết

Unit ở `test/core/logging/`, chạy bằng `testWidgets` với `MemoryFileSystem`, trừ hai bài đĩa thật dùng `test()` và thư mục tạm. `FaultyFileSystem` kế thừa `ForwardingFileSystem`; `file()`, `directory()`, `childFile()` và kết quả `list()` đều phải trả bản bọc, nếu không `createSync` lọt ra ngoài phần giả lỗi.

| Test | Tiêu chí F15 |
| --- | --- |
| `creates a file named after the local time of the machine` · `starts another file for a second start in the same second` · `numbers past a file that was deleted` · `two loggers started at once take two names` (đĩa giả, không `pump` giữa hai lần `start()`) | Chỗ lưu |
| Đĩa thật: `windows opened at the same time write one file each` · `another program can read the file between writes` | Hai cửa sổ; Notepad |
| `starts a new file for the first event after midnight` · `keeps an event from before midnight in the old file even when written after` · `uses the time zone of the event, also across a daylight saving change` | Qua nửa đêm |
| `fills a file to exactly 10 MB, then moves on without losing or cutting an event` · `names the previous file on the first line` · `keeps an event whole when the first line and the event are exactly 10 MB, cuts it when they are one byte over` (file sau khi cắt không quá 10 MB, kết thúc bằng ` [truncated]`) | 10 MB |
| `opens the first file of a run with the started line, later files with the continued line` · `writes one started line, before the event, when log runs before start` | Dòng đầu |
| `writes date, time, offset and level` (bảng: +07:00, -03:30, +00:00) · `puts the stack trace right under a one line error` · `does not write DEBUG` · `keeps the order of events` · `writes without waiting for a timer` | Dạng dòng |
| `keeps today and the four latest days with logs before it` · `deletes only names of the exact form` (bảng: `note.txt`, `-1`, `.LOG`, tháng 13, thư mục) · `applies the rule again when a new file starts` | 5 ngày |
| `fills the folder to exactly 50 MB` · `deletes the oldest file first, never the current one` · `treats -10 as newer than -9` · `skips a file that cannot be deleted` · `does not write past 50 MB when nothing can be deleted` | 50 MB |
| `writes pending events once the folder can be created` · `neither loses nor repeats an event after a half finished write` · `starts a new file when the current one was deleted` · `does nothing without a folder` · `never throws, also when toString of the error throws` | Không làm hỏng app |
| `tries again in a new file after a write hangs` · `stops trying after three hung writes` · `keeps at most 10 MB in memory while writing fails, newest first` | Ghi bị treo |
| Bảng `hides the local app data path`: `\`, `/`, `\\`, `file:///`, `%20` và chữ có dấu dạng `%XX`, khác hoa thường, trong stack trace | Không ghi |
| `uncaught_errors_test`: `logs a framework error once and still calls the previous handler once` · cùng câu cho lỗi bất đồng bộ · `returns what the previous handler returned, false without one` · `a failing disk raises no further error` | Lỗi không ai bắt, console |
| `test/main_test.dart`: `main sends uncaught errors to the log before the app runs` (đọc `lib/main.dart`, vì `main()` không chạy được trong test) | Lỗi không ai bắt |
| `test/injection_container_test.dart`: `the app version is the version of pubspec.yaml` (đọc file). Nhánh `unknown` là hằng lúc biên dịch nên không có test | Dòng đầu |

Integration (`tester`): mở app qua `init()` có file với dòng đầu đúng; mở lại, qua nửa đêm; lỗi không ai bắt; thư mục hỏng và ổ treo thì vẫn tải giá, đổi loại tiền, lưu, không có thông báo. End-to-end: thêm vào `integration_test/app_test.dart` việc file mới nhất trong thư mục log thật có dòng đầu mang `appVersion`.

## Tài liệu phải cập nhật

- ARCHITECTURE và CONVENTIONS: `architect` đã viết. Implementer đối chiếu với code, rồi thêm số test ở ARCHITECTURE mục 1 (dòng Test) và các test mới ở mục 9.
- AUDIT_CHECKLIST: dòng "Không có logging service". TESTING: mục 4, mọi bài gọi `createApp()` có thêm thư mục `logs` trên đĩa giả.
- REQUIREMENTS mục 3, Bảo mật, theo bảng của F15. MANUAL_TEST: ST-F15-03, ST-F15-04 thành `Áp dụng`, dời lên mục 6, đặt trước ST-NF-02.
- USER_MANUAL: cách tìm file log; nhắc xem lại nội dung trước khi gửi; câu "Ứng dụng có lưu hay gửi dữ liệu gì của tôi không?"; phần gỡ bỏ. CHANGELOG nhóm **Thêm**. BACKLOG tick B53.
- LESSONS: `package:file` 7.0.1 bỏ qua `exclusive`; lỗi ném trong `testWidgets` không tới `PlatformDispatcher.onError`.

## Ngoài phạm vi

- Lần tải giá, lỗi của data source, state (B54); chọn mức, `DEBUG`, console (B55); giao diện (B56). Không gộp lỗi lặp lại, không xoay file theo hẹn giờ, không giấu đường dẫn khác ngoài `%LOCALAPPDATA%`.

## Rủi ro và câu hỏi mở

- Lỗi dựng giao diện lặp ở mọi khung hình có thể đẩy log cũ ra khỏi mức 50 MB. F15 đòi ghi mọi lỗi, nên không lọc.
- Đường dẫn khác có tên đăng nhập (ví dụ nơi giải nén app) mà nằm trong nội dung lỗi thì vẫn hiện; F15 chỉ đòi thay `%LOCALAPPDATA%`. Lời nhắc trong USER_MANUAL bù cho việc này.
- Hai cửa sổ cùng mở thì tổng có thể vượt 50 MB, F15 đã cho phép.
