# CLAUDE.md — bitcoin_ticker

App Windows một màn hình xem giá BTC/ETH/LTC từ CoinGecko. Clean Architecture feature-first, `flutter_bloc` (Cubit), `get_it`, `fpdart`. Đây là app mẫu của repo: làm đúng quy trình quan trọng hơn làm nhanh.

## Đọc gì, khi nào

Chỉ đọc file cần cho việc đang làm.

| Cần | Đọc |
| --- | --- |
| Việc tiếp theo và tiêu chí "xong" | [BACKLOG.md](BACKLOG.md) — chỉ mục đang làm |
| App phải làm gì, ngưỡng chất lượng | [REQUIREMENTS.md](REQUIREMENTS.md) |
| Lớp, luồng dữ liệu, bảng lỗi, lý do thiết kế | [ARCHITECTURE.md](ARCHITECTURE.md) |
| Tiêu chí rà soát, quyết định có chủ đích | [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md) |
| Kết quả audit đã qua | [AUDIT_REPORT.md](AUDIT_REPORT.md) |

Không đọc và không sửa `build/`, `.dart_tool/`, `windows/`, `coverage/`.

## Lệnh

Chạy trong thư mục project. `flutter` không có trên PATH, luôn dùng `fvm`. Trong Git Bash phải gõ `fvm.bat` (bash không tự tìm file `.bat`); PowerShell và cmd thì gõ `fvm`.

```bash
fvm flutter pub get
bash tool/check.sh                      # cổng chất lượng: format + analyze + test + coverage
fvm flutter test test/path/file_test.dart --plain-name "tên test"
fvm flutter run -d windows
```

Trước khi có `tool/check.sh` (mục B05), chạy tay: `fvm dart format --set-exit-if-changed .`, `fvm flutter analyze`, `fvm flutter test`.

## Quy tắc bắt buộc

- **Một mục backlog = một commit.** Không gộp mục, không sửa ngoài phạm vi của mục.
- **Test trước**: viết test, thấy nó đỏ vì đúng lý do, rồi mới viết code.
- **Chỉ commit khi cổng xanh.** Không push. Không `--no-verify`, không tắt lint bằng `// ignore` để qua cổng.
- **Hướng phụ thuộc**: `presentation → domain ← data`. `domain` không import `flutter`, `http`, package lưu trữ, `data`, `presentation`.
- **DI**: `sl()` chỉ gọi trong `injection_container.dart` và `main.dart`; mọi class khác nhận dependency qua constructor.
- **Lỗi**: data source ném exception, repository đổi sang `Failure`, UI chỉ hiện `Failure.message`. Không đưa `e.toString()` hay status code ra UI.
- **Dữ liệu ngoài** (API, dữ liệu đã lưu): kiểm tra kiểu tường minh, không ép `as` trực tiếp.
- **Import**: `package:bitcoin_ticker/...` trong `lib/`.
- **Không over-engineer**: không thêm tầng, interface, package khi mục backlog không yêu cầu.
- **Tài liệu**: hành vi hoặc cấu trúc đổi thì sửa ARCHITECTURE.md trong cùng commit; xong mục nào thì tick mục đó trong BACKLOG.md. Tài liệu viết bằng tiếng Việt; code, comment và chuỗi trên UI bằng tiếng Anh.
- **Thư viện**: trước khi dùng API của một package mới hoặc mới nâng cấp, tra tài liệu hiện hành (Context7), không dựa vào trí nhớ.

## Commit

Tiêu đề: `Udemy bitcoin ticker <việc đã làm>` (tiếng Anh, thì hiện tại, không dấu chấm cuối). Thân commit nêu vấn đề → cách giải quyết → hệ quả. Chỉ `git add` file thuộc project này.

## Khi bị chặn

Nếu tiêu chí của mục không đạt được, hoặc phải sửa ngoài phạm vi mới xong: dừng, không commit, báo lại đã thử gì và vướng ở đâu.
