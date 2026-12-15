# Audit checklist — bitcoin_ticker

Bộ tiêu chí audit cho project `bitcoin_ticker` (1 feature `coin_rates`, Clean Architecture + Cubit + get_it, API CoinGecko, ~200 dòng code).

> Nguyên tắc chung: project nhỏ — mọi đề xuất (đặc biệt SOLID / design pattern) phải trả lời được câu hỏi *"có đáng không?"*. Tránh over-engineering.

## Phạm vi

- **Nền tảng mục tiêu**: Windows desktop (chỉ có thư mục `windows/`). Mục nào chỉ liên quan Android / iOS / macOS / Web → ghi `N/A`, trừ khi quyết định thêm nền tảng đó.
- **Không audit**: code sinh tự động (`windows/`, `build/`), quy trình git.

## Cách ghi kết quả

Kết quả ghi vào `AUDIT_REPORT.md` (cùng thư mục), mỗi mục một dòng:

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 4.2 | Issue | High | `coin_rate_remote_data_source.dart:63` | … |

- **Trạng thái**: `OK` / `Issue` / `N/A` / `Won't fix` (kèm lý do).
- **Mức độ**:
  - **High** — sai dữ liệu hiển thị, crash, lỗi không thể phục hồi, lộ secret.
  - **Medium** — UX kém (thông báo lỗi khó hiểu, thiếu retry), khó bảo trì, thiếu test cho nhánh lỗi.
  - **Low** — style, đặt tên, lint, tài liệu.
- **Thứ tự sửa**: High → Medium → Low; trong cùng mức, ưu tiên mục đã có test bảo vệ hoặc dễ viết test trước.

## Quyết định có chủ đích (không báo là lỗi)

- **Không dùng `ConnectionChecker`**: `internet_connection_checker_plus` báo "offline" sai sau proxy công ty. Data source tự map `ClientException` / `SocketException` / `TimeoutException` → `NetworkException` → `NetworkFailure`. Xem `docs/clean-architecture-migration-plan.md` (mục "Connectivity check behind a proxy").
- **Timeout 30s**: request đầu tiên qua proxy công ty có thể > 10s.
- **Một request cho mọi coin** (`/simple/price?ids=...`): để nằm trong rate limit của gói free.
- **Không có logging service**: app một màn hình, chưa cần `LoggingService` / `AppLogger`.

## Known issues (đã phát hiện trước khi audit)

Xác nhận lại khi audit, rồi chuyển vào report:

- `json[coinIds[i]] as DataMap` — API thiếu key → `TypeError` rơi vào `catch (e)` chung, bị gắn `statusCode: '500'` giả và lộ `e.toString()` lên UI.
- `cryptoList` (domain) và `coinGeckoIds` (data source) là hai danh sách tách rời, không có gì đảm bảo đồng bộ. Coin thiếu id → `_coinIdOf` ném `ServerException`, trong khi đây là lỗi cấu hình chứ không phải lỗi server.
- Chưa có widget test cho `PriceScreen`, `CryptoCard`; chưa có test cho `coin_rate_mapper.dart`.

---

## 1. Kiến trúc & Clean Architecture

- [ ] Hướng phụ thuộc đúng: `presentation → domain ← data`; `domain` không import `flutter`, `http`, model của `data`.
- [ ] Mỗi layer chỉ giao tiếp qua abstraction (repository interface, data source interface).
- [ ] `domain/constants/coin_constants.dart` có đúng là dữ liệu nghiệp vụ hay là config/UI?
- [ ] Danh sách coin ở `domain` và map id ở data source có cơ chế đảm bảo đồng bộ không (test, assert, hoặc gộp về một nguồn)?
- [ ] Đối chiếu với `docs/flutter-clean-architecture-template.md` của repo: mapper bằng extension, `injection_container.dart` với `_initXxx()` mỗi feature, `fpdart` thay `dartz`.
- [ ] Pattern đang dùng có đúng chỗ:
  - **Repository** — che nguồn dữ liệu, trả `Either<Failure, T>`.
  - **Use case** — `UseCase<Type, Params>` với một `call()` duy nhất.
  - **Mapper** — model ↔ entity, cô lập format API khỏi domain.
  - **DI** — đúng lifetime (lazy singleton cho data/domain, factory cho Cubit); `sl()` chỉ gọi ở composition root (`injection_container.dart`, `main.dart`).

## 2. Thiết kế (SOLID, ở mức vừa đủ)

- [ ] **Single Responsibility**: data source đang build URL + map coin id + parse JSON + map lỗi — có class nào đủ phức tạp để đáng tách không? `PriceScreen` có ôm logic nghiệp vụ không?
- [ ] **Dependency Inversion**: dependency inject qua constructor (`http.Client`, timeout), không tự `new` bên trong.
- [ ] **Điểm mở rộng** — chỉ ghi nhận, *không* đề xuất làm khi chưa có nhu cầu thật:
  - Thêm coin / currency mới phải sửa những file nào?
  - Đổi nhà cung cấp giá (Strategy), thêm cache / retry (Decorator) có làm được mà không sửa domain không?

## 3. Coding convention

- [ ] Có quy ước được ghi rõ (README hoặc `analysis_options.yaml`).
- [ ] Lint: hiện chỉ dùng `flutter_lints` — cân nhắc bật thêm:
  - `analyzer.language`: `strict-casts`, `strict-inference`, `strict-raw-types`.
  - Rules: `prefer_single_quotes`, `always_declare_return_types`, `prefer_final_locals`, `directives_ordering`, `avoid_dynamic_calls`, `unawaited_futures`.
  - **Không** bật `require_trailing_commas`: xung đột với formatter "tall style" (Dart ≥ 3.7), formatter tự quản lý dấu phẩy cuối.
- [ ] Format: pass `fvm dart format --set-exit-if-changed .` (dùng SDK của FVM — style format phụ thuộc phiên bản Dart).
- [ ] Đặt tên: file `snake_case`, class `PascalCase`, biến/hàm `camelCase`, private `_prefix`; hậu tố nhất quán (`*Model`, `*RepositoryImpl`, `*RemoteDataSource`, `*Cubit`, `*State`, `*Screen`).
- [ ] Import: dùng `package:bitcoin_ticker/...`, không trộn import tương đối.
- [ ] Cấu trúc thư mục test mirror `lib/`.
- [ ] Comment chỉ giải thích *tại sao*, không lặp lại *cái gì*.

## 4. Xử lý lỗi

- [ ] Mỗi loại exception được map đúng sang `Failure` (`ServerException` → `ServerFailure`, `NetworkException` → `NetworkFailure`).
- [ ] JSON không đúng format (thiếu key coin, thiếu key currency, giá trị không phải số) được xử lý thế nào?
- [ ] Currency không được CoinGecko hỗ trợ → response trả gì, app hiển thị gì?
- [ ] Message hiển thị cho user thân thiện; không lộ `e.toString()` hay status code giả lên UI.
- [ ] HTTP 429 — thông báo đủ chưa, có cần retry/backoff không?

## 5. State management (Cubit)

- [ ] Đủ state: initial / loading / success / failure; state sealed + immutable + `Equatable`.
- [ ] Response lỗi thời: đã chặn bằng so sánh `state.currency` — còn lọt trường hợp đổi A → B → A nhanh (hai request A đều được nhận)? Có đáng xử lý không?
- [ ] Không `emit` sau khi Cubit đã `close`.

## 6. UI/UX (`presentation/pages`, `presentation/widgets`)

- [ ] Hiển thị loading, lỗi kèm nút retry, refresh thủ công.
- [ ] Layout ổn khi resize cửa sổ Windows (hẹp / rộng).
- [ ] Format số theo locale và ký hiệu tiền tệ.
- [ ] `const` đúng chỗ, tránh rebuild thừa (`buildWhen`, `BlocSelector`) — chỉ khi đo được rebuild thừa.
- [ ] Accessibility: semantics, text scale lớn không vỡ layout.

## 7. Testing

- [ ] Mỗi layer có test: data source, model, mapper, repository, use case, cubit, widget (`PriceScreen`, `CryptoCard`).
- [ ] Case biên: 429, timeout, mất mạng, JSON thiếu key, coin không hỗ trợ, currency không hỗ trợ.
- [ ] Coverage: `fvm flutter test --coverage` tạo `coverage/lcov.info`; Windows không có sẵn `genhtml`, nên đọc bằng extension VS Code (vd. Coverage Gutters) hoặc tự tính tỉ lệ từ `lcov.info`. Mục tiêu: ≥ 80% cho `domain` + `data`.
- [ ] Fixture khớp response thật của CoinGecko.

## 8. Dependencies & bảo mật

- [ ] `fvm flutter pub outdated` — package lỗi thời; `cupertino_icons` có thực sự dùng?
- [ ] `sdk: ^3.10.0` khớp với version trong `.fvmrc`.
- [ ] Không có secret/API key trong code; nếu dùng key thì qua `.env` / `--dart-define`.
- [ ] (`N/A` nếu chỉ Windows) `dart:io` (`SocketException`) chặn build Web; Android cần quyền `INTERNET`, macOS cần network entitlement.

## 9. Tài liệu

- [ ] README: cách chạy, API dùng, kiến trúc, cách chạy test, coding convention, các quyết định có chủ đích ở trên.

---

## Lệnh hỗ trợ audit

Chạy trong thư mục project:

```bash
fvm flutter pub get
fvm flutter analyze
fvm dart format --set-exit-if-changed .
fvm flutter test --coverage
fvm flutter pub outdated
```
