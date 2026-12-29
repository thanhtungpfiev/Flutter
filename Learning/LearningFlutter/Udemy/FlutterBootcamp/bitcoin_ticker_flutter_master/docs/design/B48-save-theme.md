# B48 — F14: Lưu và đọc giao diện đã chọn

Yêu cầu: F14 (ý "Nhớ lựa chọn", phần lưu và đọc; dòng Bảo mật trong bảng các dòng phải sửa) trong [appearance.md](../requirements/appearance.md) · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — thêm một file vào `lib/core/utils/`, thêm hai đăng ký DI, thêm một khoá vào `local_store.json`

## Quyết định đáng chú ý

- **Người dùng chưa thấy gì khác.** Mục này chỉ thêm khả năng lưu và đọc; app chưa gọi tới nó. Công tắc và việc áp dụng là B50.
- **Lưu cùng file, cùng chỗ với loại tiền và mức log**: thêm một khoá `theme` vào `local_store.json`. File của 1.3.0 dùng tiếp nguyên trạng. Các lần ghi chồng nhau không xoá khoá của nhau, vì mọi lần ghi đã đi qua một hàng đợi (có từ B55).
- **Quy tắc "không dùng được thì `System`" chỉ nằm ở một chỗ**, use case `GetThemeChoice`, như `Info` của mức log.
- **Ổ đĩa treo lúc đọc: B48 không phải làm gì**, vì app chưa đọc giao diện lúc mở. Hạn 5 giây của F16 nằm ở `createApp()`; B50 cho việc đọc giao diện vào cùng hạn đó.
- **Kiểu ba lựa chọn đặt ở `core/utils/`, cạnh `LogThreshold`**, không ở `domain/entities/`: file chỉ có `enum` không có dòng nào để đo độ phủ, và cổng coi file như vậy trong `domain` là chưa có test nên đỏ (đã chạy thử `check_coverage.dart` trên một project tạm).
- Đã loại: nới `tool/check_coverage.dart` để nhận `enum` (sửa cổng ngoài phạm vi mục); thêm hàm vào `enum` chỉ để có dòng mà đo; dùng `ThemeMode` của Flutter (`domain` không được import Flutter); lưu trong file riêng (thêm một hàng đợi, một chỗ lỗi).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `lib/core/utils/theme_choice.dart` | thêm | `ThemeChoice`, `defaultThemeChoice`. Comment ghi: tên giá trị là thứ được lưu, đổi tên là mất lựa chọn đã lưu |
| settings/domain | `repositories/settings_repository.dart` | sửa | Thêm hai hàm |
| settings/domain | `usecases/get_theme_choice.dart`, `usecases/save_theme_choice.dart` | thêm | Đọc kèm quy tắc mặc định; lưu |
| settings/data | `datasources/settings_local_data_source.dart` | sửa | Thêm hai hàm, khoá `theme`. Cả ba khoá kiểm tên bằng `values.asNameMap()` của SDK; bỏ hàm phụ `_levelNamed` |
| settings/data | `repositories/settings_repository_impl.dart` | sửa | Hai hàm mới qua `_guard`, `_save` có sẵn |
| — | `lib/injection_container.dart` | sửa | Hai use case, lazy singleton, trong `_initSettings()` |

```dart
// core/utils/theme_choice.dart
enum ThemeChoice { system, light, dark }
const defaultThemeChoice = ThemeChoice.system;

// SettingsRepository, thêm
ResultFuture<ThemeChoice?> getThemeChoice(); // null: không có gì dùng được
ResultVoid saveThemeChoice(ThemeChoice choice);

// SettingsLocalDataSource, thêm; ném CacheException
Future<ThemeChoice?> getThemeChoice();
Future<void> saveThemeChoice(ThemeChoice choice);

class GetThemeChoice implements UseCase<ThemeChoice, NoParams> {} // không bao giờ Left
class SaveThemeChoice implements UseCase<Unit, ThemeChoice> {}
// cả hai: const <Tên>(SettingsRepository repository)
```

Không sửa `main.dart`, `LocalStore`, `presentation/`. Không xoá file, không thêm package.

## Luồng

1. **Lưu**: `SaveThemeChoice` → repository → data source → `LocalStore.update()`, ghi `ThemeChoice.name` vào khoá `theme`, giữ các khoá khác. Chọn `system` cũng ghi ra `"system"`. Lỗi: `LocalStore` ghi `WARNING` như có sẵn, repository đổi `CacheException` thành `Left(CacheFailure)`; không ném.
2. **Đọc**: giá trị không đúng nguyên văn một trong ba tên thì data source trả `null`, không phải lỗi, không có dòng log trên `DEBUG`. `null` và `Left` đều thành `defaultThemeChoice` ở `GetThemeChoice`.
3. **B50 nối vào đâu**: `createApp()` gọi `GetThemeChoice` cùng hai use case đang có, trong cùng `Future.wait` và hạn 5 giây, giá trị khởi đầu `defaultThemeChoice`; đổi `ThemeChoice` sang `ThemeMode` ở phía Flutter; bấm công tắc thì đổi ngay rồi `unawaited(saveThemeChoice(x))`. Lần đọc thêm đó làm số dòng `Read` và `Could not read local_store.json` lúc mở app tăng một; việc sửa test theo nó thuộc B50.

## Điểm chạm cho test

- Ở mục này giao diện chưa chọn được hay nhìn thấy được trên màn hình, và app chưa đọc nó lúc mở. Test gọi thẳng hai use case lấy từ `sl`.
- Kiểu: `enum ThemeChoice { system, light, dark }`, `const defaultThemeChoice`, ở `lib/core/utils/theme_choice.dart`.
- Lưu: `await sl<SaveThemeChoice>()(ThemeChoice.dark)`, trả `Either<Failure, Unit>`; `lib/features/settings/domain/usecases/save_theme_choice.dart`.
- Đọc: `await sl<GetThemeChoice>()(const NoParams())`, trả `Either<Failure, ThemeChoice>`; `lib/features/settings/domain/usecases/get_theme_choice.dart`. `NoParams` ở `lib/core/usecase/usecase.dart`; `Either` của `package:fpdart/fpdart.dart`.
- Dựng app: `await init()` (`lib/injection_container.dart`), gỡ và đăng ký lại trong `sl` `http.Client`, `FileSystem`, khi cần giờ cố định thì cả `Clock` (`DateTime Function()`), rồi `await createApp()` (`lib/main.dart`); `tearDown` gọi `sl.reset()`. Lấy use case từ `sl` trong thân `testWidgets`, không trong `setUp`.
- "Mở lại app": giữ cùng `MemoryFileSystem(style: FileSystemStyle.windows)`, `sl.reset()`, dựng lại như trên.
- File lưu: `<Platform.environment['LOCALAPPDATA']>\bitcoin_ticker\local_store.json`. Khoá mới `theme`, giá trị `system`, `light`, `dark`. Khoá có từ trước: `selected_currency` (chuỗi); `log_level` (file) và `console_log_level`, giá trị `debug`, `info`, `warning`, `error`, `off`; `rates` (`{"USD": {"loaded_at": "<ISO 8601 UTC>", "prices": {"BTC": 1.5, "ETH": 1.5, "LTC": 1.5}}}`). File của 1.3.0 chỉ có `selected_currency` và `rates`.
- Lưu và đọc thứ khác: `sl<SaveFileLogLevel>()`, `sl<SaveConsoleLogLevel>()` nhận `LogThreshold` (`lib/core/utils/log_threshold.dart`); `sl<GetLogLevels>()(const NoParams())` trả `({LogThreshold file, LogThreshold console})` trong `Either`; ba file ở `lib/features/settings/domain/usecases/`. Loại tiền chọn bằng `pickCurrency(tester, 'SGD')` (`test/helpers/currency_panel.dart`); giá được lưu sau mỗi lần tải xong.
- Ghi lỗi: đăng ký `FaultyFileSystem(FileSystem delegate, {required String folder})` (`test/helpers/faulty_file_system.dart`) làm `FileSystem`, `folder` là đường dẫn file lưu, rồi `fault = DiskFault.writeFails`; `DiskFault.none` là hết lỗi. Đọc lỗi: để nội dung không phải JSON trong file lưu.
- Helper có sẵn khác: `priceCard(coin, giá, loại tiền)` (`test/helpers/price_card.dart`), `fixture('coin_rates_usd.json')` (`test/fixtures/fixture_reader.dart`). Không có helper mới, không có chuỗi hiển thị mới.

## Test cần viết

| Test | Tiêu chí |
| --- | --- |
| `settings_local_data_source_test`, nhóm `F14 theme`: `returns no choice when none is saved` · `reads back each choice: <tên>` (kèm nội dung file là `{"theme": "<tên>"}`) | Lưu rồi đọc lại; chưa lưu |
| cùng nhóm, bảng `"sepia"`, `"Dark"`, `42`, `null`, `["dark"]`: `a strange value is no choice and leaves the other keys` (loại tiền, mức log vẫn đọc được; không có dòng log trên `DEBUG`) | Giá trị lạ, sai kiểu |
| Mở rộng bài có sẵn thành `keeps currency, prices, both levels and the theme when all are saved at once` (năm lần lưu, mọi thứ tự, hai data source chung một `LocalStore`) | Không mất khoá của nhau, hai chiều, kể cả ghi chồng |
| `reads the file written by 1.3.0 and keeps it when the theme is saved` (chưa có giao diện thì `null`; loại tiền và giá đọc được trước và sau khi lưu) | File của 1.3.0 |
| `settings_repository_impl_test`, nhóm `theme`: `returns the saved choice` · `saves the choice` · `turns CacheException into CacheFailure when reading` · `… when saving` | Đọc lỗi; lưu lỗi không ném |
| `get_theme_choice_test`, bảng: `returns the saved choice: <tên>` · `uses System when nothing usable is saved` · `uses System when the storage cannot be read` | Mặc định `System` |
| `save_theme_choice_test`: `passes the choice to the repository` · `returns the failure when saving fails` | Lưu; lưu lỗi không ném |

- Tiêu chí của F6, F7 và "app chạy y như trước": toàn bộ test có sẵn xanh, không sửa `expect` nào ngoài bài lưu cùng lúc ở trên (chỉ thêm).
- Integration (`tester`, đồ thị DI thật): mở lại app đọc ra đúng từng lựa chọn; chưa lưu, giá trị lạ, sai kiểu, file hỏng ra `System`; lưu lỗi không ném; loại tiền, giá, hai mức log và giao diện cùng còn sau khi mở lại, lưu theo cả hai chiều và từ file 1.3.0. End-to-end không thêm bài.

## Tài liệu phải cập nhật

- REQUIREMENTS mục 3, Bảo mật, câu mới: "Chỉ lưu cục bộ dữ liệu không nhạy cảm: loại tiền đã chọn, giá và thời điểm tải, giao diện đã chọn (F14), mức log đã chọn của file và của console (F16), và log chẩn đoán theo F15; log chỉ nằm trên máy, app không tự gửi đi."
- ARCHITECTURE: mục 1 (hàng Lưu trữ cục bộ); mục 2 (sơ đồ, cây thư mục); mục 5, Lưu trữ cục bộ (tiêu đề thêm F14, hàng `theme` không dùng được, danh sách khoá, `GetThemeChoice` không trả `Left`); mục 6; mục 7 (chỗ đặt `ThemeChoice`; `SettingsRepository` giữ thêm giao diện); mục 8 (hàng "Lưu thêm một thiết lập": việc còn lại của B50); mục 9. BACKLOG tick B48; trạng thái bản thiết kế.
- Không đổi MANUAL_TEST, USER_MANUAL, CHANGELOG: người dùng chưa chọn được giao diện. Câu "Ứng dụng có lưu hay gửi dữ liệu gì" của USER_MANUAL sửa ở B50.

## Ngoài phạm vi

- Bộ màu (B49); công tắc, đọc lúc mở app, theo hệ thống, Cubit (B50); thanh tiêu đề, hiệu ứng (B51). Không thêm hạn chờ vào use case hay `LocalStore`.

## Rủi ro và câu hỏi mở

- Không có câu hỏi cho người dùng. Kiến trúc: đạt (2026-12-29). `ThemeChoice` ở `core/utils/`, lý do ở ARCHITECTURE mục 7.
- Trên ổ đĩa treo, `GetThemeChoice` và `SaveThemeChoice` không bao giờ xong, như các use case thiết lập khác; B50 phải gọi chúng theo "Luồng" bước 3.
