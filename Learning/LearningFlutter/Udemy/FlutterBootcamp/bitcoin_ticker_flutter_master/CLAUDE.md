# CLAUDE.md — bitcoin_ticker

App Windows một màn hình xem giá BTC/ETH/LTC từ CoinGecko. Clean Architecture feature-first, `flutter_bloc` (Cubit), `get_it`, `fpdart`. Đây là app mẫu của repo: làm đúng quy trình quan trọng hơn làm nhanh.

## Đọc gì, khi nào

Chỉ đọc file cần cho việc đang làm.

| Cần | Đọc |
| --- | --- |
| Việc tiếp theo và tiêu chí "xong" | [BACKLOG.md](docs/BACKLOG.md) — chỉ mục đang làm |
| Ý tưởng chưa chốt, ghi nhanh | [todo/](docs/todo/README.md) — chỉ khi người dùng nhắc tới; không cài đặt từ đây |
| Giai đoạn, vai trò, định nghĩa "xong" | [WORKFLOW.md](docs/WORKFLOW.md) |
| App phải làm gì, ngưỡng chất lượng | [REQUIREMENTS.md](docs/REQUIREMENTS.md); tiêu chí của từng `F..` ở file chủ đề mà bảng mục 2 dẫn tới trong [requirements/](docs/requirements/) — chỉ đọc file có yêu cầu đang làm |
| Lớp, luồng dữ liệu, bảng lỗi, lý do thiết kế | [ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| Quy ước code từng lớp | [CONVENTIONS.md](docs/CONVENTIONS.md) — trước khi viết code |
| Tầng test, quy tắc viết test | [TESTING.md](docs/TESTING.md) — trước khi viết test |
| Điều đã trả giá mới biết | [LESSONS.md](docs/LESSONS.md) — trước khi thiết kế, code, sửa bug |
| Cách sửa bug và mẫu debug log | [bugs/README.md](docs/bugs/README.md) |
| Mẫu bản thiết kế | [design/README.md](docs/design/README.md) |
| Mockup người dùng đã chọn, mockup phải có gì | [design/README.md](docs/design/README.md#mockup) |
| Màu, cỡ chữ, khoảng cách, mẫu thông báo lỗi đang có | [UI_GUIDELINES.md](docs/UI_GUIDELINES.md) |
| Ca kiểm thử thủ công (sanity sau từng mục, smoke trước phát hành); kết quả smoke | [MANUAL_TEST.md](docs/MANUAL_TEST.md), [test-runs/](docs/test-runs/README.md) |
| Hành vi mô tả cho người dùng; thay đổi theo phiên bản | [USER_MANUAL.md](docs/USER_MANUAL.md), [CHANGELOG.md](docs/CHANGELOG.md) — sửa khi người dùng thấy được thay đổi; release note song ngữ ở [release-notes/](docs/release-notes/) do `/release` viết |
| Tiêu chí rà soát, kết quả audit | [AUDIT_CHECKLIST.md](docs/AUDIT_CHECKLIST.md), [AUDIT_REPORT.md](docs/AUDIT_REPORT.md) |

Không đọc `build/`, `.dart_tool/`, `coverage/`, `dist/`; hai thư mục giữa bị chặn trong `.claude/settings.json`. Sửa `windows/`, `tool/check*` hay `analysis_options.yaml` sẽ hỏi người dùng.

## Quy trình

Phiên phải mở tại thư mục project này thì lệnh, agent và hook mới có hiệu lực.

| Lệnh | Việc |
| --- | --- |
| `/requirement <ý tưởng>` | Chốt yêu cầu với người dùng: (mockup) → REQUIREMENTS + ca kiểm thử thủ công + mục backlog |
| `/next-item [mã mục]` | Làm một mục backlog: (`ui-designer`) → `designer` → (`architect`) → `implementer` (song song với `tester` viết test) hoặc `chore` → (`tester` ghép và chạy test) → `reviewer` → gợi ý sanity |
| `/fix-bug <triệu chứng>` | Debug log → test đỏ → nguyên nhân gốc → sửa → bài học |
| `/audit` | `auditor` soát cả project theo checklist; phát hiện thành mục backlog |
| `/release [phiên bản]`, `/release tag` | Cổng → `doc-writer` → `auditor` → end-to-end → build + zip; sau khi smoke test đạt: gắn tag, đăng GitHub Release với release note song ngữ |

Vai trò và tài liệu mỗi vai trò làm chủ: bảng ở docs/WORKFLOW.md mục 1. Không sửa tài liệu của vai trò khác; thấy sai thì báo.

Hook chạy `tool/check.sh` trước mọi `git commit` và chặn nếu đỏ; chặn `git add -A`/`--all`/`.` và `--no-verify`; hỏi người dùng trước `git push`.

## Lệnh

Chạy trong thư mục project. `flutter` không có trên PATH, luôn dùng `fvm`. Trong Git Bash phải gõ `fvm.bat` (bash không tự tìm file `.bat`); PowerShell và cmd thì gõ `fvm`.

```bash
fvm flutter pub get
bash tool/check.sh                      # cổng chất lượng: format + analyze + test + coverage
bash tool/release.sh <phiên bản>       # build + zip bản phát hành (không commit, không tag)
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

## Quy ước commit

Skill `commit` (nếu phiên có) cho phần chung; mục này là phần riêng của project và được ưu tiên khi lệch nhau.

- **Ngôn ngữ**: tiếng Anh, cả tiêu đề lẫn thân.
- **Tiêu đề**: `Udemy bitcoin ticker <việc đã làm>`, động từ nguyên thể viết hoa chữ đầu, không dấu chấm cuối, tối đa 72 ký tự. Không ghi mã mục `B..` trong tiêu đề; ghi mã yêu cầu `F..` hoặc mục audit trong thân nếu có.
- **Thân**: các đoạn có nhãn `- Problem:`, `- Solution:`, `- Implications:`, cách nhau một dòng trống, ngắt dòng khoảng 76 ký tự. Bỏ nhãn nào không có gì để nói. Viết vì sao, không kể lại diff; phương án đã loại chỉ ghi khi thật sự đã cân nhắc. Thay đổi hiển nhiên (chính tả, đổi tên) chỉ cần tiêu đề.
- **Dòng cuối**: `Co-Authored-By: Claude <tên model đã làm việc đó> <noreply@anthropic.com>`.
- **Một ý một commit**, và cây sau mỗi commit phải qua được `bash tool/check.sh`. Tài liệu của thay đổi đi cùng commit với thay đổi.
- **Tiêu đề theo loại việc**:

  | Loại | Tiêu đề |
  | --- | --- |
  | Mục backlog | `... <việc đã làm>` |
  | Sửa theo review | `... Address review of <mã mục>` |
  | Test của `tester` | `... Add integration tests for <mã mục>` |
  | Sửa code theo test của `tester` | `... Fix <mã mục> to meet acceptance tests` |
  | Sửa bug | `... Fix <triệu chứng>` |
  | Gợi ý sanity cho một mục; ghi kết quả người dùng báo | `... Suggest sanity cases for <mã mục>`; `... Record sanity result for <mã mục>` |
  | Yêu cầu mới | `... Add requirement F<số>: <tên>` |
  | Đồng bộ tài liệu | `... Sync docs with code` |
  | Audit | `... Audit <YYYY-MM-DD>` |
  | Phát hành | `... Release <phiên bản>` |

- **Stage** từng file theo tên, chỉ file của project này và của ý đang commit. Việc dở của người dùng để nguyên, không stage.
- **Thông điệp** ghi ra file ngoài repo rồi `git commit -F <file>`; không dùng `-m` nhiều dòng hay heredoc (hook đọc nội dung lệnh và có thể chặn nhầm).
- **Không** push, không `--no-verify`, không amend commit đã push, không viết lại lịch sử. Amend commit chưa push chỉ để sửa chính commit vừa tạo.
- **Tag** chỉ do `/release tag` tạo, dạng `bitcoin_ticker-v<phiên bản>`, sau khi người dùng báo smoke test đạt.

## Khi bị chặn

Nếu tiêu chí của mục không đạt được, hoặc phải sửa ngoài phạm vi mới xong: dừng, không commit, báo lại đã thử gì và vướng ở đâu.
