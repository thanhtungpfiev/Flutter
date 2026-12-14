# Kế hoạch áp dụng Clean Architecture template

> [English](clean-architecture-migration-plan.md) · Tiếng Việt

> Template: [flutter-clean-architecture-template_vi.md](flutter-clean-architecture-template_vi.md)
> Lập ngày: 2026-12-03 · Chấm độ lệch: 2026-12-10 · Trạng thái: **đang làm** (1/20)

## Quyết định

- [x] **App GetX** (#5, #10–14, #17, #20): giữ GetX ở presentation (domain/data theo template), hay chuyển hẳn sang Cubit?
  - **Chốt 2026-12-11: chuyển hẳn sang Cubit, trừ #20.** Template để tham chiếu thì mọi app phải cùng một kiểu presentation; GetX còn kéo theo DI riêng (`Get.put`) và điều hướng riêng, sẽ chia DI làm hai giữa `get_it` và GetX. #20 cố ý giữ GetX ở presentation: nó là bản GetX của #19, nên cặp này chung domain/data và chỉ khác presentation, thành ví dụ sống cho dependency rule. Chuyển nó sang Cubit thì chỉ ra một bản sao của #19.
- [x] **App đang học dở** (`blog_app`, `education_app`, `ecommerce_clone`): refactor ngay, hay học hết khoá rồi mới refactor? (refactor sớm → code lệch video)
  - **Chốt 2026-12-11: refactor ngay.** Từ giờ video khoá học chỉ là tài liệu tham khảo về tính năng và tư tưởng code; kiến trúc luôn theo template. Chấp nhận code lệch video.

## Danh sách — dễ → khó

Số dòng = số dòng Dart trong `lib/`. Thứ tự là ước lượng, chưa đọc kỹ từng app.

**Độ lệch** = số tiêu chí template đã khớp (trên 11) · hạng từ lệch ít nhất (1) đến lệch nhiều nhất (11); `—` = chưa có kiến trúc. Cách chấm ở mục [Độ lệch so với template](#độ-lệch-so-với-template).

### Mức 1 — Đã có Clean Architecture, chỉ cần chỉnh theo template

| # | Xong | App | Dòng | Độ lệch | Việc cần làm |
|---|---|---|---|---|---|
| 1 | [ ] | `FlutterGuys/weather_clean_architecture_tdd` | 595 | ~5.5/11 · hạng 3 | dartz → fpdart, mockito → mocktail, Failure + Equatable, thêm interface `UseCase`, tách Model khỏi Entity. Có 7 test làm lưới an toàn |
| 2 | [ ] | `FlutterGuys/movie_app` | 679 | ~5/11 · hạng 4 | Như trên, thêm nội dung cho `Failure` (đang rỗng). Có 6 test |
| 3 | [ ] | `FlutterGuys/clean_architecture_v2` | 932 | ~4/11 · hạng 7 | **Layer-first** (`lib/src/{data,domain,presentation}`), không có UseCase, không có `Either`, cubit import `dio` |
| 4 | [ ] | `FlutterGuys/netflix` | 1170 | ~2.5/11 · hạng 8 | Domain import Model của data, UseCase gọi `sl<>()` bên trong, 18 chỗ `Future<Either>` không ghi kiểu |
| 5 | [ ] | `FlutterGuys/clean_architecture` | 1383 | ~4.5/11 · hạng 6 | `DataState` tự viết → `Either`, state đang import `dio`, gộp GetX + Bloc về Bloc |
| 6 | [ ] | `RivaanRanawat/blog_app` | 2955 | ~6.5/11 · hạng 2 | UseCase bỏ `dynamic`/`params!`, Failure nhiều loại + Equatable, thêm typedef `ResultFuture`, viết test |

### Mức 2 — App nhỏ có gọi API, dựng kiến trúc từ đầu

| # | Xong | App | Dòng | Độ lệch | Ghi chú |
|---|---|---|---|---|---|
| 7 | [x] | `Udemy/.../bitcoin_ticker_flutter_master` | 211 | — | http, 1 màn hình. **Nên làm đầu tiên** để luyện từ con số 0 |
| 8 | [ ] | `NetNinja/world_time` | 251 | — | http |
| 9 | [ ] | `Udemy/.../clima_flutter_master` | 472 | — | http + geolocator (2 nguồn dữ liệu) |
| 10 | [ ] | `Example/getx_joke` | 442 | — | dio, GetX |
| 11 | [ ] | `dbestech/flutter_payment_app` | 964 | — | http, GetX |

### Mức 3 — Cỡ vừa, có lưu trữ local

| # | Xong | App | Dòng | Độ lệch | Ghi chú |
|---|---|---|---|---|---|
| 12 | [ ] | `Example/getx_clean_default` | 1345 | ~5/11 · hạng 5 | Đã có domain, GetX + sqflite. Thiếu `Either`, Failure, `Model extends Entity` |
| 13 | [ ] | `FullstackSchool/getx_todo_list` | 1413 | — | GetX, lưu local |
| 14 | [ ] | `dbestech/flutter_to_do_app` | 1646 | — | GetX + sqflite + shared_preferences |

### Mức 4 — Lớn, dùng Firebase

| # | Xong | App | Dòng | Độ lệch | Ghi chú |
|---|---|---|---|---|---|
| 15 | [ ] | `FlutterGuys/spotify_clone` | 2715 | ~2.5/11 · hạng 9 | Entity import Firestore, domain import data, 42 chỗ `Either` không ghi kiểu |
| 16 | [ ] | `dbestech/education_app` | 4012 | ~8/11 · hạng 1 | Tách Model khỏi Entity, sửa UI đang ép kiểu sang Model và gọi Firebase (5 file), bỏ `dynamic userData` |
| 17 | [ ] | `dbestech/flutter_study_app` | 2742 | — | GetX + Firebase, chưa có kiến trúc |
| 18 | [ ] | `dbestech/ulearning_flutter_bloc_app` | 3720 | — | Bloc + Firebase + dio, chưa có domain |
| 19 | [ ] | `FlutterGuys/ecommerce_clone` | 8374 | ~2.5/11 · hạng 10 | 8/31 file domain import data/Firestore, 108 chỗ `Either` không ghi kiểu, 21 chỗ `dynamic`/`params!`, layer-first → feature-first |
| 20 | [ ] | `FlutterGuys/ecommerce_clone_getx` | 8141 | ~2/11 · hạng 11 | Bản GetX của #19 — làm sau #19. **Giữ GetX** ở presentation (xem mục Quyết định); domain/data phải khớp #19 |

## Độ lệch so với template

Chấm ngày 2026-12-10 bằng grep (bắt dấu hiệu như import sai chiều, `extends`, `dynamic`; không đánh giá logic bên trong). Mỗi tiêu chí: đạt = 1, đạt một phần = 0.5.

1. Feature-first (`lib/features/<f>/` hoặc `lib/src/<f>/`)
2. Domain thuần Dart: không import `data/`, `presentation/`, Flutter, Firebase, dio…
3. Presentation không import `data/` hay thư viện hạ tầng
4. Repository trả `Either` có ghi kiểu (không `Future<Either>` trơn)
5. Typedef `ResultFuture` / `ResultVoid`
6. Interface `UseCase<T, Params>` với Params bắt buộc, có kiểu (không `dynamic`, không `params!`)
7. Failure nhiều loại + Equatable
8. Model tách khỏi Entity + extension mapper (không `Model extends Entity`)
9. Equatable / `sealed` cho Entity, Params, State
10. DI bằng `get_it`
11. Có test dùng mock

Xếp hạng (lệch ít → nhiều): `education_app` → `blog_app` → `weather_clean_architecture_tdd` → `movie_app` → `getx_clean_default` → `clean_architecture` → `clean_architecture_v2` → `netflix` → `spotify_clone` → `ecommerce_clone` → `ecommerce_clone_getx`.

Ghi chú nghiên cứu thêm:

- **Kiểm tra mạng khi đi qua proxy** (phát hiện ở #7, 2026-12-14): `internet_connection_checker_plus` báo "mất mạng" trên mạng công ty (các URL kiểm tra bị timeout hoặc bị chặn, và DNS bên ngoài chỉ phân giải được qua proxy). Vì vậy `bitcoin_ticker` bỏ bước kiểm tra trước bằng `ConnectionChecker`: data source chuyển `ClientException`/`SocketException`/`TimeoutException` thành `NetworkException`, repository đổi nó thành `NetworkFailure`. Nên cân nhắc làm tương tự cho các app http khác.
- _(bổ sung tại đây)_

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
