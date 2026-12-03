# Kế hoạch áp dụng Clean Architecture template

> Template: [flutter-clean-architecture-template.md](flutter-clean-architecture-template.md)
> Lập ngày: 2026-12-03 · Trạng thái: **chưa bắt đầu**

## Quyết định còn treo

- [ ] **App GetX** (#5, #10–14, #17, #20): giữ GetX ở presentation (domain/data theo template), hay chuyển hẳn sang Cubit?
- [ ] **App đang học dở** (`blog_app`, `education_app`, `ecommerce_clone`): refactor ngay, hay học hết khoá rồi mới refactor? (refactor sớm → code lệch video)

## Danh sách — dễ → khó

Số dòng = số dòng Dart trong `lib/`. Thứ tự là ước lượng, chưa đọc kỹ từng app.

### Mức 1 — Đã có Clean Architecture, chỉ cần chỉnh theo template

| # | Xong | App | Dòng | Việc cần làm |
|---|---|---|---|---|
| 1 | [ ] | `FlutterGuys/weather_clean_architecture_tdd` | 595 | dartz → fpdart, mockito → mocktail, sealed Failure, chuyển sang feature-first. Có 7 test làm lưới an toàn |
| 2 | [ ] | `FlutterGuys/movie_app` | 679 | Như trên, thêm nội dung cho `Failure` (đang rỗng). Có 6 test |
| 3 | [ ] | `FlutterGuys/clean_architecture_v2` | 932 | Đã feature-first, chỉ thiếu `Either` |
| 4 | [ ] | `FlutterGuys/netflix` | 1170 | Đã có Either, chuẩn hoá kiểu và cấu trúc |
| 5 | [ ] | `FlutterGuys/clean_architecture` | 1383 | Đang dùng cả GetX lẫn Bloc → gộp về Bloc |
| 6 | [ ] | `RivaanRanawat/blog_app` | 2955 | Gần đúng template, chủ yếu sửa UseCase và Failure |

### Mức 2 — App nhỏ có gọi API, dựng kiến trúc từ đầu

| # | Xong | App | Dòng | Ghi chú |
|---|---|---|---|---|
| 7 | [ ] | `Udemy/.../bitcoin_ticker_flutter_master` | 211 | http, 1 màn hình. **Nên làm đầu tiên** để luyện từ con số 0 |
| 8 | [ ] | `NetNinja/world_time` | 251 | http |
| 9 | [ ] | `Udemy/.../clima_flutter_master` | 472 | http + geolocator (2 nguồn dữ liệu) |
| 10 | [ ] | `Example/getx_joke` | 442 | dio, GetX |
| 11 | [ ] | `dbestech/flutter_payment_app` | 964 | http, GetX |

### Mức 3 — Cỡ vừa, có lưu trữ local

| # | Xong | App | Dòng | Ghi chú |
|---|---|---|---|---|
| 12 | [ ] | `Example/getx_clean_default` | 1345 | Đã có domain, GetX + sqflite |
| 13 | [ ] | `FullstackSchool/getx_todo_list` | 1413 | GetX, lưu local |
| 14 | [ ] | `dbestech/flutter_to_do_app` | 1646 | GetX + sqflite + shared_preferences |

### Mức 4 — Lớn, dùng Firebase

| # | Xong | App | Dòng | Ghi chú |
|---|---|---|---|---|
| 15 | [ ] | `FlutterGuys/spotify_clone` | 2715 | Đã có Either ở 15 file, sửa kiểu và cấu trúc |
| 16 | [ ] | `dbestech/education_app` | 4012 | Tách Model khỏi Entity, sửa UI đang ép kiểu sang Model |
| 17 | [ ] | `dbestech/flutter_study_app` | 2742 | GetX + Firebase, chưa có kiến trúc |
| 18 | [ ] | `dbestech/ulearning_flutter_bloc_app` | 3720 | Bloc + Firebase + dio, chưa có domain |
| 19 | [ ] | `FlutterGuys/ecommerce_clone` | 8374 | 35 file dùng `Either` không ghi kiểu, layer-first → feature-first |
| 20 | [ ] | `FlutterGuys/ecommerce_clone_getx` | 8141 | Bản GetX của #19 — làm sau #19 |

## Không áp dụng (21 app)

- **Udemy, chỉ có UI:** `i_am_rich` · `i_am_poor` · `xylophone` · `magic_8_ball` · `dicee` · `mi_card` · `destini` · `quizzler` · `bmi_calculator`
- **NetNinja:** `quotes` · `ninja_id` · `brew_crew` (khai báo Firebase nhưng `lib/` mới 115 dòng)
- **Khác:** `twitter_clone` · `metatube` · `travo_app` · `sensor_demo` · `flutter_contest` · `flutter_video_player_app` · `getx_pattern_default` · `test_firebase_analytics`
- **Không phải app Flutter:** `LearningDart/*`
- **Không đụng tới:** `GoogleCodeLabs/samples` (code mẫu của Google), `dbestech/resources` (bản copy code tác giả)

## Quy trình cho mỗi app

1. `fvm flutter analyze` + `fvm flutter test` trước khi sửa (ghi lại kết quả gốc)
2. Sửa theo checklist mục 9 của template
3. Chạy lại analyze + test, chạy app thử một lần
4. Commit: `<Course/Author> <app> Refactor to clean architecture template`
5. Đánh dấu `[x]` ở cột **Xong**
