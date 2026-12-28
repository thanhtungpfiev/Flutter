# B54 — F15: Ghi lần tải giá và lỗi gốc vào log

Yêu cầu: F15 trong [settings-and-log.md](../requirements/settings-and-log.md), phần còn lại của "Ghi những gì" (trừ `DEBUG`) và "Không ghi" · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — đổi cách xử lý lỗi (exception và `Failure` mang theo lỗi gốc), Cubit và data source local ghi log, sửa `lib/core/`

## Quyết định đáng chú ý

- **Mỗi lần tải giá đúng một dòng log, do Cubit ghi.** Chỉ Cubit biết lần tải do người dùng hay do tự làm mới, nên chỉ nó chọn đúng được `ERROR` hay `WARNING`. Lỗi gốc đi cùng exception rồi `Failure` lên tới đó; repository và data source remote không ghi gì, nên không thể trùng.
- **Lỗi `local_store.json` thì data source local ghi ngay chỗ bắt.** Mức luôn là `WARNING`, không cần biết ai gọi, và lớp trên bỏ qua các lỗi này.
- **Câu lỗi người dùng thấy không đổi.** State chỉ nhận `Failure.message` như trước, không mang lỗi gốc.
- **Chặn được một chỗ lộ giá.** Dart tự kèm một đoạn nội dung vào chữ của lỗi JSON: file lưu hỏng thì giá đã lưu lọt vào log. Logger chỉ ghi câu lỗi và vị trí, bỏ đoạn đó.
- Đã chạy thử trên bản sao tạm: 731 test hiện có đều xanh, chỉ phải thêm tham số constructor; 11 kiểu phản hồi và lỗi cho ra đúng các dòng dưới đây.
- Đã loại: data source hoặc repository ghi lỗi tải giá (không biết mức, hoặc phải đưa `isAutoRefresh` xuống `domain`); ghi hai nơi rồi ghép (trùng lỗi gốc); `Bloc.observer` (thêm một biến toàn cục cho một Cubit); `Stopwatch` (test không điều khiển được, `Clock` đã có sẵn trong DI).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `error/exceptions.dart` | sửa | `ErrorOrigin`; trường `origin` ở `ServerException`, `NetworkException`. `CacheException` không đổi |
| core | `error/failures.dart` | sửa | Trường `origin` ở `Failure`; hai `fromException` chép nó sang. `CacheFailure` không đổi |
| core | `logging/app_logger.dart` | sửa | Lỗi là `FormatException` thì phần chữ lấy từ `FormatException(message, null, offset)`; tên kiểu vẫn là kiểu của lỗi thật |
| data | `coin_rate_remote_data_source.dart` | sửa | Mọi chỗ ném gắn `origin`. Không nhận `AppLogger` (dòng `DEBUG` là việc của B55) |
| data | `coin_rate_local_data_source.dart` | sửa | Nhận `AppLogger`; ghi `WARNING` ở ba chỗ bắt lỗi |
| presentation | `coin_rates_cubit.dart` | sửa | Nhận `AppLogger`, `Clock`; ghi kết quả tải và tên state |
| — | `injection_container.dart` | sửa | Truyền `logger: sl()` cho Cubit và data source local, `now: sl()` cho Cubit |

Repository, use case, state, `log_file_writer.dart`, `main.dart` không đổi. Không thêm package, interface, file.

```dart
// exceptions.dart. For the log only: never shown, and left out of `props`.
// response: what is known of the HTTP response, on one line; null when none came.
typedef ErrorOrigin = ({Object error, StackTrace stackTrace, String? response});
const ServerException({required String message, String? statusCode, ErrorOrigin? origin});
const NetworkException({required String message, ErrorOrigin? origin});
// failures.dart
const Failure({required String message, String? statusCode, ErrorOrigin? origin});
const ServerFailure({required super.message, super.statusCode, super.origin});
const NetworkFailure([String message = 'No internet connection']); // origin chỉ qua fromException

CoinRateLocalDataSourceImpl({required FileSystem fileSystem, required String? localAppDataPath, required AppLogger logger});
CoinRatesCubit({required GetCoinRates getCoinRates, required GetSavedCoinRates getSavedCoinRates, required SaveSelectedCurrency saveSelectedCurrency, required AppLogger logger, required Clock now, Duration refreshInterval = const Duration(seconds: 60)});
void onChange(Change<CoinRatesState> change); // override trong Cubit
```

## Luồng

1. **Một lần tải.** Cubit lấy `now()` ngay trước khi gọi `GetCoinRates` và ngay sau khi có kết quả, rồi ghi **trước** câu kiểm `isClosed` / đổi loại tiền và trước khi đợi giá đã lưu. Số mili giây là hiệu hai lần đó, không gồm việc đọc file lưu.
   - `Right`: `INFO`, `Loaded <mã> in <n> ms`.
   - `Left`: `Loading <mã> failed after <n> ms`, thêm `, <origin.response>` nếu có, kèm `origin.error` và `origin.stackTrace`. `isAutoRefresh` thì `WARNING`, còn lại (mở app, Refresh, Retry, đổi loại tiền) `ERROR`.
2. **Ca biên.** Kết quả bị bỏ vì Cubit đã đóng hoặc đã sang loại tiền khác: vẫn ghi đúng dòng đó với loại tiền **của request**, vì lần tải đã xảy ra; không có dòng state theo sau. Lời gọi bị câu chặn F10 bỏ qua không phải một lần tải: không ghi. Đồng hồ máy bị chỉnh giữa lúc tải thì số mili giây sai theo, chấp nhận.
3. **`origin` trong data source remote.** Bắt bằng `catch (e, stackTrace)`; lỗi do chính app phát hiện dùng `StackTrace.current` hoặc ném rồi bắt. `response` theo một quy tắc cho mọi nhánh:
   - Chưa có header: `null`.
   - Có header mà body chưa đọc xong (treo, đứt giữa chừng): `status <mã>`. `_get` báo status ra ngoài ngay khi `send` xong.
   - Đọc xong body: `status <mã>, content type <header hoặc unknown>, length <số byte> bytes, body "<200 ký tự đầu>"`. Sau khi đọc xong mà vẫn lỗi thì phản hồi đó là không dùng được, nên không lộ giá của phản hồi tốt.
4. **Mô tả phản hồi không được ném**, nếu không 429 sẽ thành `Failed to load coin rates`: `response.body` ném khi body sai bảng mã hoặc `content-type` không đọc được, khi đó dùng `utf8.decode(bodyBytes, allowMalformed: true)`. Lấy 200 theo `runes` (không cắt đôi emoji), rồi `AppLogger` mới đổi xuống dòng thành dấu cách.
5. **Bảng lỗi ở ARCHITECTURE mục 5** (câu hiển thị giữ nguyên từng dòng):

   | Tình huống | `origin.error` | `response` |
   | --- | --- | --- |
   | 429; mã khác 200 | `HttpException('Unexpected status <mã>')` (`dart:io`) | đủ |
   | `ClientException`, `SocketException` | chính lỗi đó | `null`, hoặc `status <mã>` |
   | Quá timeout | `TimeoutException` | `null`, hoặc `status <mã>` |
   | Coin không có trong `coinGeckoIds` | `ArgumentError.value(crypto, 'crypto', 'Not in coinGeckoIds')` | `null` |
   | 200 không dùng được | `FormatException`: của `jsonDecode`, hoặc `Not a JSON object`, `No <mã> price for <id>` (không ghi giá trị nhận được) | đủ |
   | Lỗi không lường trước | chính lỗi đó | theo bước 3 |
6. **`local_store.json`**, `WARNING`, kèm lỗi và stack trace. Đọc lỗi: `Could not read local_store.json`. Ghi lỗi, kể cả lỗi IO khi đọc file cũ để lưu: `Could not save local_store.json`. Lúc lưu mà nội dung cũ hỏng: `Could not read local_store.json`, rồi vẫn ghi đè như trước. JSON không phải object: `FormatException('Not a JSON object')`. Thiếu `LOCALAPPDATA`: `StateError('LOCALAPPDATA is not set')` (trong app thì khi đó cũng không có file log). Không ghi gì khi chưa có file, khi giá trị sai kiểu (được coi là chưa lưu), khi mã lạ. Một file hỏng cho một dòng ở **mỗi lần** đọc: đó là các lần đọc khác nhau.
7. **State.** `onChange` gọi `super` rồi ghi `INFO`, `State changed to <tên kiểu của state mới>`. Chỉ dùng `runtimeType`: `toString()` của state và của `Change` in cả giá ở bản debug (Equatable). Giá đã lưu đọc xong lúc đang tải là một lần đổi state nên có dòng `CoinRatesLoading` thứ hai. `tool/release.sh` không dùng `--obfuscate`, nên tên còn nguyên ở bản release.
8. **Log hỏng.** Mọi lời gọi là `log()` của B53: không ném, không đợi; không kết quả nào phụ thuộc nó.

## Điểm chạm cho test

- Dựng app: `init()`, rồi gỡ và đăng ký lại trong `sl` (`lib/injection_container.dart`) ba biên ngoài `http.Client`, `FileSystem`, `Clock` (`DateTime Function()`, `lib/core/utils/typedefs.dart`) trước `pumpWidget(await createApp())`; `createApp()` ở `lib/main.dart`; `tearDown` gọi `sl.reset()`. Mọi thứ khác dùng bản thật, kể cả `AppLogger`. Tăng giờ của `Clock` giả bên trong `MockClient` để có số mili giây khác 0.
- Đĩa: `MemoryFileSystem(style: FileSystemStyle.windows)`. Gốc là `Platform.environment['LOCALAPPDATA']`; dưới nó là `bitcoin_ticker\local_store.json` và thư mục `bitcoin_ticker\logs`. Lỗi IO khi đọc: tham số `opHandle: (path, operation)` của `MemoryFileSystem`, ném `FileSystemException` khi `operation == FileSystemOp.read && path.endsWith('local_store.json')`. Thiếu điều kiện `path` thì chính việc bài test đọc file log cũng ném.
- Khoá trong `local_store.json`: `selected_currency` (chuỗi) và `rates` (`{"USD": {"loaded_at": "<ISO 8601 UTC>", "prices": {"BTC": 1.5, "ETH": 1.5, "LTC": 1.5}}}`).
- Cubit khi cần dựng riêng: `CoinRatesCubit({required GetCoinRates getCoinRates, required GetSavedCoinRates getSavedCoinRates, required SaveSelectedCurrency saveSelectedCurrency, required AppLogger logger, required Clock now, Duration refreshInterval = const Duration(seconds: 60)})`; `fetchRates(String currency, {bool isAutoRefresh = false})`.
- Mỗi sự kiện: `YYYY-MM-DD HH:mm:ss.SSS ±HH:mm <MỨC> <nội dung>`; có lỗi gốc thì nội dung kết thúc bằng `: <kiểu lỗi>: <chữ của lỗi>`, thường lặp tên kiểu (`ClientException: ClientException: Failed host lookup`). Stack trace ở các dòng ngay dưới, không bắt đầu bằng ngày giờ.
- Chữ của `FormatException` trong log chỉ có câu lỗi và vị trí, không có đoạn nguồn: `FormatException: FormatException: Unexpected character (at offset 0)`; lỗi không có vị trí thì không có phần `(at offset …)`. `'$error'` của Dart thì khác (`(at character 1)`, rồi đoạn nguồn ở các dòng sau), nên đừng so với nó.
- Nội dung, nguyên văn: `Loaded USD in 812 ms` · `Loading USD failed after 812 ms` · `Could not read local_store.json` · `Could not save local_store.json` · `State changed to CoinRatesLoading` (`CoinRatesLoaded`, `CoinRatesError`).
- Phần phản hồi, giữa `ms` và `: <kiểu lỗi>`: `, status 502, content type text/html, length 323 bytes, body "<đoạn đầu>"`; không có header thì `content type unknown`; mới có header mà body chưa đọc xong thì chỉ `, status 200`. `content type` là nguyên giá trị header, kể cả `; charset=utf-8`; `length` là số byte của body.
- Cách viết đoạn đầu: đếm 200 ký tự Unicode (`runes`) trên nội dung gốc trước, rồi mỗi cụm `\r`, `\n` liền nhau mới thành **một** dấu cách, nên đoạn trong log có thể ngắn hơn 200. Dấu `"` trong body giữ nguyên, không escape. Chữ của lỗi cũng gộp dòng như vậy.
- Số dòng về `local_store.json` khi mở app và lần tải đầu thành công, mỗi lần đọc hoặc ghi lỗi là một dòng. Nội dung hỏng: ba dòng `Could not read local_store.json` (đọc loại tiền, đọc giá đã lưu, đọc nội dung cũ lúc lưu). Lỗi IO ở mọi lần đọc: hai dòng `Could not read local_store.json`, một dòng `Could not save local_store.json`.
- Kiểu lỗi app tự tạo: `HttpException` cho status khác 200, `FormatException` cho nội dung sai dạng. Còn lại là đúng lỗi mà `http.Client`, `FileSystem` giả ném ra, hoặc `TimeoutException` khi `http.Client` không trả lời (hạn 30 giây, dùng `tester.pump`).
- Thao tác: nút có tooltip `Refresh`; nút chữ `Retry`; `pickCurrency(tester, 'SGD')` ở `test/helpers/currency_panel.dart`; `priceCard('BTC', '46,942.50', 'USD')` ở `test/helpers/price_card.dart`; `fixture('coin_rates_usd.json')` ở `test/fixtures/fixture_reader.dart`.
- Chờ log: `await tester.pump(const Duration(milliseconds: 10))` vài lần. Đĩa lỗi: `FaultyFileSystem(FileSystem delegate, {required String folder})` ở `test/helpers/faulty_file_system.dart`, `folder` có thể là một file, đặt `fault = DiskFault.writeFails` (hoặc `writeStopsHalfway`, `hangs`). Bài dùng `hangs` phải `pump` quá 30 giây trước khi hết thân test.
- Không có helper mới.

## Test cần viết

| Test | Tiêu chí F15 |
| --- | --- |
| Remote data source, bảng theo từng dòng ở bước 5: `throws the same message as before with the original error and its stack trace` (429, 503, `ClientException`, `SocketException`, timeout, coin lạ, lỗi không lường trước, sáu kiểu 200 hỏng đang có) | Lỗi gốc; F5 không đổi |
| `describes an unusable response with status, content type, length and exactly 200 characters` (199, 200, 201 ký tự; ký tự thứ 200 là emoji; body rỗng; không có `content-type`) · `keeps the 429 message when the body or its content type cannot be decoded` | Phản hồi không dùng được |
| `keeps the status when the body stops halfway` (treo; đứt) · `has no response when nothing came back` | Status code |
| Repository: `passes the original error on in the failure` (hai loại) · `the original error does not change equality` (exception, failure) | Lỗi gốc; F5 |
| Local data source, `AppLogger` giả: `logs a failed read once as a warning` (không phải JSON, `[]`, không phải UTF-8, lỗi IO, thiếu biến) · `logs a failed save once as a warning` (thư mục là file, lỗi IO lúc đọc file cũ, thiếu biến) · `logs damaged content once when a save replaces it` · `logs nothing without a file, for a value of the wrong type, or after a good read and save` | `local_store.json` |
| Cubit, `AppLogger` giả: `logs a load with its currency and milliseconds` · `logs a failed load once with the original error, as an error when the user asked and as a warning on auto refresh` · `logs a load whose result is dropped because the cubit was closed` · `logs nothing for a load that is skipped` · `logs the failure without waiting for the saved prices` · `logs only the name of each new state` | Mỗi lần tải; mức; state |
| `AppLogger`: `does not write the source excerpt of a FormatException` (nguồn là chuỗi, có và không có vị trí) | Không ghi giá |

Integration (`tester`): từng dòng của bảng lỗi qua app thật cho ra câu F5 cũ trên màn hình và lỗi gốc đúng **một** lần trong log; mở app, Refresh, Retry, đổi loại tiền là `ERROR`, tự làm mới là `WARNING` và không có thông báo; body nhiều dòng dài hơn 200 ký tự; không file log nào chứa giá, kể cả khi `local_store.json` có giá mà bị hỏng; đường dẫn trong lỗi IO thành `%LOCALAPPDATA%`; log ghi hỏng thì tải lỗi, tải lại vẫn như thường. End-to-end không thêm bài.

## Tài liệu phải cập nhật

- ARCHITECTURE (`architect`): mục 1 dòng Logging; mục 2 sơ đồ (Cubit và data source local tới `AppLogger`); mục 3 bước 8; mục 5, hai bảng và ba chỗ đang ghi "chưa vào log" hoặc chờ B54 (một ở mục 7, dòng "Lưu không chặn"); mục 6, dòng Cubit và data source local; mục 7 thêm quyết định này. Implementer sửa số test ở mục 1 và bảng mục 9.
- CONVENTIONS (`architect`): mục 2 (Cubit gọi use case và `AppLogger`; ai ghi loại dòng nào; không ghi `toString()` của state, entity), mục 3 (đổi lỗi thành exception của app: chỗ bắt biết mức thì ghi ngay, không kèm `origin`; chỉ kèm `origin` khi chỗ bắt không biết mức).
- MANUAL_TEST: ST-F15-01, ST-F15-02 thành `Áp dụng`, dời lên mục 6, đặt trước ST-F15-03; nội dung hai ca vẫn đúng.
- USER_MANUAL mục "File log để tìm nguyên nhân lỗi": bỏ câu "chưa được ghi", nói log có gì; lời nhắc trước khi gửi thêm rằng log có thể chứa đoạn đầu của trang mà máy chủ hay proxy trả về. CHANGELOG: mở rộng dòng F15 đang có. BACKLOG tick B54.
- LESSONS: `toString()` của `FormatException` kèm tới 78 ký tự của nguồn; `response.body` của `http` ném khi sai bảng mã hoặc `content-type` lạ.

## Ngoài phạm vi

- Dòng `DEBUG`, mức chọn được, console (B55). Không ghi lần tải do ai gọi, không gộp lỗi lặp lại, không đổi câu lỗi nào.

## Rủi ro và câu hỏi mở

- Kiến trúc: đạt (architect, 2026-12-28).
- Phát hiện khi đọc code, không thuộc mục này: phản hồi 200 sai bảng mã, hoặc có `content-type` không đọc được, đang hiện `Failed to load coin rates`, trong khi bảng lỗi ghi `Unexpected response from CoinGecko`. B54 giữ nguyên câu đang hiện và ghi đủ phản hồi vào log; muốn sửa thì thêm một mục backlog.
- File lưu hỏng mà tải giá cứ lỗi thì mỗi lần tự làm mới có thêm một `WARNING` đọc file, cho tới lần lưu kế tiếp. F15 đòi ghi mọi lỗi, nên không lọc.
