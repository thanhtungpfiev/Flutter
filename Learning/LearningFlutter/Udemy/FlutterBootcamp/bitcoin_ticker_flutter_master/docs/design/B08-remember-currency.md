# B08 — F6: Nhớ loại tiền đã chọn

Yêu cầu: F6 (giữ F2, F9, F10) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — lần đầu có lưu trữ cục bộ: `file` lên dependency trực tiếp (đã có trong lock), thêm `CacheException`/`CacheFailure` vào `lib/core/error/`, data source local, đăng ký DI mới, và `main` đọc loại tiền đã lưu trước `runApp`. `architect` chọn phương án lưu trữ ở mục cuối

## Quyết định đáng chú ý

- Lưu trong một file JSON do data source tự đọc, ghi qua `FileSystem` của `package:file` **7.0.1**: `%LOCALAPPDATA%\bitcoin_ticker\local_store.json`, nội dung `{"selected_currency": "GBP"}`. `file` (dart-lang, BSD-3, thuần Dart) đã là phụ thuộc bắc cầu, nên lock không thêm package và `windows/` không đổi. Bản đầu của thiết kế này dùng `shared_preferences` 2.5.6; implementer phát hiện nó kéo FFI plugin `jni` vào bản build Windows, nên architect đổi sang cách này. Lý do và các phương án đã loại: ARCHITECTURE mục 7.
- Loại tiền đã lưu được đọc **trước khi app vẽ khung hình đầu tiên**, nên dropdown hiện ngay loại tiền lần trước và không bao giờ thoáng hiện `USD` (ST-F6-01).
- App lưu loại tiền ngay khi bắt đầu tải một loại tiền khác loại đang chọn. Việc lưu chạy song song và app không đợi nó: lưu chậm hay lỗi thì giá vẫn tải như thường. Refresh và Retry không ghi lại, nên lần mở app sau một lần đọc lỗi cũng không ghi `USD` đè lên lựa chọn cũ.
- Đọc mà không ra một mã nằm trong `currenciesList` (chưa lưu gì, mã lạ, sai kiểu, file đọc lỗi) thì app mở bằng `USD`. Lỗi lưu trữ không bao giờ hiện ra cho người dùng.
- Ghi là ghi đè cả file chỉ với khoá của B08, không đọc file cũ trước. File hỏng chỉ làm một lần mở app dùng `USD`; lần chọn kế tiếp ghi đè và file lành lại.
- Đã loại: `shared_preferences` (kéo `jni`; bản ghim `shared_preferences_android` < 2.5.0 vẫn thêm 17 package); `dart:io` trần không qua `package:file` (IO thật không hoàn thành trong `testWidgets`); Hive hoặc SQLite (quá nặng cho một chuỗi bây giờ và vài chục giá ở F7); đọc trong Cubit sau khi màn hình đã mở (khung hình đầu hiện `USD` rồi mới đổi).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `lib/core/error/exceptions.dart`, `failures.dart` | sửa | `CacheException`; `CacheFailure` trong sealed `Failure` (theo template của repo) |
| domain | `repositories/coin_rate_repository.dart` | sửa | Thêm 2 hàm vào interface có sẵn |
| domain | `usecases/get_selected_currency.dart`, `usecases/save_selected_currency.dart` | thêm | Quy tắc "không nằm trong `currenciesList` thì dùng `defaultCurrency`" nằm ở `GetSelectedCurrency` |
| data | `datasources/coin_rate_local_data_source.dart` | thêm | Interface và `Impl` cùng một file. File `<localAppDataPath>\bitcoin_ticker\local_store.json`, ghép bằng `fileSystem.path.join` (không import `package:path`), khóa `selected_currency`. **Đọc**: `localAppDataPath` là `null` thì lỗi; `exists()` sai thì `null` (không bắt theo kiểu exception, vì `MemoryFileSystem` ném `FileSystemException` còn `dart:io` ném `PathNotFoundException`); `readAsString`, `jsonDecode`, không phải `Map` thì lỗi; giá trị không phải `String` thì `null`. **Ghi**: `localAppDataPath` là `null` thì lỗi; `parent.create(recursive: true)`; `writeAsString(jsonEncode({khóa: currency}), flush: true)`, ghi đè cả file và không đọc file cũ. `catch` chung ở ranh giới data source: đọc lỗi ném `CacheException('Could not read saved settings')`, ghi lỗi ném `CacheException('Could not save settings')` |
| data | `repositories/coin_rate_repository_impl.dart` | sửa | Constructor `(this._remote, this._local)`; `CacheException` → `Left(CacheFailure)` |
| presentation | `cubit/coin_rates_cubit.dart` | sửa | `fetchRates`: sau câu chặn của F10 và trước `emit`, ghi nhớ `currency != state.currency`. Sau `emit(Loading)`, nếu là loại tiền mới thì `unawaited(_saveSelectedCurrency(currency))` (lint `unawaited_futures`), bỏ qua kết quả |
| app | `lib/main.dart` | sửa | `main`: `init()` rồi `runApp(await createApp())`. `createApp()` gọi `GetSelectedCurrency` rồi trả `MyApp(startCurrency: …)`; `BlocProvider` gọi `fetchRates(startCurrency)` |
| DI | `lib/injection_container.dart` | sửa | external: `FileSystem` → `const LocalFileSystem()` (lazy); `_initCoinRates`: hai use case, `CoinRateLocalDataSourceImpl(fileSystem: sl(), localAppDataPath: Platform.environment['LOCALAPPDATA'])`; Cubit nhận thêm `saveSelectedCurrency` |
| — | `pubspec.yaml` | sửa | `file: ^7.0.1` vào `dependencies`; chạy `fvm flutter pub get`. Trong `pubspec.lock` chỉ `file` đổi từ `transitive` sang `direct main`; không thêm package nào |
| test | 4 file trong `test/integration/`, `integration_test/app_test.dart` | sửa | Xem phần Test. Không có file bản giả: test dùng thẳng `MemoryFileSystem(style: FileSystemStyle.windows)` |

```dart
class CacheException extends Equatable implements Exception { const CacheException({required this.message}); final String message; }
final class CacheFailure extends Failure { const CacheFailure({required super.message}); CacheFailure.fromException(CacheException e); }
// CoinRateRepository, thêm:
ResultFuture<String?> getSelectedCurrency(); // null: nothing usable saved
ResultVoid saveSelectedCurrency(String currency);
class GetSelectedCurrency implements UseCase<String, NoParams> { const GetSelectedCurrency(CoinRateRepository repository); } // never Left
class SaveSelectedCurrency implements UseCase<Unit, String> { const SaveSelectedCurrency(CoinRateRepository repository); }
abstract interface class CoinRateLocalDataSource { Future<String?> getSelectedCurrency(); Future<void> saveSelectedCurrency(String currency); } // throw CacheException
class CoinRateLocalDataSourceImpl implements CoinRateLocalDataSource {
  const CoinRateLocalDataSourceImpl({required FileSystem fileSystem, required String? localAppDataPath}); // null: every read and write throws CacheException
}
CoinRatesCubit({required GetCoinRates getCoinRates, required SaveSelectedCurrency saveSelectedCurrency});
Future<MyApp> createApp(); // main.dart; MyApp: const MyApp({super.key, required this.startCurrency}); final String startCurrency;
```

## Luồng

1. Mở app khi đã lưu `GBP`: `createApp` đọc ra `GBP` → `runApp` → Cubit `fetchRates('GBP')` phát `Loading(GBP)` đồng bộ trước khung hình đầu. Dropdown hiện `GBP` (đang tắt), thẻ hiện `? GBP`, rồi `Loaded(GBP)`. `GBP` khác `Initial(USD)` nên app ghi lại `GBP`; ghi lại vô hại.
2. Lần đầu mở, mã lạ (`XYZ`, `gbp`), giá trị không phải chuỗi, hoặc file hỏng: app mở bằng `USD` và không ghi gì. File hỏng được ghi đè ở lần chọn loại tiền kế tiếp.
3. Chọn `EUR`: `Loading(EUR)`, lưu `EUR` mà không đợi, tải xong thì `Loaded(EUR)`. Đóng rồi mở lại thì app mở bằng `EUR`. Tải lỗi (`Error(EUR)`) thì vẫn đã lưu `EUR`, vì thứ được nhớ là loại tiền đã chọn.
4. Lưu trả `Left` hoặc không bao giờ xong: Cubit bỏ qua, giá vẫn hiện.
5. Refresh, Retry, và lần tự làm mới của F8 sau này: cùng loại tiền nên không ghi. Lời gọi bị câu chặn của F10 bỏ qua thì cũng không ghi, vì câu chặn đứng trước việc lưu.

## Test cần viết

| # | Tầng · test | Tiêu chí |
| --- | --- | --- |
| 1–3 | Data source, `MemoryFileSystem(style: FileSystemStyle.windows)`, `localAppDataPath` `C:\Users\u\AppData\Local`: `returns the currency it saved`; `returns null when no currency is saved` (chưa có file); `returns null when the saved value is not a string` (file `{"selected_currency": 42}`) | nhớ; không hợp lệ |
| 4 | Data source, bảng: `throws CacheException when the storage cannot be read because <the file is not JSON / the JSON is not an object ([]) / LOCALAPPDATA is not set>`. Không dùng "đường dẫn là một thư mục" làm ca đọc lỗi: `exists()` của `File` trả `false` cho thư mục (đã thử cả `MemoryFileSystem` lẫn đĩa thật), nên ca đó ra `null` | đọc lỗi |
| 5 | Data source, bảng: `throws CacheException when the storage cannot be written because <the bitcoin_ticker folder is a file / LOCALAPPDATA is not set>` | lưu thất bại |
| 6 | Data source: `replaces a damaged file when saving` (file `{"selected_currency": "GB`, lưu `GBP`, đọc ra `GBP`); đỏ khi việc ghi đọc file cũ và để lỗi đọc lọt ra | file hỏng không chặn lần lưu sau |
| 7 | Data source: `saves and reads back on the real file system`, `LocalFileSystem` trong thư mục từ `Directory.systemTemp.createTemp`, xoá trong `tearDown`. Viết bằng `test()`, không `testWidgets`: IO thật không hoàn thành trong `testWidgets` | hành vi thật của `dart:io` khớp `MemoryFileSystem` |
| 8–11 | Repository, `mocktail` cho local: `returns the saved currency…`, `saves the currency through the local data source`, `turns CacheException into CacheFailure when reading` / `… when saving` | nhớ; lưu thất bại |
| 12 | Use case: `opens with the saved currency when it is in currenciesList` (đã lưu `GBP`, khác mặc định) | nhớ |
| 13 | Use case, bảng: `falls back to defaultCurrency when <nothing is saved / the code is unknown (XYZ) / the code is lower case (gbp) / the storage cannot be read>` | không hợp lệ thì `defaultCurrency` |
| 14 | Use case: `passes the currency to the repository` (lưu) | nhớ |
| 15 | Cubit: `saves the currency when a load of another currency starts` | nhớ |
| 16 | Cubit: `does not save when the same currency is loaded again`, seed `Loaded('GBP')`; đỏ khi bỏ điều kiện "loại tiền mới" | lần trước không bị ghi đè |
| 17 | Cubit: `shows prices even when saving fails` (lưu trả `Left(CacheFailure)`): `[Loading, Loaded]` | lưu thất bại không chặn |
| 18 | Cubit: `shows prices while saving has not finished` (`Completer` không bao giờ xong); đỏ khi `await` việc lưu | không chặn |

- Test có sẵn: test cubit thêm stub lưu trả `Right(unit)` trong `setUp`; test repository truyền thêm mock local. Mọi test này phải xanh, kể cả test F10/F2.
- Bốn file integration có sẵn: trong `setUp`, thay `FileSystem` bằng `MemoryFileSystem(style: FileSystemStyle.windows)` như với `http.Client`. Không có bước này, `createApp()` đọc đĩa thật trong `testWidgets` và bài treo tới timeout (ARCHITECTURE mục 6, TESTING mục 4). Sáu chỗ `pumpWidget(const MyApp())` đổi thành `pumpWidget(await createApp())`.
- E2E: regex giá BTC nhận mọi mã trong `currenciesList`, không chỉ `USD`, vì máy thật có thể đã lưu loại tiền khác. Bài này ngoài cổng; chạy một lần nếu có mạng.
- Nhắc `tester`: kho lưu trữ là đăng ký `FileSystem` của `init()`, thay được như `http.Client`; đường dẫn vẫn lấy từ `LOCALAPPDATA` thật nhưng nằm trên `MemoryFileSystem`, nên không đụng đĩa. "Mở lại app": giữ cùng một `MemoryFileSystem`, `sl.reset()`, `init()`, thay lại, rồi `pumpWidget(await createApp())`. "Không hiện `USD` lúc nào": kiểm ngay sau `pumpWidget`, trước khi pump tiếp. Lưu thất bại: tạo sẵn một **file** tên `bitcoin_ticker` trong thư mục `LOCALAPPDATA` của `MemoryFileSystem`. Dữ liệu hỏng: ghi sẵn `local_store.json` không phải JSON.

## Tài liệu phải cập nhật

- ARCHITECTURE, phần của `architect` khi soát: mục 1 dòng Tech stack "Lưu trữ cục bộ"; mục 2 sơ đồ và cây thư mục; mục 5 thêm hai dòng lỗi (đọc lỗi thì mở bằng `defaultCurrency`, ghi lỗi thì giá vẫn tải, cả hai không hiện message); mục 6 bảng DI; mục 7 dòng quyết định về lưu trữ cục bộ (BACKLOG B08 đòi).
- ARCHITECTURE, phần của implementer: mục 1 số test; mục 3 bước 1 (đọc loại tiền đã lưu trước `runApp`, lưu khi đổi loại tiền); mục 9 thêm dòng data source local và hai use case, sửa dòng Repository, Cubit, E2E.
- TESTING: mục 2, dòng "Data source (local)", cột "Thay bằng": `MemoryFileSystem(style: FileSystemStyle.windows)`, cộng một bài trên đĩa thật trong thư mục tạm, viết bằng `test()`. Mục 4: kho lưu trữ trong bộ nhớ là `MemoryFileSystem` thay cho đăng ký `FileSystem`; mọi test dựng bằng `init()` phải thay nó, quên thì bài treo tới timeout vì IO thật không hoàn thành trong `testWidgets`. Mục 5 nêu E2E nhận mọi loại tiền.
- MANUAL_TEST: ST-F6-01 thành `Áp dụng`, dời lên mục 6 ngay trước ST-NF-02, thêm "Sau ca này: chọn lại `USD`". ST-F1-01, điều kiện trước, thêm "lần trước đóng app khi đang chọn `USD`, hoặc chưa mở lần nào".
- USER_MANUAL: mục "Đổi loại tiền" thêm "Lần mở sau, ứng dụng dùng lại loại tiền bạn chọn". Mục 5 viết lại câu hỏi "quay về USD", và đổi câu "Không lưu gì trên máy" thành "chỉ lưu loại tiền đã chọn, trong `%LOCALAPPDATA%\bitcoin_ticker\`".
- CHANGELOG "Chưa phát hành", nhóm **Thêm**: "Ứng dụng nhớ loại tiền đã chọn và dùng lại khi mở lần sau (F6)." BACKLOG tick B08; `design/README.md` B08 thành `đã cài đặt`. LESSONS chỉ thêm khi gặp sự cố thật.

## Ngoài phạm vi

- Không làm gì của F7 (lưu giá, nhãn `Prices from`) hay F8 (timer). Không hiện lỗi lưu trữ lên UI, không thêm logging.
- Không chủ động sửa hay xoá file hỏng lúc đọc (lần ghi sau tự ghi đè nó). Không đụng `windows/`.
- Không đọc, sửa, ghi lần lượt nhiều khoá: B08 chỉ có một khoá. Việc đó thuộc B09 (ARCHITECTURE mục 8, dòng cache).

## Rủi ro và câu hỏi mở

- Cần `architect` quyết định: (1) package: `shared_preferences` hay tự ghi file JSON bằng `dart:io`; (2) một `CoinRateLocalDataSource` đứng sau `CoinRateRepository` có sẵn, B09 dùng lại để lưu giá, hay tách repository riêng cho thiết lập (đề xuất cách đầu); (3) `CacheException`/`CacheFailure` vào `core/`, `GetSelectedCurrency` luôn trả `Right`, lỗi không lên UI; (4) `main.dart` gọi use case trước `runApp` qua `createApp()`, lệch nhẹ khỏi "chỉ Cubit gọi use case" để khung hình đầu đã đúng loại tiền; (5) `SaveSelectedCurrency` nhận thẳng `String`, không có lớp `Params` một trường; (6) kho giả viết tay, hay `InMemorySharedPreferencesAsync` (cần dev dependency `shared_preferences_platform_interface`).
- Ghi đè cả file, không qua file tạm: app bị tắt đúng lúc đang ghi thì file hỏng, lần mở sau dùng `USD`, lần chọn kế tiếp ghi lành lại. Đóng app ngay sau khi chọn có thể mất lần lưu cuối, vì app không đợi việc lưu. Vẫn đạt F6.
- Bản debug, bản giải nén từ zip và E2E dùng chung một file lưu, nên phải sửa ST-F1-01 và ST-F6-01; phiên chính (chủ MANUAL_TEST) xác nhận hai chỗ sửa này. Không có câu hỏi nào làm đổi yêu cầu F6.
- **Kết luận soát lại của architect (2026-12-24, lần 2): Kiến trúc: đạt** với lưu trữ bằng file JSON qua `package:file`. Kết luận lần 1 (bên dưới) đã chấp nhận `shared_preferences` và ghi rằng `windows/` không đổi; điều đó sai. Lần 1 chỉ đọc gói cài đặt cho Windows, không xét cây phụ thuộc bắc cầu. Đã kiểm lại trên ba bản sao tạm của project (gốc; `shared_preferences` 2.5.6; 2.5.6 + ghim `shared_preferences_android` < 2.5.0), mỗi bản `pub get` rồi `flutter build windows --release`:
  - 2.5.6: `jni` vào `FLUTTER_FFI_PLUGIN_LIST`, Release có thêm `dartjni.dll` (61 952 byte, liên kết `C:/Program Files/Java/jdk-11/lib/jvm.lib`, nạp thẳng `jvm.dll`). CMake của `jni` chỉ dựng DLL khi tìm thấy JDK, nên zip phụ thuộc máy build. Đăng ký Dart trên Windows chỉ có `PathProviderWindows` và `SharedPreferencesWindows`, nên DLL không bao giờ được nạp.
  - Bản ghim: `windows/` không đổi, Release đúng 4 file như bản gốc, nhưng vẫn thêm 17 package.
  - `file` lên dependency trực tiếp: lock chỉ đổi kiểu phụ thuộc của `file`, `generated_plugins.cmake` không đổi.
  - Trong `testWidgets`: IO của `MemoryFileSystem(style: windows)` hoàn thành và giả được thiếu file, đọc thư mục, thư mục cha là file; IO thật của `dart:io` treo tới timeout nếu không có `runAsync`. Thiếu file: `dart:io` ném `PathNotFoundException`, `MemoryFileSystem` ném `FileSystemException`. `File.exists()` trả `false` cho thư mục trên cả hai.
  - So sánh các phương án và lý do loại: ARCHITECTURE mục 7. Câu hỏi 1 và 6 dưới đây đổi theo kết luận này; 2–5 giữ nguyên.
  - Câu 1, lần 2: file JSON ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json`, đọc, ghi qua `FileSystem` của `package:file` 7.0.1.
  - Câu 6, lần 2: không có bản giả viết tay; `MemoryFileSystem` thay đăng ký `FileSystem`, cộng một unit test trên đĩa thật.
- Kết luận soát của architect (2026-12-24, lần 1, đã thay bằng lần 2 ở trên cho câu 1 và 6): **Kiến trúc: đạt**, giao cài đặt được, không phải sửa bản thiết kế. Đã kiểm trong mã nguồn `shared_preferences` 2.5.6 và `shared_preferences_windows` 2.4.1 ở pub cache: `getString` ép `as String?`; `setString` trả `Future<void>`; constructor `SharedPreferencesAsync()` ném `StateError` khi chưa có bản cài đặt của nền tảng; bản Windows đọc, ghi file đồng bộ, nuốt lỗi ghi bằng `debugPrint`, và đọc file trước khi ghi. Sáu câu hỏi:
  1. (đã thay) `shared_preferences` 2.5.6, API `SharedPreferencesAsync`.
  2. Một `CoinRateLocalDataSource` sau `CoinRateRepository` có sẵn, B09 dùng lại. Điều kiện tách ra repository thiết lập riêng ghi ở ARCHITECTURE mục 8.
  3. Đồng ý cả ba: `CacheException`/`CacheFailure` vào `core/error/`, `GetSelectedCurrency` không trả `Left`, lỗi lưu trữ không lên UI. Bảng ở ARCHITECTURE mục 5.
  4. Đồng ý `createApp()`. Đây không phải ngoại lệ của quy ước: CONVENTIONS chỉ cấm Cubit gọi repository; `main.dart` là composition root và được gọi `sl()`. Runner chỉ hiện cửa sổ ở khung hình đầu (`SetNextFrameCallback`), nên đọc chậm làm cửa sổ hiện muộn chứ không thoáng `USD`.
  5. Đồng ý `UseCase<Unit, String>`. CONVENTIONS mục 2 đã sửa cho phép nhận thẳng một tham số kiểu có sẵn; độ lệch so với template ghi ở ARCHITECTURE mục 7.
  6. (đã thay) Bản giả `FakeSharedPreferencesAsync` viết tay.
- Phân chia tài liệu, thay cho đoạn tương ứng ở "Tài liệu phải cập nhật". Architect đã viết ARCHITECTURE mục 1 (dòng tổng quan, Tech stack), 2, **3** (bước 1, bước 5, sơ đồ mở app), 5, 6, 7, 8, và CONVENTIONS mục 2 (tham số use case, đọc file lưu trữ, gọi `unawaited`, DI lazy, giá trị môi trường) và mục 5 (cây phụ thuộc bắc cầu, `git status windows/`). Implementer chỉ đối chiếu các mục đó với code, sửa chỗ lệch, rồi làm mục 1 (số test) và mục 9. Sau `fvm flutter pub get`: trong `pubspec.lock` chỉ `file` 7.0.1 đổi từ `transitive` sang `direct main`, và `git status windows/` phải sạch; nếu `windows/flutter/generated_*` đổi thì dừng, hỏi người dùng.
