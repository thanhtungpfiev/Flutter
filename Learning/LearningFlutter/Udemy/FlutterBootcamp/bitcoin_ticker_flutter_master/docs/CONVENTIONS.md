# Quy ước code — bitcoin_ticker

Chỉ ghi những gì máy **không** tự kiểm được. Format do `dart format` quyết định, lint do [analysis_options.yaml](../analysis_options.yaml) quyết định; hai thứ đó không lặp lại ở đây. Lý do của từng lựa chọn kiến trúc nằm ở [ARCHITECTURE.md](ARCHITECTURE.md).

## 1. Cấu trúc và đặt tên

- Feature-first: `lib/features/<feature>/{domain,data,presentation}`. Thứ dùng chung cho nhiều feature mới đưa vào `lib/core/`. Ngoại lệ: file chỉ có `enum` mà `domain` cần (`ThemeChoice`) nằm ở `core/utils/`, vì cổng độ phủ coi file như vậy trong `domain` là chưa có test. Lý do: ARCHITECTURE mục 7.
- Giữa các feature chỉ có một chiều: `coin_rates` → `settings`. Feature này dùng `domain` của feature kia; riêng màn hình (`pages/`) là chỗ ghép nên dùng thêm được widget và Cubit ở `presentation` của nó. Không bao giờ import `data` của feature khác. `core/` không import feature nào. Thêm một chiều hay một loại import mới là quyết định kiến trúc.
- `core/` chia thư mục theo ai được import. `main.dart` và `injection_container.dart` import được mọi thứ:

  | Thư mục | Chứa | Ai import |
  | --- | --- | --- |
  | `error/`, `usecase/`, `utils/` | Dart thuần: không Flutter, không `dart:io` | mọi lớp |
  | `logging/` | Biết tới file | `data`, `presentation`, `core/storage/` |
  | `storage/` | Biết tới file | `data` |
  | `platform/` | Nói chuyện với Windows: chạy chương trình, báo cho cửa sổ ở `windows/runner/` | `presentation` |
  | `ui/` | Theme, màu, và widget mà nhiều feature cùng dùng | `presentation` |

- Thư mục con cố định:

  | Lớp | Thư mục |
  | --- | --- |
  | `domain` | `entities/`, `repositories/`, `usecases/`, `constants/` |
  | `data` | `datasources/`, `models/`, `mappers/`, `repositories/` |
  | `presentation` | `cubit/`, `pages/`, `widgets/`, `formatters/` |

- Hậu tố class và tên file tương ứng:

  | Thứ | Class | File |
  | --- | --- | --- |
  | Entity | `CoinRate` | `coin_rate.dart` |
  | Model | `CoinRateModel` | `coin_rate_model.dart` |
  | Interface repository | `CoinRateRepository` | `coin_rate_repository.dart` |
  | Cài đặt repository | `CoinRateRepositoryImpl` | `coin_rate_repository_impl.dart` |
  | Data source | `CoinRateRemoteDataSource` + `...Impl`, `...LocalDataSource` + `...Impl` | cùng một file |
  | Use case | Động từ + danh từ: `GetCoinRates` | `get_coin_rates.dart` |
  | Tham số use case | `GetCoinRatesParams` | cùng file với use case |
  | Cubit và state | `CoinRatesCubit`, `CoinRates<Trạng thái>` | `coin_rates_cubit.dart`, `coin_rates_state.dart` (`part`) |
  | Màn hình | `PriceScreen` | `pages/price_screen.dart` |

- Trong `lib/` chỉ import dạng `package:bitcoin_ticker/...`.

## 2. Quy tắc từng lớp

### domain

- Dart thuần. Chỉ được import `equatable`, `fpdart`, `domain` của feature khác theo chiều ở mục 1, và `core/error/`, `core/usecase/`, `core/utils/`.
- Entity bất biến, `const` constructor, `Equatable`.
- Repository là `abstract interface class`, mọi hàm trả `ResultFuture<T>` (`Either<Failure, T>`).
- Use case có đúng một hàm `call`. Từ hai tham số trở lên thì gom vào một lớp `Params` (`Equatable`); không có tham số thì dùng `NoParams`; đúng một tham số mà kiểu có sẵn đã so sánh theo giá trị (`String`, `int`, `bool`, enum) thì nhận thẳng giá trị đó: `UseCase<Unit, String>`. Không bao giờ `dynamic` hay nullable. Lý do: ARCHITECTURE mục 7.
- Thời gian hiện tại không lấy bằng `DateTime.now()` bên trong domain; nhận từ ngoài vào.

### data

- Model không kế thừa entity. Chuyển đổi bằng extension trong `mappers/` (`toEntity()`).
- Data source **ném** exception (`ServerException`, `NetworkException`, …); repository **bắt** và trả `Failure`. Repository không để exception nào lọt ra ngoài. Lỗi gốc đi vào log theo mục 3.
- Dữ liệu từ ngoài (JSON của API, dữ liệu đã lưu trên máy) phải kiểm tra kiểu tường minh (`is Map`, `is num`) trước khi dùng. Không ép `as` lên dữ liệu chưa kiểm.
- Thứ cần nhớ giữa hai lần mở app nằm trong `local_store.json`. Data source đọc, ghi nó chỉ qua `LocalStore` (`core/storage/`) nhận từ constructor, không tự mở file. Mỗi data source giữ tên khoá của mình; khoá mới ghi vào danh sách ở ARCHITECTURE mục 5.
- Lớp mở file (`LocalStore`, `core/logging/`) đi qua `FileSystem` của `package:file` nhận từ constructor, không gọi `File` của `dart:io` (test thay bằng `MemoryFileSystem`). Ngoại lệ duy nhất trong `lib/` là bước tạo file log ở `core/logging/log_file_writer.dart`, vì `package:file` 7.0.1 bỏ qua `exclusive` (ARCHITECTURE mục 7). Biết file chưa có bằng `exists()`, không bằng kiểu exception: `PathNotFoundException` chỉ có ở `dart:io`, `MemoryFileSystem` ném `FileSystemException`. Nội dung phải là JSON object, từng giá trị phải đúng kiểu; giá trị sai kiểu là "không có" (`null`), không phải lỗi.
- Mọi lần đọc và ghi `local_store.json` chạy lần lượt qua hàng đợi duy nhất của `LocalStore`. Một lần lưu là **một** lượt, tức một lời gọi `update()`: đọc file cũ, sửa khoá của mình, giữ khoá khác, ghi. Nội dung cũ hỏng thì coi là rỗng; lỗi IO khi đọc file cũ thì lần lưu đó lỗi và file giữ nguyên. Lý do: ARCHITECTURE mục 5, mục 7.
- Giờ hiện tại lấy từ `Clock` (`core/utils/typedefs.dart`) nhận qua constructor. Thời điểm trong model, entity và file luôn là UTC; chỉ formatter đổi sang giờ của máy.
- Lưu cache là hệ quả của việc tải thì repository tự gọi, bằng `unawaited` qua một hàm riêng bắt `CacheException`, để lưu chậm hay lỗi không ảnh hưởng kết quả trả về.
- Mọi thứ thuộc về nhà cung cấp (URL, id của coin, tên khoá lưu trữ) nằm trong data source, không rò lên domain.
- Dependency ngoài (`http.Client`, timeout, kho lưu trữ) nhận qua constructor.
- Request quá timeout phải bị **huỷ** (`http.AbortableRequest`), không chỉ thôi chờ, và timeout phủ cả phần đọc body. Data source tự ném `TimeoutException`; không dựa vào `RequestAbortedException`, vì nó là `ClientException` nên sẽ thành lỗi mất mạng. Lý do: ARCHITECTURE mục 7.

### presentation

- Cubit chỉ gọi use case. Không gọi repository, data source, `http`, hay kho lưu trữ. Ngoài use case, Cubit chỉ nhận thêm `AppLogger`, `Clock` và `FolderOpener` của `core/`: ba thứ không có luật nghiệp vụ và không có `Failure` để đổi. Lý do: ARCHITECTURE mục 7.
- State bất biến, `Equatable`. Cubit lúc nào cũng ở đúng một giai đoạn (đang tải, xong, lỗi) thì state là `sealed class`; Cubit chỉ giữ vài giá trị đổi độc lập với nhau (`SettingsCubit`) thì state là một lớp; Cubit chỉ giữ một giá trị enum (`ThemeCubit`) thì state là chính enum đó, không bọc thêm. Mọi state đều mang đủ dữ liệu để vẽ lại cả màn hình (ví dụ `currency` đang chọn). Dữ liệu mà nhiều state có thể có (giá đang hiện) là một trường nullable ở lớp cha; state nào chắc chắn có thì bắt buộc trong constructor của nó.
- Sau mỗi `await` trong Cubit: kiểm tra `isClosed` và kết quả có còn ứng với lựa chọn hiện tại không, rồi mới `emit`.
- Việc phụ không được làm chậm luồng chính (ví dụ lưu loại tiền đã chọn) thì gọi use case bằng `unawaited(...)` và bỏ qua kết quả, không `emit` theo nó. Chỉ làm vậy khi repository bắt hết exception, để future không đợi đó không bao giờ ném.
- Widget không chứa logic nghiệp vụ. Định dạng hiển thị đặt trong `formatters/` dưới dạng hàm thuần để test được.
- Màu lấy theo vai trò, bằng `AppColors.of(context)` gọi trong `build`. Không viết mã màu và không import `DraculaColors`, `AlucardColors` ngoài `core/ui/app_colors.dart`; `Colors.transparent` thì được. Chưa có vai trò hợp thì thêm một vai trò với màu ở cả hai bộ, đừng mượn vai trò khác chỉ vì đang trùng mã: hai bộ tách màu khác nhau. Lý do: ARCHITECTURE mục 7.
- Đổi giao diện thì cả cửa sổ đổi màu cùng lúc: không để widget nào tự pha màu theo nhịp riêng. `appTheme` đã tắt hiệu ứng của `TextButton`, `IconButton`; dùng loại nút Material khác thì tắt cho nó ở đó. Chữ nằm trong `Material` mà không phải nút thì ghi màu tường minh, vì `Material` pha màu chữ mặc định trong 200 ms. Lý do: ARCHITECTURE mục 7.
- Tài nguyên có vòng đời (`Timer`, `StreamSubscription`) phải huỷ trong `close()`.
- Tác vụ định kỳ: `Timer` nằm trong Cubit, chu kỳ nhận qua constructor và có giá trị mặc định. Đến hạn thì gọi đúng hàm tải mà thao tác của người dùng gọi, để chỉ có một câu chặn. Test bằng thời gian giả của `testWidgets` với chu kỳ thật, không rút ngắn chu kỳ. Lý do: ARCHITECTURE mục 7.
- Chuỗi trên UI bằng tiếng Anh.

### Log (`core/logging/`)

- Ghi bằng `AppLogger` nhận qua constructor. Không gọi static, không gọi `sl()` để lấy nó ngoài `injection_container.dart` và `main.dart`. Nơi khác chỉ dùng `app_logger.dart`; `log_entry.dart`, `log_file_writer.dart` và `source_location.dart` là phần bên trong.
- `log()` không ném và không có gì để đợi: không bọc `try`/`catch`, không để kết quả hiển thị phụ thuộc vào nó.
- Nội dung bằng tiếng Anh, mức theo phần "Ghi những gì" của F15. Không ghi giá của các coin.
- Ai ghi gì: Cubit ghi kết quả của việc nó gọi (một lần tải, một dòng) và tên state mới, trong `onChange`, Cubit nào cũng vậy; lớp giữ một file ghi lỗi đọc, ghi file đó, và mỗi lần đọc, ghi thành công ở mức `DEBUG`; data source remote ghi request và phản hồi dùng được ở mức `DEBUG`, còn lỗi thì gắn `origin` (mục 3). Repository và use case không ghi.
- Vị trí trong mã nguồn do `AppLogger` tự lấy (F17): không gõ tên file, hàm hay số dòng vào nội dung.
- Hàm chỉ ghi hộ hàm khác (`onChange`, `_logLoad`, `_logDone`, `_warn`) truyền `forCaller: true`, để dòng log trỏ vào hàm đã gọi nó. Hàm ghi hộ không `async`, và được gọi thẳng từ hàm làm việc hoặc closure của hàm đó: ghi sau một `await` thì hàm gọi có thể không còn trong stack trace và dòng log mất vị trí. Mỗi hàm ghi hộ có test kiểm vị trí bằng `AppLogger` thật, vì quên `forCaller` thì app vẫn chạy và dòng log trỏ sai hàm. Lý do: ARCHITECTURE mục 7.
- Dòng đổi state trỏ vào hàm đã gọi `emit`. Vì vậy hàm quyết định state mới thì tự gọi `emit`, không gom vào một hàm phụ chỉ để `emit`; và nghe `Stream` bằng hàm có tên (`listen(_onFileStatus)`), không bằng closure viết trong constructor, nếu không vị trí thành `SettingsCubit.new`.
- Tín hiệu do chính việc ghi log phát ra (`fileStatusChanges`) chỉ được phát khi giá trị đổi, và không mang thứ đổi theo từng lần ghi. Nó làm Cubit đổi state, đổi state là một dòng log mới, nên sai quy tắc này thì log tự nuôi chính nó. Lý do: ARCHITECTURE mục 7.
- Nơi ghi không hỏi mức đang chọn: gọi `log()` với mức của sự kiện, `AppLogger` lọc. Mức của sự kiện là `LogLevel`, mức người dùng chọn là `LogThreshold`.
- `AppLogger` chỉ phát sự kiện sau `start()`. Test dựng riêng nó phải gọi `start()`; `createApp()` gọi `start()` trên mọi đường ra. Lý do: ARCHITECTURE mục 7.
- Không ghi `toString()` của state, entity, model: ở bản debug Equatable in cả giá. Cần tên thì dùng `runtimeType`.
- Lỗi do app tự tạo về dữ liệu từ ngoài nói thiếu hay sai cái gì (`No BTC price for bitcoin`), không kèm giá trị nhận được.
- Trong `core/logging/` chỉ `uncaught_errors.dart` được import `flutter`, để `data` ghi log mà không kéo Flutter vào.

### DI

- Đăng ký trong `injection_container.dart`, mỗi feature một hàm `_init<Feature>()`, theo thứ tự presentation → domain → data → external.
- Cubit: `registerFactory`. Riêng Cubit phải có một giá trị đọc được lúc mở app ngay trong state ban đầu thì `registerFactoryParam`, và `main.dart` truyền giá trị đó (`ThemeCubit`); nếu giá trị vào được qua một hàm mà Cubit vốn có (`fetchRates` của `CoinRatesCubit`) thì không dùng kiểu này. Lý do: ARCHITECTURE mục 7. Use case, repository, data source, client, kho lưu trữ: `registerLazySingleton`. `LocalStore` và `AppLogger` giữ state (hàng đợi) nên không bao giờ `registerFactory`; cả hai đăng ký riêng, ngoài các hàm `_init<Feature>()`. Biên ngoài (`http.Client`, `FileSystem`, `Clock`, `FolderOpener`) bắt buộc lazy: `init()` không được dựng chúng, để test thay bằng bản giả trước lần dùng đầu. Giá trị lấy từ môi trường (`Platform.environment`) chỉ đọc trong `injection_container.dart` rồi truyền qua constructor.
- `sl()` chỉ được gọi trong `injection_container.dart` và `main.dart`.
- `kDebugMode` chỉ được đọc trong `main()`; lớp khác nhận khác biệt giữa bản debug và bản release qua tham số, để test thử được cả hai.

## 3. Xử lý lỗi

- Thêm một tình huống lỗi mới thì thêm một dòng vào bảng lỗi ở ARCHITECTURE.md mục 5, kèm message hiển thị.
- Message cho người dùng: câu tiếng Anh ngắn, nói điều đã xảy ra hoặc việc nên làm. Không chứa tên exception, status code, URL, `e.toString()`.
- Đổi một lỗi thành exception của app thì không được bỏ lỗi gốc, và chỉ một nơi ghi nó vào log. Chỗ bắt biết mức log thì ghi ngay và ném exception không có `origin`. Không biết (mức tuỳ ai gọi) thì gắn `origin` gồm lỗi, stack trace và mô tả phản hồi nếu có, để lớp biết mức ghi; `fromException` của `Failure` chép `origin` sang. Bắt bằng `catch (e, stackTrace)`; lỗi do app tự phát hiện thì dùng `StackTrace.current`.
- `origin` chỉ để ghi log: không đưa vào `props`, state hay UI. Vì `==` không thấy nó, mỗi chỗ gắn hoặc chép nó cần một test đọc thẳng `origin`. Lý do: ARCHITECTURE mục 5, mục 7.
- Không dùng status code giả. `statusCode` chỉ có giá trị khi server thật sự trả về.
- Lỗi lập trình (cấu hình sai, hai danh sách lệch nhau, tên kênh lệch giữa Dart và runner) phải bị một test bắt trước khi chạy app, không chỉ dựa vào xử lý lúc chạy.
- Khối `catch` chung chỉ đặt ở ranh giới với bên ngoài (data source remote, `LocalStore`, chỗ `SettingsCubit` gọi `FolderOpener`), để UI không kẹt ở trạng thái đang tải hay đang mở.
- Bỏ hẳn một lỗi, tức không có `Failure` và không có dòng log, chỉ khi F15 không đòi ghi nó và ARCHITECTURE mục 5 có dòng nói xử lý thế nào. Khi đó kết thúc lời gọi bằng `.ignore()`, không bằng `unawaited`: `unawaited` để lỗi vào log như một lỗi không ai bắt.

## 4. Comment và tài liệu

- Comment giải thích **tại sao** (ràng buộc của proxy, giới hạn của API, lý do loại một cách làm). Không mô tả lại code.
- Comment và tên trong code bằng tiếng Anh. Tài liệu trong `docs/` bằng tiếng Việt.
- Không để lại `TODO` không có mã mục backlog. Viết `// TODO(B12): ...`.
- Không dùng `print`, `debugPrint`. Cần để lại dấu vết thì ghi bằng `AppLogger` (mục 2, Log). Ngoại lệ duy nhất: `main()` truyền `debugPrintSynchronously` vào `init()` để `AppLogger` in ra console ở bản debug.

## 5. Dependency

- Thêm package phải có mục backlog nêu lý do. Trước khi dùng, tra tài liệu hiện hành của đúng phiên bản.
- Ưu tiên thư viện đã có trong `pubspec.yaml` và trong SDK.
- Package mới phải hỗ trợ Windows desktop.
- Xét cả cây phụ thuộc bắc cầu (`fvm flutter pub deps`), không chỉ gói cài đặt cho Windows. Plugin federated của `flutter/packages` (`shared_preferences`, `path_provider`) nay kéo `jni` qua gói Android, và `jni` là FFI plugin được build cả cho Windows (ARCHITECTURE mục 7).
- Sau `fvm flutter pub get`, `git status windows/` phải sạch. `windows/flutter/generated_plugins.cmake` đổi thì dừng lại: có code native sắp vào bản phát hành, đó là quyết định kiến trúc, và mọi sửa trong `windows/` phải hỏi người dùng.

## 6. Không làm quá

- Không thêm interface khi chỉ có một cài đặt và không cần thay thế trong test.
- Không thêm tham số, cờ, lớp trừu tượng cho nhu cầu chưa có trong REQUIREMENTS.md.
- Ba dòng lặp lại tốt hơn một lớp trừu tượng đoán trước.
- Sửa trong phạm vi mục đang làm. Thấy thứ đáng sửa ở chỗ khác thì thêm mục vào BACKLOG.md.
