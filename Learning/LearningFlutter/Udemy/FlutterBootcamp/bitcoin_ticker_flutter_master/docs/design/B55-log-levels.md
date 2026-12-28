# B55 — F16: Mức log, lưu và đọc mức đã chọn

Yêu cầu: F16 ("Mỗi mức ghi gì", "Dòng đổi mức", "Nhớ mức", "Console") và các dòng `DEBUG` của F15 trong [settings-and-log.md](../requirements/settings-and-log.md) · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — thư mục mới `lib/core/storage/`, feature mới `lib/features/settings/`, sửa `lib/core/logging/`, DI, thứ tự khởi động

## Quyết định đáng chú ý

- **Tách làm hai phần.** `LocalStore` giữ `local_store.json` và hàng đợi duy nhất của nó; giá và thiết lập cùng đi qua đó nên không xoá khoá của nhau. `SettingsRepository` ở feature mới `settings` giữ loại tiền đã chọn và hai mức log; F14 thêm giao diện vào cùng chỗ, bảng `Settings` của B56 là phần `presentation` của feature này.
- **File lưu của 1.3.0 dùng tiếp nguyên trạng**: cùng chỗ, cùng khoá, chỉ thêm hai khoá mới. Không cần bước chuyển dữ liệu.
- **Sự kiện lúc khởi động được giữ trong bộ nhớ tới khi biết mức**, rồi mới lọc và ghi. Nhờ vậy mức đã lưu áp dụng cả cho dòng sinh ra bởi chính việc đọc file lưu.
- **Ổ đĩa treo khi đọc thiết lập lúc mở app** (người dùng chọn, 2026-12-28): đợi tối đa 5 giây rồi mở với `USD` và mức `Info`, lựa chọn đã lưu không bị ghi đè. Ổ rất chậm có thể mở nhầm `USD` một lần. Đã loại: đợi mãi như 1.3.0, cửa sổ không hiện.
- **Lỗi không ai bắt trên console** (người dùng chọn, 2026-12-28): để Flutter in như trước, vì chỉ nó nói được widget nào gây lỗi; mọi dòng khác do logger in. Nhờ vậy lỗi hiện đúng một lần, không phụ thuộc mức. Phần Flutter in có thể có đường dẫn thật, chỉ trên terminal của dev. Bản release thì cả hai đều tắt: hiện nay mở app từ một cửa sổ lệnh, Flutter vẫn in lỗi ra đó.
- **Dòng `App … started` và dòng đổi mức của file là `INFO` thường ở console** (người dùng chọn, 2026-12-28): mức `Warning`, `Error` không in chúng. Dòng `continued from …` không in ra console, vì nó chỉ nói về file.
- **Mở app ở `Off` rồi chọn mức khác**: dòng đầu file vẫn là `App … started` nhưng mang giờ của lúc chọn, vì trước đó log chưa chạy; dòng đổi mức đứng ngay sau.
- Đã chạy thử trên bản sao tạm: chạy test `core/`, integration, `main_test` và data source remote thì chỉ 23 bài đỏ, đều do ba thay đổi có chủ ý ghi ở "Test cần viết".
- Đã loại: mỗi lớp một hàng đợi trên cùng file (mất khoá của nhau); giữ loại tiền ở `CoinRateRepository` (trái hướng đã định ở ARCHITECTURE mục 8); logger tự đọc file lưu (vòng phụ thuộc); thêm `off` vào `LogLevel` (thành một mức có thể ghi); `Settings` là một entity gộp (F6 phải biết `currenciesList` của feature giá).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `utils/log_threshold.dart` | thêm | `LogThreshold`, `LogLevels`, `defaultLogLevels`. Không ở `logging/` vì `domain` cần mà không được import `logging/` |
| core | `storage/local_store.dart` | thêm | Dời nguyên từ data source local: hàng đợi, đọc-sửa-ghi, câu `CacheException`, dòng `WARNING`. Thêm dòng `DEBUG`. Không interface: test thay `FileSystem` |
| core | `logging/app_logger.dart` | sửa | Hai mức, giữ sự kiện trước `start()`, console, `logUncaught`. Lấy dòng mở app cho console từ `LogEntry.appStarted` |
| core | `logging/log_entry.dart` | sửa | `LogEntry.appStarted`: chỗ duy nhất dựng câu `App <phiên bản> started`, cho cả file lẫn console. `String get text`: cả sự kiện, bỏ dấu xuống dòng cuối, giải mã từ `bytes` để không giữ hai bản trong hàng đợi |
| core | `logging/log_file_writer.dart` | sửa | Thêm `cleanUp()`; dòng mở app lấy từ `LogEntry.appStarted` thay cho câu tự dựng. Vẫn tự dựng dòng `continued from`. Không biết mức |
| core | `logging/uncaught_errors.dart` | sửa | Gọi `logUncaught`; tham số `printsToConsole` |
| settings/domain | `repositories/settings_repository.dart`, `usecases/get_log_levels.dart`, `save_file_log_level.dart`, `save_console_log_level.dart` | thêm | Như dưới |
| settings/data | `datasources/settings_local_data_source.dart` (interface + `Impl`), `repositories/settings_repository_impl.dart` | thêm | Giữ ba khoá; đổi `CacheException` thành `CacheFailure` |
| coin_rates/domain | `coin_rate_repository.dart`; `get_selected_currency.dart`, `save_selected_currency.dart` | sửa | Bỏ hai hàm loại tiền khỏi repository. Hai use case ở nguyên chỗ (quy tắc F6 cần `currenciesList`), chỉ đổi sang nhận `SettingsRepository` |
| coin_rates/data | `coin_rate_local_data_source.dart`, `coin_rate_repository_impl.dart` | sửa | Còn phần giá, chạy trên `LocalStore` |
| coin_rates/data | `coin_rate_remote_data_source.dart` | sửa | Nhận `AppLogger`, ghi hai dòng `DEBUG` |
| — | `injection_container.dart`, `main.dart` | sửa | `init({console})`; `LocalStore` đăng ký cạnh `AppLogger`, ngoài `_initSettings()` và `_initCoinRates()`, vì là phần của `core/` mà cả hai feature dùng; `_initSettings()` cho data source, repository, use case của `settings`; thứ tự khởi động |

Feature `coin_rates` import `domain` của `settings`, không có chiều ngược lại. Không xoá file nào, không thêm package.

```dart
// core/utils/log_threshold.dart; cùng thứ tự với LogLevel nên so được bằng index
enum LogThreshold { debug, info, warning, error, off }
typedef LogLevels = ({LogThreshold file, LogThreshold console});
const LogLevels defaultLogLevels = (file: LogThreshold.info, console: LogThreshold.info);

class LocalStore {
  LocalStore({required FileSystem fileSystem, required String? localAppDataPath, required AppLogger logger});
  Future<DataMap> read(); // {} khi chưa có file; ném CacheException
  Future<void> update(void Function(DataMap json) change); // một lượt: đọc, sửa, ghi
}

class AppLogger {
  AppLogger({/* như cũ */ void Function(String event)? console}); // null: không in
  void start([LogLevels levels = defaultLogLevels]);
  void setFileLevel(LogThreshold level); // hai hàm set chỉ gọi sau start()
  void setConsoleLevel(LogThreshold level);
  void log(LogLevel level, String message, {Object? error, StackTrace? stackTrace});
  void logUncaught(Object error, StackTrace? stackTrace); // chỉ vào file
}
// log_entry.dart: LogEntry.appStarted(LogTime time, String appVersion);
// LogFileWriter: void cleanUp(LogTime at);
void logUncaughtErrors(AppLogger logger, {bool printsToConsole = true});

typedef SavedLogLevels = ({LogThreshold? file, LogThreshold? console}); // null: không có gì dùng được
abstract interface class SettingsRepository {
  ResultFuture<String?> getSelectedCurrency();
  ResultVoid saveSelectedCurrency(String currency);
  ResultFuture<SavedLogLevels> getLogLevels();
  ResultVoid saveFileLogLevel(LogThreshold level);
  ResultVoid saveConsoleLogLevel(LogThreshold level);
}
// SettingsLocalDataSource: cùng năm hàm, trả Future<String?>, Future<SavedLogLevels>, Future<void>; ném CacheException
class GetLogLevels implements UseCase<LogLevels, NoParams> {}        // không bao giờ Left
class SaveFileLogLevel implements UseCase<Unit, LogThreshold> {}     // và SaveConsoleLogLevel

SettingsLocalDataSourceImpl(LocalStore store);
CoinRateLocalDataSourceImpl(LocalStore store);
CoinRateRemoteDataSourceImpl(http.Client client, {required AppLogger logger, Duration timeout = const Duration(seconds: 30)});
Future<void> init({void Function(String event)? console});
```

`LocalStore` là lazy singleton vì giữ hàng đợi; các lớp còn lại của `settings` cũng lazy singleton, không có state.

## Luồng

1. **Khởi động.** `main()`: `init(console: kDebugMode ? debugPrintSynchronously : null)` → `logUncaughtErrors(logger, printsToConsole: kDebugMode)` → `runApp(await createApp())`. `createApp()`: mức và loại tiền khởi đầu là `defaultLogLevels`, `defaultCurrency`; trong một `try`, gọi `GetLogLevels` và `GetSelectedCurrency` cùng lúc (xếp hàng trong `LocalStore`), đợi cả hai với **một** hạn 5 giây, rồi lấy kết quả. Đợi bằng `Future.wait(eagerError: true).timeout(…)`, không bằng `.wait` của record: cái sau bọc lỗi thành `ParallelWaitError`, log mất kiểu lỗi thật.
   - Đọc lỗi (`CacheException`): hai use case đã tự về mặc định.
   - Quá hạn: chỉ bắt `TimeoutException`, ghi `log(WARNING, 'Could not read local_store.json', …)` kèm lỗi và stack trace; dùng giá trị khởi đầu, kết quả về muộn bị bỏ.
   - Lỗi khác: không bắt, đi tiếp ra `main()` rồi tới chỗ nhận lỗi không ai bắt.
   - `logger.start(levels)` nằm trong `finally`, nên chạy trên **mọi** đường ra, đúng một lần; nếu không, các sự kiện đang giữ và mọi lỗi sau đó đều mất.
2. **Trước `start()`** mọi `log()`, `logUncaught()` dựng nội dung với giờ lúc gọi rồi giữ trong bộ nhớ. `start(levels)` đặt mức, phát dòng `App … started` (`INFO`; file nhận trừ `Off`, console nhận theo mức của nó) mang giờ của sự kiện đang giữ đầu tiên (không có thì giờ hiện tại, để dòng đầu không trễ hơn dòng sau), rồi lọc và phát các sự kiện đó theo thứ tự. Gọi `start()` lần hai không làm gì.
3. **Một sự kiện.** File nhận khi `level.index >= file.index`; console nhận khi `level.index >= console.index` và có hàm in. Không nơi nào nhận thì không dựng nội dung. Nội dung là một, đã thay `%LOCALAPPDATA%` và bỏ đoạn nguồn của `FormatException`, nên console giống hệt file. `folderPath` là `null` hay đĩa hỏng không ảnh hưởng console: hàm in được gọi ngay trong `log()`, không qua hàng đợi ghi file.
4. **Đổi mức file.** Trùng mức cũ thì không làm gì. Khác thì đưa thẳng cho writer, bỏ qua lọc, dòng `INFO` `Log level changed from Info to Debug`, rồi mới áp mức mới; sang `Off` thì đó là sự kiện cuối. Sự kiện đang chờ trước đó vẫn được ghi. Console nhận dòng này như một `INFO` thường. Từ `Off` về: writer ghi tiếp file cũ, hoặc tự mở file mới (`add` khi chưa `start` đã tự xếp dòng `App … started`, có từ B53).
5. **Đổi mức console**: chỉ gán mức, không ghi, không in gì.
6. **Mở app ở `Off`**: gọi `cleanUp()` thay cho `start()` của writer. Đó là một lượt riêng của vòng ghi, chạy trước hàng đợi, có hạn 30 giây như lượt khác: liệt kê, xoá ngày cũ, không tạo thư mục hay file. Mọi lỗi (kể cả chưa có thư mục) bị nuốt **trong** lượt, để không làm vòng ghi dừng khi vừa có sự kiện mới. Ở mức khác, mở file mới đã dọn sẵn.
7. **Chọn mức** (B56 sẽ làm từ nút bấm): gọi `logger.setFileLevel(x)` rồi `unawaited(saveFileLogLevel(x))`, như Cubit lưu loại tiền. Lưu lỗi thì có `WARNING`, use case trả `Left`, logger vẫn ở mức mới.
8. **`local_store.json`.** Khoá mới `log_level`, `console_log_level`, giá trị là `LogThreshold.name`. Không phải chuỗi hoặc tên lạ là `null`, từng khoá riêng; `GetLogLevels` đổi `null` và `Left` thành `Info`. Mỗi lần đọc file thành công: `DEBUG` `Read local_store.json`, kể cả lần đọc nội dung cũ trong lúc lưu; ghi xong: `DEBUG` `Saved local_store.json`. Chưa có file thì không có dòng đọc; lỗi thì chỉ có `WARNING` như B54.
9. **Request.** Trước khi gửi: `DEBUG` `GET <url>`. Đọc ra đủ giá: `DEBUG` `Response status 200, length <n> bytes`, không kèm nội dung nên không có giá. Phản hồi không dùng được đã có mô tả ở dòng lỗi của B54, không ghi thêm.
10. **Lỗi không ai bắt**: `logUncaught` chỉ vào file (mức `ERROR`), rồi handler cũ của Flutter in ra console. `printsToConsole: false`: không gọi handler cũ của `FlutterError`, và handler bất đồng bộ trả `true` để engine không in.

## Điểm chạm cho test

- Dựng app: `init({void Function(String event)? console})` rồi gỡ và đăng ký lại trong `sl` (`lib/injection_container.dart`) `http.Client`, `FileSystem`, `Clock` (`DateTime Function()`) trước `await createApp()` (`lib/main.dart`); `tearDown` gọi `sl.reset()`. `console` là hàm nhận mỗi sự kiện một lần, stack trace nằm trong cùng chuỗi, không có dấu xuống dòng cuối: `init(console: lines.add)`. `init()` là cách bản release dựng.
- "Mở lại app": giữ cùng `MemoryFileSystem(style: FileSystemStyle.windows)`, `sl.reset()`, dựng lại như trên.
- Mức: `enum LogThreshold { debug, info, warning, error, off }` ở `lib/core/utils/log_threshold.dart`; cùng file `typedef LogLevels = ({LogThreshold file, LogThreshold console})`.
- Người dùng chọn mức cho file là hai lời gọi: `sl<AppLogger>().setFileLevel(LogThreshold.debug)` rồi `await sl<SaveFileLogLevel>()(LogThreshold.debug)`. Cho console: `setConsoleLevel`, `SaveConsoleLogLevel`. Use case ở `lib/features/settings/domain/usecases/save_file_log_level.dart`, `save_console_log_level.dart`; trả `Either<Failure, Unit>`. Chỉ gọi sau `createApp()`.
- Dựng riêng logger: `AppLogger` (`lib/core/logging/app_logger.dart`) có thêm tham số `void Function(String event)? console`; `void start([LogLevels levels = (file: info, console: info)])`; `log(LogLevel level, String message, {Object? error, StackTrace? stackTrace})`. Sự kiện trước `start()` chưa ra file hay console, nên bài nào dựng riêng cũng phải gọi `start()`.
- File lưu: `<Platform.environment['LOCALAPPDATA']>\bitcoin_ticker\local_store.json`; khoá `log_level` (file), `console_log_level`, giá trị `debug`, `info`, `warning`, `error`, `off`; khoá có từ trước `selected_currency` (chuỗi), `rates` (`{"USD": {"loaded_at": "<ISO 8601 UTC>", "prices": {"BTC": 1.5, "ETH": 1.5, "LTC": 1.5}}}`). Log ở `bitcoin_ticker\logs`.
- Chuỗi log: `App <appVersion> started` · `Log level changed from Info to Debug` (tên mức viết như ngăn chọn; dòng này mang nhãn `INFO`) · `GET <url>` · `Response status 200, length 104 bytes` · `Read local_store.json` · `Saved local_store.json` · `Could not read local_store.json` · `Could not save local_store.json` · `Uncaught error: <kiểu>: <nội dung>`. URL viết dấu phẩy là `%2C`. Mỗi sự kiện mở đầu bằng `YYYY-MM-DD HH:mm:ss.SSS ±HH:mm <MỨC>`.
- Lỗi không ai bắt: `logUncaughtErrors(AppLogger logger, {bool printsToConsole = true})` ở `lib/core/logging/uncaught_errors.dart`; `printsToConsole: false` là bản release. Test tự gọi nó trước `createApp()`. Phần Flutter in được tính qua handler đặt sẵn trước đó: gán `FlutterError.onError` và `PlatformDispatcher.instance.onError` bằng hàm đếm; `onError` thứ hai trả `false` thì engine in thêm một lần. Trả cả hai về giá trị cũ ngay trong thân test.
- Đĩa lỗi, treo: `FaultyFileSystem(FileSystem delegate, {required String folder})` ở `test/helpers/faulty_file_system.dart`, `folder` có thể là một file; `fault = DiskFault.writeFails` hoặc `hangs`, `releaseHung()`. File lưu bị treo: `unawaited(createApp().then((app) => …))`, `pump` quá 5 giây, rồi mới `pumpWidget`. Thư mục log bị treo: `pump` quá 30 giây trước khi hết thân.
- Chờ log: `await tester.pump(const Duration(milliseconds: 10))` vài lần. Helper có sẵn: `pickCurrency(tester, 'SGD')` ở `test/helpers/currency_panel.dart`, `fixture('coin_rates_usd.json')` ở `test/fixtures/fixture_reader.dart`. Không có helper mới.

## Test cần viết

Unit và widget; mỗi bài mở app hay logger dùng `testWidgets`, đĩa giả.

| Test | Tiêu chí |
| --- | --- |
| `app_logger_test`, bảng 5 mức × 4 loại sự kiện: `writes the events of the level and above to the file`; cùng bảng cho console | Mỗi mức ghi gì; Console |
| `writes the first line and the level change at every level but Off` · `writes the old and new level as the last line before Off` · `picking the same level writes nothing` | Dòng đổi mức |
| `creates no file and no folder when started at Off` · `continues the file after Off` · `creates a file when a level is picked after starting at Off` · `starts a new file when Off lasted past midnight` | Dòng đổi mức; Off |
| `deletes old days when started at Off` · `writes at once when a level is picked while the clean up fails` · `gives up on a clean up that hangs` | Giữ 5 ngày ở `Off` |
| `holds events until start, then filters them in order after the first line` (giữ `DEBUG`, `WARNING`; mức `debug`, `error`, `off`) · `keeps the time of a held event` | Áp dụng từ dòng đầu |
| `prints exactly the lines of the file, path replaced` (cả stack trace) · `prints when the folder is missing, cannot be written, or hangs` · `the two levels are independent` · `changing the console level writes and prints nothing` · `prints the first line and the change of the file level as INFO, also without a folder` · `prints nothing without a console` · `a console that throws does not stop the file` | Console; thay đường dẫn |
| `uncaught_errors_test`: `leaves an uncaught error to the previous handler, once, at every level` · `hands nothing on and reports the error as handled in release` | Lỗi không ai bắt; release |
| `local_store_test`: dời các bài về hàng đợi, file hỏng, lỗi IO, thiếu biến, đĩa thật, `WARNING` từ `coin_rate_local_data_source_test`; thêm `logs each read and save at debug, without prices` | F6, F7; `DEBUG` F15 |
| `settings_local_data_source_test`: đọc lại đúng từng mức; bảng giá trị lạ (`"verbose"`, `42`, `null`, `"DEBUG"`) ra `null` mà mức kia còn nguyên; các bài loại tiền dời sang · `keeps currency, prices and both levels when all are saved at once` (hai data source, một `LocalStore`, mọi thứ tự) · `reads the file written by 1.3.0 and keeps it when a level is saved` | Nhớ mức; không mất khoá |
| `settings_repository_impl_test` (năm hàm: thành công, `CacheException`) · `get_log_levels_test` (`null` từng bên, `Left`) · hai `save_*_log_level_test` | Nhớ mức |
| Remote data source: `logs the URL before the request` (kể cả khi request lỗi) · `logs status and length of a usable response only`, không có giá | `DEBUG` F15 |
| `main_test`, `createApp()` thật trên đĩa giả: `starts the log and rethrows when reading the settings throws` (`SettingsRepository` giả ném `StateError`: `createApp()` ném đúng lỗi đó; file log có `App … started`; `logUncaught` gọi sau đó vẫn vào file) · `opens with the defaults after 5 seconds when the store hangs, keeps the saved choice, and logs it once` | Không làm hỏng app; Nhớ mức |
| `main_test`: `main prints to the console in a debug run only` (đọc nguồn: cả hai chỗ dùng `kDebugMode`), trước `runApp` | Release |

- Phải sửa test có sẵn: bài dựng `AppLogger` riêng mà chưa `start()` (17 bài ở `test/core/logging/`); số dòng `Could not read local_store.json` lúc mở app tăng một vì có thêm lần đọc mức (5 bài trong `price_load_log_flow_test.dart`: ba thành bốn, hai thành ba); `main_test`; test repository, use case, data source theo chữ ký mới; `FakeAppLogger`. Không bớt `expect` nào khác.
- Integration (`tester`): mở lại app ở từng mức; chưa lưu, giá trị hỏng; đổi mức khi app chạy, qua `Off` rồi về; lưu lỗi thì mức vẫn đổi, không có thông báo; loại tiền, giá, hai mức cùng còn sau khi mở lại, kể cả từ file 1.3.0; `DEBUG` của một lần tải không có giá trong file và console; file lưu treo thì app vẫn mở; console khi thư mục log hỏng; lỗi không ai bắt ở `Off`. End-to-end không thêm bài.

## Tài liệu phải cập nhật

- ARCHITECTURE và CONVENTIONS: `architect` đã viết (2026-12-28), đi cùng commit cài đặt. Implementer đối chiếu với code, rồi sửa số test ở ARCHITECTURE mục 1 và bảng mục 9.
- `docs/requirements/settings-and-log.md`: người điều phối đã ghi ba câu người dùng chọn vào F16; đi cùng commit cài đặt.
- REQUIREMENTS mục 3, Bảo mật, theo bảng của F16. TESTING mục 2, 4: `LocalStore` thay `CoinRateLocalDataSource` ở quy tắc `setUp`; `init()` không in, muốn thu console thì truyền `console`. BACKLOG tick B55.
- Không đổi MANUAL_TEST: người dùng chưa chọn được mức. USER_MANUAL và CHANGELOG chỉ thêm việc người dùng thấy được ở mục này: ổ đĩa treo quá 5 giây lúc mở app thì mở bằng `USD`, lựa chọn đã lưu còn nguyên.

## Ngoài phạm vi

- Mọi giao diện, phím tắt, hàm đọc mức đang dùng, tên file, dung lượng (B56). Khoá giao diện (B48). Không gộp các lần đọc lúc mở app, không thêm timeout cho lần đọc, ghi khác.

## Rủi ro và câu hỏi mở

- Kiến trúc: đạt (architect, 2026-12-28). `lib/features/settings/` và `lib/core/storage/` được chấp nhận. `LocalStore` ra khỏi số đo độ phủ (cổng chỉ đo `domain` và `data` của feature) cũng được chấp nhận, với điều kiện mỗi nhánh lỗi của nó có unit test riêng ở `test/core/storage/`.
- Ổ đĩa treo ngay từ lần đọc đầu thì mọi lần đọc, lưu sau cũng treo; tải giá thành công vẫn hiện, còn tải lỗi thì vẫn kẹt ở đang tải như ARCHITECTURE mục 7 đã chấp nhận.
- Cho B56: bài end-to-end đọc file log thật, nên sẽ đỏ trên máy đang chọn `Off`.
