# CLAUDE.md — bitcoin_ticker

App Windows một màn hình xem giá BTC/ETH/LTC từ CoinGecko. Clean Architecture feature-first, `flutter_bloc` (Cubit), `get_it`, `fpdart`. Đây là app mẫu của repo: làm đúng quy trình quan trọng hơn làm nhanh.

## Đọc gì, khi nào

Chỉ đọc file cần cho việc đang làm.

| Cần | Đọc |
| --- | --- |
| Việc tiếp theo và tiêu chí "xong" | [BACKLOG.md](docs/BACKLOG.md) — chỉ mục đang làm |
| Giai đoạn, vai trò, định nghĩa "xong" | [WORKFLOW.md](docs/WORKFLOW.md) |
| App phải làm gì, ngưỡng chất lượng | [REQUIREMENTS.md](docs/REQUIREMENTS.md) |
| Lớp, luồng dữ liệu, bảng lỗi, lý do thiết kế | [ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| Quy ước code từng lớp | [CONVENTIONS.md](docs/CONVENTIONS.md) — trước khi viết code |
| Tầng test, quy tắc viết test | [TESTING.md](docs/TESTING.md) — trước khi viết test |
| Điều đã trả giá mới biết | [LESSONS.md](docs/LESSONS.md) — trước khi thiết kế, code, sửa bug |
| Cách sửa bug và mẫu debug log | [bugs/README.md](docs/bugs/README.md) |
| Mẫu bản thiết kế | [design/README.md](docs/design/README.md) |
| Checklist người dùng chạy trước phát hành | [SANITY_TEST.md](docs/SANITY_TEST.md) |
| Hành vi mô tả cho người dùng; thay đổi theo phiên bản | [USER_MANUAL.md](docs/USER_MANUAL.md), [CHANGELOG.md](docs/CHANGELOG.md) — sửa khi người dùng thấy được thay đổi |
| Tiêu chí rà soát, kết quả audit | [AUDIT_CHECKLIST.md](docs/AUDIT_CHECKLIST.md), [AUDIT_REPORT.md](docs/AUDIT_REPORT.md) |

Không đọc `build/`, `.dart_tool/`, `coverage/`, `dist/` (đã bị chặn trong `.claude/settings.json`). Sửa `windows/`, `tool/check*` hay `analysis_options.yaml` sẽ hỏi người dùng.

## Quy trình

Phiên phải mở tại thư mục project này thì lệnh, agent và hook mới có hiệu lực.

| Lệnh | Việc |
| --- | --- |
| `/requirement <ý tưởng>` | Chốt yêu cầu với người dùng: REQUIREMENTS + bước sanity + mục backlog |
| `/next-item [mã mục]` | Làm một mục backlog: (`architect`) → `designer` → `implementer` hoặc `chore` → (`tester`) → `reviewer` |
| `/fix-bug <triệu chứng>` | Debug log → test đỏ → nguyên nhân gốc → sửa → bài học |
| `/audit` | `auditor` soát cả project theo checklist; phát hiện thành mục backlog |
| `/release [phiên bản]`, `/release tag` | Cổng → `doc-writer` → `auditor` → end-to-end → build + zip; gắn tag sau khi sanity đạt |

Vai trò và tài liệu mỗi vai trò làm chủ: bảng ở docs/WORKFLOW.md mục 1. Không sửa tài liệu của vai trò khác; thấy sai thì báo.

Hook chạy `tool/check.sh` trước mọi `git commit` và chặn nếu đỏ; chặn `git add -A`/`--all`/`.` và `--no-verify`; hỏi người dùng trước `git push`.

## Lệnh

Chạy trong thư mục project. `flutter` không có trên PATH, luôn dùng `fvm`. Trong Git Bash phải gõ `fvm.bat` (bash không tự tìm file `.bat`); PowerShell và cmd thì gõ `fvm`.

```bash
fvm flutter pub get
bash tool/check.sh                      # cổng chất lượng: format + analyze + test + coverage
fvm flutter test test/path/file_test.dart --plain-name "tên test"
fvm flutter run -d windows
```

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
- **Tài liệu**: hành vi hoặc cấu trúc đổi thì sửa docs/ARCHITECTURE.md trong cùng commit; xong mục nào thì tick mục đó trong docs/BACKLOG.md. Tài liệu viết bằng tiếng Việt; code, comment và chuỗi trên UI bằng tiếng Anh.
- **Thư viện**: trước khi dùng API của một package mới hoặc mới nâng cấp, tra tài liệu hiện hành (Context7), không dựa vào trí nhớ.

## Commit

Tiêu đề: `Udemy bitcoin ticker <việc đã làm>` (tiếng Anh, thì hiện tại, không dấu chấm cuối). Thân commit nêu vấn đề → cách giải quyết → hệ quả. Chỉ `git add` file thuộc project này.

## Khi bị chặn

Nếu tiêu chí của mục không đạt được, hoặc phải sửa ngoài phạm vi mới xong: dừng, không commit, báo lại đã thử gì và vướng ở đâu.
