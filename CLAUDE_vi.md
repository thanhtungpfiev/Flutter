# CLAUDE.md

> [English](CLAUDE.md) · Tiếng Việt

File này hướng dẫn Claude Code (claude.ai/code) khi làm việc với code trong repo này. Claude Code chỉ tự nạp bản tiếng Anh `CLAUDE.md`; bản này để người đọc.

## Repo này là gì

Một monorepo học tập cá nhân: nhiều project Flutter/Dart **độc lập**, mỗi project theo một khoá học hoặc tutorial. Không có workspace gốc, không có package dùng chung, không có CI. Mọi việc luôn chỉ nằm trong một thư mục project.

Bố cục: `Learning/<LearningFlutter|LearningDart>/<Khoá học hoặc tác giả>/<project>/`. Các thư mục khoá học gồm `FlutterGuys`, `dbestech`, `RivaanRanawat`, `NetNinja`, `200Lab`, `FullstackSchool`, `Spellthorn`, `Udemy/...`, `GoogleCodeLabs`, `Example`. Có một project không phải Flutter: `Learning/LearningFlutter/dbestech/dbestech_ecomly/dbestech_ecomly_server` (backend Node/Express + MongoDB cho app ecomly).

`dbestech/resources/education_app_code_along-*` là bản copy code mẫu của tác giả khoá học — đọc để so sánh, không sửa.

Tài liệu chung của repo nằm trong `docs/`: `flutter-clean-architecture-template.md` (kiến trúc đích cho mọi app) và `clean-architecture-migration-plan.md` (danh sách app cần refactor theo thứ tự, kèm điểm độ lệch), và `app-template/` (bộ tài liệu quy trình và cấu hình Claude Code để chép vào app mới; bắt đầu từ `README_vi.md` của nó).

## Lệnh

`flutter` **không** có trong PATH ở môi trường này; Flutter được quản lý bằng FVM (`fvm` có trong PATH, SDK mặc định 3.27.4). Mỗi project khai báo ràng buộc Dart SDK khác nhau trong `pubspec.yaml` (ví dụ `blog_app` cần `sdk: ^3.10.0`, mới hơn bản mặc định của FVM), nên kiểm tra ràng buộc trước khi chạy và chọn phiên bản phù hợp bằng `fvm use <version>` / `fvm flutter ...` khi cần. Không project nào commit `.fvmrc`.

Chạy mọi lệnh từ bên trong thư mục project.

Node server (`dbestech_ecomly_server`): `npm install` rồi `npm start` (nodemon `app.js`). Cần file `.env` dựa trên `.env.example`; xem `setup-local-mongodb.md` để cài MongoDB local. Không có test.

Test: đa số project chỉ có `widget_test.dart` mặc định. Bộ test thật có ở `FlutterGuys/weather_clean_architecture_tdd` (mockito + bloc_test, test mô phỏng theo các layer của `lib/`) và `FlutterGuys/movie_app`.

## Quy ước

- Commit message: `<Khoá học/Tác giả> <app> <chủ đề bài học>`, ví dụ `Ranwat blog app Flutter Local Storage | Hive`, `Flutter_Guys ecommerce Improve log`, `dbestech ecomly server checkout`. Mỗi bài học/bước một commit.
- Tài liệu Markdown chung của repo (`README`, `CLAUDE`, mọi file trong `docs/`) có hai ngôn ngữ: `X.md` là tiếng Anh, `X_vi.md` là tiếng Việt, mỗi file có dòng chuyển ngôn ngữ dưới tiêu đề. Sửa bản nào thì phải sửa bản kia trong cùng commit. README trong từng project (do `flutter create` hoặc tác giả khoá học tạo) không dịch. Ngoại lệ: trong `docs/app-template/` chỉ file hướng dẫn (`README.md`, `README_vi.md`) có hai bản; các file để chép chỉ có tiếng Việt.
