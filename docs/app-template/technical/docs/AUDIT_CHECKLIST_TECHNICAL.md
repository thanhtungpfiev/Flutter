# Audit checklist, phần kỹ thuật — <app_name>

Mục 1–8 của bộ tiêu chí audit. Nguyên tắc, cách ghi kết quả, mức độ, quyết định có chủ đích và mục 9 nằm ở [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md). Mục nào app chưa có thứ để soát thì ghi `N/A`.

## 1. Kiến trúc & Clean Architecture

- [ ] **1.1** Hướng phụ thuộc đúng: `presentation → domain ← data`; `domain` không import `flutter`, `http`, model của `data`.
- [ ] **1.2** Mỗi layer chỉ giao tiếp qua abstraction (repository interface, data source interface).
- [ ] **1.3** Hằng số đặt trong `domain` có đúng là dữ liệu nghiệp vụ, hay là cấu hình hoặc giao diện?
- [ ] **1.4** Hai danh sách phải khớp nhau (hằng ở `domain`, bảng tra ở `data`) có cơ chế đảm bảo đồng bộ không (test, assert, hoặc gộp về một nguồn)?
- [ ] **1.5** Đối chiếu với `docs/flutter-clean-architecture-template.md` ở gốc repo: mapper bằng extension, `injection_container.dart` với `_init<Feature>()` mỗi feature, `fpdart` thay `dartz`.
- [ ] **1.6** Pattern đang dùng có đúng chỗ:
  - **Repository** — che nguồn dữ liệu, trả `Either<Failure, T>`.
  - **Use case** — một `call()` duy nhất.
  - **Mapper** — model ↔ entity, cô lập format bên ngoài khỏi domain.
  - **DI** — đúng lifetime (lazy singleton cho data và domain, factory cho Cubit); `sl()` chỉ gọi ở composition root.

## 2. Thiết kế (SOLID, ở mức vừa đủ)

- [ ] **2.1** **Single Responsibility**: data source hay widget nào đủ phức tạp để đáng tách không? Màn hình có ôm logic nghiệp vụ không?
- [ ] **2.2** **Dependency Inversion**: dependency inject qua constructor, không tự `new` bên trong.
- [ ] **2.3** **Điểm mở rộng** — chỉ ghi nhận, *không* đề xuất làm khi chưa có nhu cầu thật: thêm một lựa chọn mới phải sửa những file nào; đổi nhà cung cấp, thêm cache hay retry có làm được mà không sửa domain không?

## 3. Coding convention

- [ ] **3.1** Có quy ước được ghi rõ (CONVENTIONS, `analysis_options.yaml`).
- [ ] **3.2** Lint: đã bật trong `analysis_options.yaml` (ngoài `flutter_lints`: `strict-casts`, `strict-inference`, `strict-raw-types`, và các rule kèm theo). Không bật `require_trailing_commas`: xung đột với formatter "tall style" (Dart ≥ 3.7).
- [ ] **3.3** Format: pass `fvm dart format --set-exit-if-changed .` (dùng SDK của FVM; style phụ thuộc phiên bản Dart).
- [ ] **3.4** Đặt tên: file `snake_case`, class `PascalCase`, biến và hàm `camelCase`, private `_prefix`; hậu tố nhất quán (`*Model`, `*RepositoryImpl`, `*DataSource`, `*Cubit`, `*State`, `*Screen`).
- [ ] **3.5** Import: dùng `package:<app_name>/...`, không trộn import tương đối.
- [ ] **3.6** Cấu trúc thư mục test mirror `lib/`.
- [ ] **3.7** Comment chỉ giải thích *tại sao*, không lặp lại *cái gì*.

## 4. Xử lý lỗi

- [ ] **4.1** Mỗi loại exception được map đúng sang `Failure`.
- [ ] **4.2** Dữ liệu ngoài không đúng format (thiếu khoá, sai kiểu, body không đọc được) được xử lý thế nào?
- [ ] **4.3** Lựa chọn của người dùng mà dịch vụ ngoài không hỗ trợ: dịch vụ trả gì, app hiển thị gì? Gọi thử endpoint thật, không suy ra từ tài liệu.
- [ ] **4.4** Message hiển thị thân thiện; không lộ `e.toString()` hay status code giả lên UI.
- [ ] **4.5** Giới hạn lượt gọi (429) và timeout: thông báo đủ chưa, có cần retry hay backoff không?
- [ ] **4.6** Lưu trữ cục bộ: file vắng, hỏng hoặc sai kiểu thì coi như chưa lưu; đọc ghi lỗi không chặn việc chính và không lộ lên UI; các lượt đọc ghi chồng nhau không làm mất dữ liệu.

## 5. State management (Cubit)

- [ ] **5.1** Đủ state cho mọi giai đoạn (ban đầu, đang tải, xong, lỗi); state bất biến, `Equatable`.
- [ ] **5.2** Response lỗi thời: đã chặn chưa, kể cả đổi A → B → A nhanh?
- [ ] **5.3** Không `emit` sau khi Cubit đã `close`.
- [ ] **5.4** Tác vụ định kỳ và subscription bị huỷ khi Cubit `close` và không được tạo lại sau đó; không có request thứ hai khi một request đang chạy.

## 6. UI/UX (`presentation/pages`, `presentation/widgets`)

- [ ] **6.1** Hiển thị loading, lỗi kèm cách thử lại.
- [ ] **6.2** Bố cục ổn khi đổi kích thước cửa sổ, hẹp và rộng (chỉ Windows desktop).
- [ ] **6.3** Format số, ngày giờ theo locale và múi giờ.
- [ ] **6.4** `const` đúng chỗ, tránh rebuild thừa (`buildWhen`, `BlocSelector`) — chỉ khi đo được rebuild thừa.
- [ ] **6.5** Accessibility: semantics, bàn phím, text scale lớn không vỡ bố cục.

## 7. Testing

- [ ] **7.1** Mỗi layer có test: data source, model, mapper, repository, use case, Cubit, widget.
- [ ] **7.2** Case biên: lỗi mạng, timeout, dữ liệu thiếu hoặc sai, dữ liệu đã lưu hỏng.
- [ ] **7.3** Coverage: `bash tool/check.sh` xanh; đọc số của hai báo cáo, ngưỡng 90% (unit + widget) và 70% (integration) cho `domain` + `data`.
- [ ] **7.4** Fixture khớp response thật.

## 8. Dependencies & bảo mật

- [ ] **8.1** `fvm flutter pub outdated`: package lỗi thời; có package nào không dùng?
- [ ] **8.2** Ràng buộc `environment.sdk` trong `pubspec.yaml` khớp phiên bản ở `.fvmrc`.
- [ ] **8.3** Không có secret hay API key trong code; nếu dùng key thì qua `.env` hoặc `--dart-define`.
- [ ] **8.4** Quyền và giới hạn theo nền tảng phát hành (`N/A` nếu chỉ Windows desktop): `dart:io` chặn build Web, Android cần quyền `INTERNET`, macOS cần network entitlement.

---

## Lệnh hỗ trợ audit

Chạy trong thư mục app:

```bash
bash tool/check.sh                # format + analyze + test + coverage
fvm flutter pub get
fvm flutter pub outdated
```
