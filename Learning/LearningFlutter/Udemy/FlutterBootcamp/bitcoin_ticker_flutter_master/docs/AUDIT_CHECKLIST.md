# Audit checklist — bitcoin_ticker

Bộ tiêu chí audit cho project `bitcoin_ticker` (2 feature `coin_rates`, `settings`, Clean Architecture + Cubit + get_it, API CoinGecko, ~1.200 dòng code trong `lib/`).

> Nguyên tắc chung: project nhỏ — mọi đề xuất (đặc biệt SOLID / design pattern) phải trả lời được câu hỏi *"có đáng không?"*. Tránh over-engineering.

## Phạm vi

- **Nền tảng mục tiêu**: Windows desktop (chỉ có thư mục `windows/`). Mục nào chỉ liên quan Android / iOS / macOS / Web → ghi `N/A`, trừ khi quyết định thêm nền tảng đó.
- **Không audit**: code sinh tự động (`windows/`, `build/`), quy trình git.

## Cách ghi kết quả

Kết quả ghi vào `AUDIT_REPORT.md` (cùng thư mục), mỗi mục của checklist đúng một dòng, dùng đúng mã mục (`4.2`, …). Phát hiện không thuộc mục nào thì ghép vào mục gần nhất, không tự thêm mã mới.

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 4.2 | Issue | High | `coin_rate_remote_data_source.dart:63` | … |

- **Trạng thái**: `OK` / `Issue` / `N/A` / `Won't fix` (kèm lý do).
- **Mức độ**:
  - **High** — sai dữ liệu hiển thị, crash, lỗi không thể phục hồi, lộ secret.
  - **Medium** — UX kém (thông báo lỗi khó hiểu, thiếu retry), khó bảo trì, thiếu test cho nhánh lỗi.
  - **Low** — style, đặt tên, lint, tài liệu.
- **Thứ tự sửa**: High → Medium → Low; trong cùng mức, ưu tiên mục đã có test bảo vệ hoặc dễ viết test trước. Mỗi bước sửa là một ý (một commit); không gộp các mục độc lập.
- **Bằng chứng**: kết luận về hành vi của API phải dựa trên response thật của đúng endpoint app gọi, không suy ra từ tài liệu hay endpoint khác. Tái hiện bằng response giả trong test chỉ chứng minh app xử lý ra sao *nếu* API trả như vậy.

## Quyết định có chủ đích (không báo là lỗi)

- **Không dùng `ConnectionChecker`**: `internet_connection_checker_plus` báo "offline" sai sau proxy công ty. Data source tự map `ClientException` / `SocketException` / `TimeoutException` → `NetworkException` → `NetworkFailure`. Với `http` ≥ 1.1 (pubspec `^1.7.0`; đã kiểm ở 1.7.0), `IOClient` gói `SocketException` thành một `ClientException`, nên lỗi mạng thật đi qua nhánh `ClientException`; nhánh `SocketException` chỉ để phòng client khác ném nó trần, và có unit test riêng bằng `MockClient`. Xem `docs/clean-architecture-migration-plan.md` ở gốc repo (mục "Connectivity check behind a proxy").
- **Timeout 30s**: request đầu tiên qua proxy công ty có thể > 10s.
- **Một request cho mọi coin** (`/simple/price?ids=...`): để nằm trong rate limit của gói free.
- **Log do app tự viết** (`lib/core/logging/`, F15), không dùng package logging; `log()` không có gì để đợi và nuốt mọi lỗi của chính nó, nên các `catch (_)` trong đó là cố ý. Bước tạo file log gọi thẳng `dart:io` vì `package:file` bỏ qua `exclusive` (ARCHITECTURE mục 7).
- **Giữ `RON` dù không có trong `supported_vs_currencies`**: `/simple/price` vẫn trả giá cho RON, nên giữ. Nếu sau này endpoint ngừng trả, người dùng thấy `Unexpected response from CoinGecko` thay vì lỗi kỹ thuật (xem AUDIT_REPORT.md, 4.3).

## Known issues (đã phát hiện trước khi audit)

Xác nhận lại khi audit, rồi chuyển vào report:

- `json[coinIds[i]] as DataMap` — API thiếu key → `TypeError` rơi vào `catch (e)` chung, bị gắn `statusCode: '500'` giả và lộ `e.toString()` lên UI.
- `cryptoList` (domain) và `coinGeckoIds` (data source) là hai danh sách tách rời, không có gì đảm bảo đồng bộ. Coin thiếu id → `_coinIdOf` ném `ServerException`, trong khi đây là lỗi cấu hình chứ không phải lỗi server.
- Chưa có widget test cho `PriceScreen`, `CryptoCard`; chưa có test cho `coin_rate_mapper.dart`.

Cả ba đã được sửa, xem [AUDIT_REPORT.md](AUDIT_REPORT.md).

---

## 1. Kiến trúc & Clean Architecture

- [ ] **1.1** Hướng phụ thuộc đúng: `presentation → domain ← data`; `domain` không import `flutter`, `http`, model của `data`.
- [ ] **1.2** Mỗi layer chỉ giao tiếp qua abstraction (repository interface, data source interface).
- [ ] **1.3** `domain/constants/coin_constants.dart` có đúng là dữ liệu nghiệp vụ hay là config/UI?
- [ ] **1.4** Danh sách coin ở `domain` và map id ở data source có cơ chế đảm bảo đồng bộ không (test, assert, hoặc gộp về một nguồn)?
- [ ] **1.5** Đối chiếu với `docs/flutter-clean-architecture-template.md` ở gốc repo: mapper bằng extension, `injection_container.dart` với `_initXxx()` mỗi feature, `fpdart` thay `dartz`.
- [ ] **1.6** Pattern đang dùng có đúng chỗ:
  - **Repository** — che nguồn dữ liệu, trả `Either<Failure, T>`.
  - **Use case** — `UseCase<Type, Params>` với một `call()` duy nhất.
  - **Mapper** — model ↔ entity, cô lập format API khỏi domain.
  - **DI** — đúng lifetime (lazy singleton cho data/domain, factory cho Cubit); `sl()` chỉ gọi ở composition root (`injection_container.dart`, `main.dart`).

## 2. Thiết kế (SOLID, ở mức vừa đủ)

- [ ] **2.1** **Single Responsibility**: data source đang build URL + map coin id + parse JSON + map lỗi — có class nào đủ phức tạp để đáng tách không? `PriceScreen` có ôm logic nghiệp vụ không?
- [ ] **2.2** **Dependency Inversion**: dependency inject qua constructor (`http.Client`, timeout), không tự `new` bên trong.
- [ ] **2.3** **Điểm mở rộng** — chỉ ghi nhận, *không* đề xuất làm khi chưa có nhu cầu thật:
  - Thêm coin / currency mới phải sửa những file nào?
  - Đổi nhà cung cấp giá (Strategy), thêm cache / retry (Decorator) có làm được mà không sửa domain không?

## 3. Coding convention

- [ ] **3.1** Có quy ước được ghi rõ (README hoặc `analysis_options.yaml`).
- [ ] **3.2** Lint: đã bật trong `analysis_options.yaml`, ngoài `flutter_lints`:
  - `analyzer.language`: `strict-casts`, `strict-inference`, `strict-raw-types`.
  - Rules: `prefer_single_quotes`, `always_declare_return_types`, `prefer_final_locals`, `directives_ordering`, `avoid_dynamic_calls`, `unawaited_futures`.
  - **Không** bật `require_trailing_commas`: xung đột với formatter "tall style" (Dart ≥ 3.7), formatter tự quản lý dấu phẩy cuối.
- [ ] **3.3** Format: pass `fvm dart format --set-exit-if-changed .` (dùng SDK của FVM — style format phụ thuộc phiên bản Dart).
- [ ] **3.4** Đặt tên: file `snake_case`, class `PascalCase`, biến/hàm `camelCase`, private `_prefix`; hậu tố nhất quán (`*Model`, `*RepositoryImpl`, `*RemoteDataSource`, `*Cubit`, `*State`, `*Screen`).
- [ ] **3.5** Import: dùng `package:bitcoin_ticker/...`, không trộn import tương đối.
- [ ] **3.6** Cấu trúc thư mục test mirror `lib/`.
- [ ] **3.7** Comment chỉ giải thích *tại sao*, không lặp lại *cái gì*.

## 4. Xử lý lỗi

- [ ] **4.1** Mỗi loại exception được map đúng sang `Failure` (`ServerException` → `ServerFailure`, `NetworkException` → `NetworkFailure`).
- [ ] **4.2** JSON không đúng format (thiếu key coin, thiếu key currency, giá trị không phải số) được xử lý thế nào?
- [ ] **4.3** Currency không được CoinGecko hỗ trợ → response trả gì, app hiển thị gì? Gọi thử `/simple/price` với từng currency trong `currenciesList` — danh sách `supported_vs_currencies` có thể lệch với endpoint này.
- [ ] **4.4** Message hiển thị cho user thân thiện; không lộ `e.toString()` hay status code giả lên UI.
- [ ] **4.5** HTTP 429 — thông báo đủ chưa, có cần retry/backoff không?
- [ ] **4.6** Lưu trữ cục bộ (F6, F7): file vắng, hỏng hoặc sai kiểu thì coi như chưa lưu; đọc, ghi lỗi (IO) không chặn việc xem giá và không lộ lên UI; các lượt đọc, ghi chồng nhau chạy lần lượt và không làm mất khoá khác trong file.

## 5. State management (Cubit)

- [ ] **5.1** Đủ state: initial / loading / success / failure; state sealed + immutable + `Equatable`. Ngoại lệ: Cubit giữ vài giá trị đổi độc lập (`SettingsCubit`) dùng một class state (CONVENTIONS mục 2).
- [ ] **5.2** Response lỗi thời: đã chặn bằng so sánh `state.currency` — còn lọt trường hợp đổi A → B → A nhanh (hai request A đều được nhận)? Có đáng xử lý không?
- [ ] **5.3** Không `emit` sau khi Cubit đã `close`.
- [ ] **5.4** Tác vụ định kỳ (F8): timer bị huỷ khi Cubit `close` và không được tạo lại sau đó; không có request thứ hai khi một request đang chạy; đếm lại đúng lúc theo REQUIREMENTS; lần tự chạy bị lỗi thì im lặng.

## 6. UI/UX (`presentation/pages`, `presentation/widgets`)

- [ ] **6.1** Hiển thị loading, lỗi kèm nút retry, refresh thủ công.
- [ ] **6.2** Layout ổn khi resize cửa sổ Windows (hẹp / rộng).
- [ ] **6.3** Format số theo locale và ký hiệu tiền tệ.
- [ ] **6.4** `const` đúng chỗ, tránh rebuild thừa (`buildWhen`, `BlocSelector`) — chỉ khi đo được rebuild thừa.
- [ ] **6.5** Accessibility: semantics, text scale lớn không vỡ layout.

## 7. Testing

- [ ] **7.1** Mỗi layer có test: data source, model, mapper, repository, use case, cubit, widget (`PriceScreen`, `CryptoCard`).
- [ ] **7.2** Case biên: 429, timeout, mất mạng, JSON thiếu key, coin không hỗ trợ, currency không hỗ trợ.
- [ ] **7.3** Coverage: `bash tool/check.sh` chạy `tool/check_coverage.dart`, tự tính độ phủ dòng của `domain` + `data` từ `coverage/unit_widget.lcov.info` (unit + widget, dưới 90% thì thoát lỗi) và `coverage/integration.lcov.info` (integration, dưới 70% thì thoát lỗi). Mục tiêu: ≥ 90% cho `domain` + `data`.
- [ ] **7.4** Fixture khớp response thật của CoinGecko.

## 8. Dependencies & bảo mật

- [ ] **8.1** `fvm flutter pub outdated` — package lỗi thời; `cupertino_icons` có thực sự dùng?
- [ ] **8.2** `sdk: ^3.10.0` khớp với version trong `.fvmrc`.
- [ ] **8.3** Không có secret/API key trong code; nếu dùng key thì qua `.env` / `--dart-define`.
- [ ] **8.4** (`N/A` nếu chỉ Windows) `dart:io` (`SocketException`) chặn build Web; Android cần quyền `INTERNET`, macOS cần network entitlement.

## 9. Tài liệu

- [ ] **9.1** README: cách chạy, API dùng, kiến trúc, cách chạy test, coding convention, các quyết định có chủ đích ở trên. Trạng thái yêu cầu trong REQUIREMENTS.md mục 2 ("Có từ …" / "Chờ …") khớp bản đã phát hành gần nhất.

---

## Lệnh hỗ trợ audit

Chạy trong thư mục project:

```bash
bash tool/check.sh                # format + analyze + test + coverage
fvm flutter pub get
fvm flutter pub outdated
```
