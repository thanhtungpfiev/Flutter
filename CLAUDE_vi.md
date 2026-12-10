# CLAUDE.md

> [English](CLAUDE.md) · Tiếng Việt

File này hướng dẫn Claude Code (claude.ai/code) khi làm việc với code trong repo này. Claude Code chỉ tự nạp bản tiếng Anh `CLAUDE.md`; bản này để người đọc.

## Repo này là gì

Một monorepo học tập cá nhân: nhiều project Flutter/Dart **độc lập**, mỗi project theo một khoá học hoặc tutorial. Không có workspace gốc, không có package dùng chung, không có CI. Mọi việc luôn chỉ nằm trong một thư mục project.

Bố cục: `Learning/<LearningFlutter|LearningDart>/<Khoá học hoặc tác giả>/<project>/`. Các thư mục khoá học gồm `FlutterGuys`, `dbestech`, `RivaanRanawat`, `NetNinja`, `200Lab`, `FullstackSchool`, `Spellthorn`, `Udemy/...`, `GoogleCodeLabs`, `Example`. Có một project không phải Flutter: `Learning/LearningFlutter/dbestech/dbestech_ecomly/dbestech_ecomly_server` (backend Node/Express + MongoDB cho app ecomly).

Đang làm gần đây (xem `git log` để chắc chắn): `RivaanRanawat/blog_app`, `FlutterGuys/ecommerce_clone`, `dbestech/dbestech_ecomly`, `dbestech/education_app`.

`dbestech/resources/education_app_code_along-*` là bản copy code mẫu của tác giả khoá học — đọc để so sánh, không sửa.

Tài liệu chung của repo nằm trong `docs/`: `flutter-clean-architecture-template.md` (kiến trúc đích cho mọi app) và `clean-architecture-migration-plan.md` (danh sách app cần refactor theo thứ tự, kèm điểm độ lệch).

## Lệnh

`flutter` **không** có trong PATH ở môi trường này; Flutter được quản lý bằng FVM (`fvm` có trong PATH, SDK mặc định 3.27.4). Mỗi project khai báo ràng buộc Dart SDK khác nhau trong `pubspec.yaml` (ví dụ `blog_app` cần `sdk: ^3.10.0`, mới hơn bản mặc định của FVM), nên kiểm tra ràng buộc trước khi chạy và chọn phiên bản phù hợp bằng `fvm use <version>` / `fvm flutter ...` khi cần. Không project nào commit `.fvmrc`.

Chạy mọi lệnh từ bên trong thư mục project:

```bash
fvm flutter pub get
fvm flutter analyze                       # lint: package:flutter_lints (analysis_options.yaml mặc định)
fvm flutter test                          # toàn bộ test
fvm flutter test test/path/to/file_test.dart                 # một file
fvm flutter test test/path/to/file_test.dart --plain-name "test name"   # một test
fvm flutter run -d windows                # đa số app cũng có target android/ios
fvm dart run build_runner build --delete-conflicting-outputs  # project dùng mockito (ví dụ weather_clean_architecture_tdd sinh lại test/helpers/test_helper.mocks.dart)
```

Node server (`dbestech_ecomly_server`): `npm install` rồi `npm start` (nodemon `app.js`). Cần file `.env` dựa trên `.env.example`; xem `setup-local-mongodb.md` để cài MongoDB local. Không có test.

Test: đa số project chỉ có `widget_test.dart` mặc định. Bộ test thật có ở `FlutterGuys/weather_clean_architecture_tdd` (mockito + bloc_test, test mô phỏng theo các layer của `lib/`) và `FlutterGuys/movie_app`.

## Các pattern kiến trúc dùng chung giữa các project

Đa số project lớn cài đặt **Clean Architecture** với cùng các thành phần; hiểu một project là hiểu các project còn lại:

- **Layer**: `data` (data source → model → repository impl) / `domain` (entity, repository trừu tượng, use case) / `presentation` (Bloc/Cubit, page, widget).
  - Feature-first (`lib/features/<feature>/{data,domain,presentation}`) — ví dụ `blog_app`.
  - Layer-first (`lib/{data,domain,presentation}/<feature>`) — ví dụ `ecommerce_clone` (bloc/widget/helper dùng chung nằm trong `lib/common`).
- **Use case** cài đặt interface chung `UseCase<Type, Params>` trong `lib/core/usecase/` với một phương thức `call(...)` duy nhất.
- **Xử lý lỗi**: repository trả về `Either<Failure, T>` (`dartz`); data source ném exception (ví dụ `ServerException`), repository bắt lại và chuyển thành `Failure`.
- **Ánh xạ Model ↔ Entity** làm bằng các file `extension` của Dart trong `data/<feature>/extensions/` thay vì method trên model.
- **DI** bằng `get_it`: biến toàn cục `sl` trong `lib/service_locator.dart` (`initializeDependencies()` được gọi từ `main`). Data source/repository/use case là singleton; Cubit/Bloc đăng ký bằng `registerFactory` và cung cấp qua `MultiBlocProvider` trong `main.dart`. Khi thêm feature, đăng ký mọi class mới ở đó theo đúng thứ tự phụ thuộc.
- **Quản lý state**: `flutter_bloc` (Cubit hoặc Bloc) ở đa số project; một số project cũ (`Example/getx_*`, `ecommerce_clone_getx`, `getx_todo_list`) dùng GetX.
- **Logging**: các project mới có `lib/core/services/logging/` (abstraction `LoggingService` + bản cài đặt `AppLoggingService` dùng `logger`, cấu hình bằng `assets/config/log_config.json`) và facade tĩnh `AppLogger`. Logging được khởi tạo đầu tiên trong `initializeDependencies()`.
- **UI responsive**: `flutter_screenutil` với `ScreenUtilInit` ở gốc app (design size 390×844); nhiều app cũng chạy trên Windows desktop.

### Riêng blog_app (project gần nhất)

- Backend là **Supabase** (auth + DB + storage). Thông tin đăng nhập lấy từ file `.env` nạp bằng `flutter_dotenv` (key `SUPABASE_URL`, `SUPABASE_ANON_KEY`, đọc qua `core/secrets/app_secrets.dart`). `.env` được khai báo là asset của Flutter, nên thiếu nó thì app không build/khởi động được.
- Hỗ trợ offline: repository kiểm tra `ConnectionChecker` (`internet_connection_checker_plus`); blog được cache local trong một Hive box (`hive` v4 dev, chạy trên `isar_flutter_libs`) qua `BlogLocalDataSource`.
- Người dùng đang đăng nhập toàn app được giữ trong `AppUserService` (core/services/app_user); `AuthGate` quyết định trang khởi đầu.

Firebase là backend của `ecommerce_clone`, `education_app`, `brew_crew` và một số app khác (`firebase_auth`, `cloud_firestore`).

## Quy ước

- Commit message: `<Khoá học/Tác giả> <app> <chủ đề bài học>`, ví dụ `Ranwat blog app Flutter Local Storage | Hive`, `Flutter_Guys ecommerce Improve log`, `dbestech ecomly server checkout`. Mỗi bài học/bước một commit.
- Project được tạo với mặc định của `flutter create` (`analysis_options.yaml` = `flutter_lints`, tên package = tên thư mục), import dùng `package:<app_name>/...`.
- Tài liệu Markdown chung của repo (`README`, `CLAUDE`, mọi file trong `docs/`) có hai ngôn ngữ: `X.md` là tiếng Anh, `X_vi.md` là tiếng Việt, mỗi file có dòng chuyển ngôn ngữ dưới tiêu đề. Sửa bản nào thì phải sửa bản kia trong cùng commit. README trong từng project (do `flutter create` hoặc tác giả khoá học tạo) không dịch.
