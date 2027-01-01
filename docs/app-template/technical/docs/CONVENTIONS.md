# Quy ước code — <app_name>

Chỉ ghi những gì máy **không** tự kiểm được. Format do `dart format` quyết định, lint do [analysis_options.yaml](../analysis_options.yaml) quyết định; hai thứ đó không lặp lại ở đây. Lý do của từng lựa chọn kiến trúc nằm ở [ARCHITECTURE.md](ARCHITECTURE.md). Gói nêu dưới đây (`fpdart`, `equatable`, `flutter_bloc`, `get_it`) thêm vào `pubspec.yaml` khi mục backlog đầu tiên cần tới.

## 1. Cấu trúc và đặt tên

- Feature-first: `lib/features/<feature>/{domain,data,presentation}`. Thứ dùng chung cho nhiều feature mới đưa vào `lib/core/`.
- File chỉ có `enum` mà `domain` cần thì đặt ở `lib/core/utils/`: cổng độ phủ coi file như vậy trong `domain` là chưa có test.
- Giữa các feature chỉ phụ thuộc một chiều, không vòng. Feature này dùng `domain` của feature kia, không bao giờ import `data` của feature khác. `core/` không import feature nào. Thêm một chiều hay một loại import mới là quyết định kiến trúc.
- Chia `core/` theo ai được import, ví dụ thư mục Dart thuần (`error/`, `usecase/`, `utils/`) mọi lớp dùng được. `main.dart` và `injection_container.dart` import được mọi thứ.
- Thư mục con cố định:

  | Lớp | Thư mục |
  | --- | --- |
  | `domain` | `entities/`, `repositories/`, `usecases/`, `constants/` |
  | `data` | `datasources/`, `models/`, `mappers/`, `repositories/` |
  | `presentation` | `cubit/`, `pages/`, `widgets/`, `formatters/` |

- Hậu tố class và tên file tương ứng:

  | Thứ | Class | File |
  | --- | --- | --- |
  | Entity | `Item` | `item.dart` |
  | Model | `ItemModel` | `item_model.dart` |
  | Interface repository | `ItemRepository` | `item_repository.dart` |
  | Cài đặt repository | `ItemRepositoryImpl` | `item_repository_impl.dart` |
  | Data source | `ItemRemoteDataSource` + `...Impl`, `ItemLocalDataSource` + `...Impl` | cùng một file |
  | Use case | Động từ + danh từ: `GetItems` | `get_items.dart` |
  | Tham số use case | `GetItemsParams` | cùng file với use case |
  | Cubit và state | `ItemsCubit`, `Items<Trạng thái>` | `items_cubit.dart`, `items_state.dart` (`part`) |
  | Màn hình | `ItemsScreen` | `pages/items_screen.dart` |

- Trong `lib/` chỉ import dạng `package:<app_name>/...`.

## 2. Quy tắc từng lớp

### domain

- Dart thuần. Chỉ được import `equatable`, `fpdart`, `domain` của feature khác theo chiều ở mục 1, và phần Dart thuần của `core/`.
- Entity bất biến, `const` constructor, `Equatable`.
- Không thêm constructor chỉ để test gọi (ví dụ `.empty()`): [TECHNICAL.md](TECHNICAL.md) mục 8.
- Repository là `abstract interface class`, mọi hàm trả `Either<Failure, T>`.
- Use case có đúng một hàm `call`. Từ hai tham số trở lên thì gom vào một lớp `Params` (`Equatable`); không có tham số thì `NoParams`; đúng một tham số mà kiểu có sẵn đã so sánh theo giá trị thì nhận thẳng giá trị đó. Không bao giờ `dynamic` hay nullable.
- Thời gian hiện tại không lấy bằng `DateTime.now()` bên trong domain; nhận từ ngoài vào.

### data

- Model không kế thừa entity. Chuyển đổi bằng extension trong `mappers/` (`toEntity()`).
- Data source **ném** exception (`ServerException`, `NetworkException`, …); repository **bắt** và trả `Failure`. Repository không để exception nào lọt ra ngoài.
- Dữ liệu từ ngoài (JSON của API, file, dữ liệu đã lưu trên máy) kiểm tra kiểu tường minh (`is Map`, `is num`) trước khi dùng. Không ép `as` lên dữ liệu chưa kiểm. Giá trị đã lưu sai kiểu là "không có", không phải lỗi.
- Dependency ngoài (`http.Client`, timeout, kho lưu trữ, hệ thống file, đồng hồ) nhận qua constructor, để test thay được.
- Request quá timeout phải bị **huỷ**, không chỉ thôi chờ, và timeout phủ cả phần đọc body.
- Mọi thứ thuộc về nhà cung cấp (URL, id, tên khoá lưu trữ) nằm trong data source, không rò lên domain.
- Thời điểm trong model, entity và file luôn là UTC; chỉ formatter đổi sang giờ của máy.

### presentation

- Cubit chỉ gọi use case. Không gọi repository, data source, `http` hay kho lưu trữ. Thứ khác được nhận chỉ khi không có luật nghiệp vụ và không có `Failure` để đổi (log, đồng hồ).
- State bất biến, `Equatable`. Cubit lúc nào cũng ở đúng một giai đoạn (đang tải, xong, lỗi) thì state là `sealed class`; chỉ giữ vài giá trị đổi độc lập thì một lớp. Mọi state đều mang đủ dữ liệu để vẽ lại cả màn hình.
- Sau mỗi `await` trong Cubit: kiểm tra `isClosed` và kết quả có còn ứng với lựa chọn hiện tại không, rồi mới `emit`.
- Việc phụ không được làm chậm luồng chính thì gọi bằng `unawaited(...)` và không `emit` theo nó, chỉ khi repository bắt hết exception.
- Widget không chứa logic nghiệp vụ. Định dạng hiển thị đặt trong `formatters/` dưới dạng hàm thuần để test được.
- Màu lấy theo vai trò từ theme, không viết mã màu rải rác trong widget.
- Tài nguyên có vòng đời (`Timer`, `StreamSubscription`) phải huỷ trong `close()`. Chu kỳ, thời lượng nhận qua constructor và có giá trị mặc định.
- Chuỗi trên UI bằng tiếng Anh.

### DI

- Đăng ký trong `injection_container.dart`, mỗi feature một hàm `_init<Feature>()`, theo thứ tự presentation → domain → data → external.
- Cubit: `registerFactory`. Use case, repository, data source, client, kho lưu trữ: `registerLazySingleton`. Biên ngoài bắt buộc lazy: `init()` không được dựng chúng, để test thay bằng bản giả trước lần dùng đầu.
- `sl()` chỉ được gọi trong `injection_container.dart` và `main.dart`.
- Giá trị lấy từ môi trường (`Platform.environment`, `kDebugMode`) chỉ đọc trong `injection_container.dart` hoặc `main.dart` rồi truyền qua constructor, để test thử được cả hai.

## 3. Xử lý lỗi

- Thêm một tình huống lỗi mới thì thêm một dòng vào bảng lỗi ở ARCHITECTURE.md mục 5, kèm message hiển thị.
- Message cho người dùng: câu tiếng Anh ngắn, nói điều đã xảy ra hoặc việc nên làm. Không chứa tên exception, status code, URL, `e.toString()`.
- Đổi một lỗi thành exception của app thì không được bỏ lỗi gốc; chỉ một nơi ghi nó lại (log).
- Không dùng status code giả. `statusCode` chỉ có giá trị khi server thật sự trả về.
- Lỗi lập trình (cấu hình sai, hai danh sách lệch nhau) phải bị một test bắt trước khi chạy app.
- Khối `catch` chung chỉ đặt ở ranh giới với bên ngoài, để UI không kẹt ở trạng thái đang tải.
- Bỏ hẳn một lỗi chỉ khi yêu cầu cho phép và ARCHITECTURE mục 5 có dòng nói xử lý thế nào.

## 4. Comment và tài liệu

- Comment giải thích **tại sao** (ràng buộc, giới hạn, lý do loại một cách làm). Không mô tả lại code.
- Comment và tên trong code bằng tiếng Anh. Tài liệu trong `docs/` bằng tiếng Việt.
- Không để lại `TODO` không có mã mục backlog: `// TODO(B01): ...`.
- Không dùng `print`, `debugPrint`. Cần để lại dấu vết thì ghi qua log của app, khi app đã có.

## 5. Dependency

- Thêm package phải có mục backlog nêu lý do. Trước khi dùng, tra tài liệu hiện hành của đúng phiên bản.
- Ưu tiên thư viện đã có trong `pubspec.yaml` và trong SDK.
- Điều kiện chọn thư viện: [TECHNICAL.md](TECHNICAL.md) mục 5.
- Sau `fvm flutter pub get`, `git status windows/` phải sạch (chỉ Windows desktop).

## 6. Không làm quá

- Không thêm interface khi chỉ có một cài đặt và không cần thay thế trong test.
- Không thêm tham số, cờ, lớp trừu tượng cho nhu cầu chưa có trong REQUIREMENTS.md.
- Ba dòng lặp lại tốt hơn một lớp trừu tượng đoán trước.
- Sửa trong phạm vi mục đang làm. Thấy thứ đáng sửa ở chỗ khác thì thêm mục vào BACKLOG.md.
