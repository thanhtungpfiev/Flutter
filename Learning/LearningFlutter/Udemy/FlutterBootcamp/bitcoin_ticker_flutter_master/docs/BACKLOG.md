# Backlog — bitcoin_ticker

Làm từ trên xuống, mỗi mục một commit. Quy tắc làm việc ở [CLAUDE.md](../CLAUDE.md), yêu cầu ở [REQUIREMENTS.md](REQUIREMENTS.md). Mã trong ngoặc là mục tương ứng của [AUDIT_REPORT.md](AUDIT_REPORT.md).

Cột **Loại** quyết định model: `cơ học` → model nhỏ, `cài đặt` → model trung, `thiết kế` → model lớn.

## Giai đoạn 1 — Đóng audit và dựng cổng chất lượng

- [x] **B01 — Ghim phiên bản Flutter** (8.2) · cơ học
  - `.fvmrc` ghi phiên bản cụ thể mà `fvm flutter --version` đang báo, thay cho `stable`.
  - Xong khi: `fvm flutter --version` vẫn báo đúng phiên bản đó; `fvm flutter test` xanh.

- [x] **B02 — Bỏ `cupertino_icons`** (8.1) · cơ học
  - Xoá khỏi `pubspec.yaml`, chạy `fvm flutter pub get`.
  - Xong khi: không còn tham chiếu nào trong `lib/` và `pubspec.yaml`; analyze không thêm thông báo; test xanh.

- [x] **B03 — Hết cảnh báo deprecated của `material.dart`** (3.2) · cài đặt
  - `fvm flutter analyze` đang báo 3 `info` `deprecated_member_use` cho `package:flutter/material.dart`. Làm theo đúng hướng dẫn trong thông báo của analyzer và tài liệu Flutter của phiên bản đã ghim.
  - Xong khi: `fvm flutter analyze` báo `No issues found`; test xanh; ARCHITECTURE.md cập nhật nếu có dependency mới.
  - Nếu package thay thế không tải được qua proxy: dừng và báo, không tắt lint.

- [x] **B04 — Siết lint** (3.2) · cài đặt
  - `analysis_options.yaml`: bật `strict-casts`, `strict-inference`, `strict-raw-types`; thêm rule `prefer_single_quotes`, `always_declare_return_types`, `prefer_final_locals`, `directives_ordering`, `avoid_dynamic_calls`, `unawaited_futures`. **Không** bật `require_trailing_commas`.
  - Sửa code cho hết thông báo, không dùng `// ignore`. Không đổi hành vi.
  - Xong khi: analyze `No issues found`; format không đổi file nào; test xanh.

- [x] **B05 — Test cho `CryptoCard` và mapper** (7.1) · cài đặt
  - Widget test `CryptoCard`: hiện đúng chuỗi `1 <coin> = <giá>`. Unit test `coin_rate_mapper.dart`: `toEntity()` giữ nguyên mọi trường.
  - Xong khi: hai file test mới nằm đúng vị trí mirror `lib/`; test xanh; ARCHITECTURE.md mục 9 cập nhật.

- [x] **B06 — Cổng chất lượng `tool/check.sh`** · cài đặt
  - Script chạy lần lượt và dừng ở bước đầu tiên hỏng: `fvm dart format --set-exit-if-changed .` → `fvm flutter analyze --fatal-infos` → `fvm flutter test --coverage` → kiểm tra độ phủ.
  - Script phải chạy được trong Git Bash: tự tìm `fvm` hoặc `fvm.bat`.
  - Kiểm tra độ phủ bằng `tool/check_coverage.dart` (Dart thuần, không thêm package): đọc `coverage/lcov.info`, tính độ phủ dòng của mọi file `.dart` dưới `lib/features/*/domain/` và `lib/features/*/data/`; file không có trong `lcov.info` tính là 0%; thoát mã khác 0 nếu dưới 90%, in tỉ lệ và các file kéo điểm xuống.
  - Xong khi: `bash tool/check.sh` xanh trên cây hiện tại; thử hạ tạm ngưỡng/đổi một test để chắc script đỏ đúng lúc (rồi hoàn lại); CLAUDE.md bỏ dòng "Trước khi có `tool/check.sh`".

- [x] **B07 — Viết lại README và đóng audit** (9.1, 3.1, 1.3, 4.3) · cơ học
  - README.md mới, tiếng Việt, ngắn: app làm gì, cách chạy, API dùng, cách chạy cổng chất lượng, bảng link tới các tài liệu, quy ước (trỏ sang CLAUDE.md, không chép lại).
  - AUDIT_REPORT.md: đánh dấu các mục đã sửa ở B01–B06; 1.3 và 4.3 chuyển `Won't fix` (1.3: giữ hằng số ở `domain` là chấp nhận được; 4.3: giữ `RON`, nếu CoinGecko ngừng hỗ trợ thì người dùng thấy `Unexpected response from CoinGecko`).
  - AUDIT_CHECKLIST.md: thêm quyết định giữ `RON` vào mục "Quyết định có chủ đích"; ngưỡng coverage ở 7.3 đổi thành 90% và trỏ tới `tool/check.sh`.
  - Xong khi: không còn mục `Issue` nào chưa có trạng thái cuối trong AUDIT_REPORT.md; `bash tool/check.sh` xanh.

## Giai đoạn 2 — Tính năng mới

Bắt đầu ở phiên mới sau khi giai đoạn 1 được duyệt. Mỗi mục cần một bản thiết kế ngắn (model lớn) trước khi giao cài đặt.

- [ ] **B08 — F6: Nhớ loại tiền đã chọn** · thiết kế + cài đặt
- [ ] **B09 — F7: Hiện giá đã lưu** · thiết kế + cài đặt
- [ ] **B10 — F8: Tự làm mới mỗi 60 giây** · thiết kế + cài đặt
- [ ] **B11 — Audit lại toàn bộ theo AUDIT_CHECKLIST.md** · thiết kế
- [ ] **B12 — Rút template cho các app khác vào `docs/` cấp repo (song ngữ)** · thiết kế

Tiêu chí chấp nhận của F6–F8 nằm ở REQUIREMENTS.md mục 2.
