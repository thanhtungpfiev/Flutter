# Template cho app mới

> [English](README.md) · Tiếng Việt

Bộ tài liệu quy trình và cấu hình Claude Code (agent, skill, hook) để chép vào app mới và dùng ngay.

## 1. Template là gì

Dành cho các app Flutter trong repo này. Gồm hai phần:

- `process/`: quy trình (backlog, vai trò, lệnh, mẫu bản thiết kế và debug log, bài học, quy ước commit). Không phụ thuộc công nghệ.
- `technical/`: phần Flutter (lệnh, cổng chất lượng, kiến trúc, quy ước code, test). Chưa có, xem bước 4.

```text
docs/app-template/
├── README.md, README_vi.md      # this guide
├── .gitattributes
└── process/
    ├── CLAUDE.template.md, README.template.md, .gitattributes
    ├── dot-claude/              # becomes .claude/ in the app
    └── docs/                    # becomes docs/ in the app
```

Tên `dot-claude/` và `*.template.md` để Claude Code và GitHub không nạp các file này khi chúng còn nằm trong repo. Các file để chép chỉ có tiếng Việt. Chép một lần; template đổi sau đó thì app đã chép không tự đổi theo.

## 2. Chuẩn bị

Cần Git Bash, Claude Code từ 2.1.295 (vì hook dùng `onFailure`), và một app đã có git, cây làm việc sạch. Chạy ở gốc app:

```bash
claude --version
git status --short
ls -d CLAUDE.md README.md .gitattributes .claude docs 2>/dev/null   # names the copy would reuse
```

Lệnh cuối liệt kê được gì thì đổi tên file hoặc thư mục cũ trước, gộp tay sau. `README.md` do `flutter create` sinh ra thì cứ ghi đè.

## 3. Chép phần quy trình

Chạy ở gốc app:

```bash
T=/d/path/to/repo/docs/app-template   # absolute path
mkdir -p .claude
cp -r "$T/process/dot-claude/." .claude/
cp -r "$T/process/docs" .
cp "$T/process/.gitattributes" .
cp "$T/process/CLAUDE.template.md" CLAUDE.md
cp "$T/process/README.template.md" README.md
```

## 4. Phần kỹ thuật

Chưa có, sẽ bổ sung. Tới lúc đó tự viết `tool/check.sh` (thoát mã 0 là xanh): thiếu nó thì hook chặn mọi commit. `/release` còn cần `tool/release.sh <phiên bản>`, đặt gói vào `dist/`.

Chưa có `docs/TECHNICAL.md` thì `/next-item`, `/fix-bug`, `/release` và `/audit` chưa dùng được: các lệnh này và agent của chúng lấy lệnh, thư mục và quy tắc từ file đó. `/requirement` dùng được.

`docs/TECHNICAL.md` gồm tám mục sau, đúng số:

1. Lệnh: cổng, chuẩn bị cây, chạy app, chạy toàn bộ test, test một file, kiểm một file, test end-to-end, xem thư viện lỗi thời, đóng gói. Cách gọi trong Git Bash.
2. Thư mục: mã nguồn, unit test, integration test, end-to-end, file dựng app, code giao diện và hằng cỡ cửa sổ, thư mục không đọc.
3. File phải hỏi trước khi sửa (gồm cấu hình phân tích), và khối `permissions` đầy đủ cho `.claude/settings.json`.
4. Quy tắc kỹ thuật bắt buộc: hướng phụ thuộc, DI, xử lý lỗi, dữ liệu ngoài, import.
5. Dấu hiệu cần `architect`, và cách chọn thư viện.
6. Điều `reviewer`, `tester` phải soát: bất đồng bộ, timer, cách test dựng và dọn app.
7. Đóng gói: file khai phiên bản và dependency, file khoá dependency, file ghim SDK, cách tăng phiên bản, tên và nội dung gói, dòng `.gitignore`, lỗi đã biết của công cụ build.
8. Bẫy đã biết của ngôn ngữ và công cụ.

Tự viết `ARCHITECTURE.md`, `TESTING.md` hay `AUDIT_CHECKLIST_TECHNICAL.md` thì phải giữ số mục mà agent trỏ tới:

| File (trong `docs/`) | Mục |
| --- | --- |
| `ARCHITECTURE.md` | 1 tổng quan và tech stack, 2 các layer và hướng phụ thuộc, 4 state, 5 xử lý lỗi, 8 mở rộng, 9 testing (bảng test) |
| `TESTING.md` | 4 integration test, 5 end-to-end, 6 quy tắc viết test |
| `AUDIT_CHECKLIST_TECHNICAL.md` | 1 kiến trúc, 2 thiết kế, 3 quy ước code, 4 xử lý lỗi, 5 state, 6 UI/UX, 7 testing, 8 dependency và bảo mật; rồi các lệnh audit ở cuối |

Các link sau trong file đã chép chưa có đích cho tới khi có phần kỹ thuật, hoặc bạn tự viết các file đó:

| Từ | Tới (trong `docs/`) |
| --- | --- |
| `CLAUDE.md`, `README.md`, `docs/WORKFLOW.md` | `TECHNICAL.md`, `ARCHITECTURE.md`, `CONVENTIONS.md`, `TESTING.md`, `AUDIT_CHECKLIST_TECHNICAL.md` |
| `docs/REQUIREMENTS.md` | `ARCHITECTURE.md`, `TECHNICAL.md` |
| `docs/AUDIT_CHECKLIST.md` | `AUDIT_CHECKLIST_TECHNICAL.md`, `TECHNICAL.md` |
| `docs/UI_GUIDELINES.md` | `ARCHITECTURE.md`, `CONVENTIONS.md` |
| `docs/MANUAL_TEST.md`, `docs/LESSONS.md` | `TECHNICAL.md` |
| `docs/bugs/README.md` | `TESTING.md` |

## 5. Điền chỗ trống

| Chỗ trống | Ý nghĩa | Ví dụ |
| --- | --- | --- |
| `<app_name>` | Tên kỹ thuật, trùng `name` của app; dùng cho tag | `demo_app` |
| `<display_name>` | Tên người dùng thấy | `Demo App` |
| `<app_summary>` | Một câu không có dấu chấm cuối: app làm gì, cho ai | `App ghi chú, lưu trên máy` |
| `<commit_prefix>` | Phần đầu mọi tiêu đề commit, tiếng Anh | `Udemy demo app` |
| `<target_platform>` | Nền tảng phát hành | `Windows desktop` |
| `<flutter_version>` | Phiên bản Flutter ghim (phần kỹ thuật) | `3.50.1` |

Chạy ở gốc app, thay bằng giá trị của bạn. Giá trị không được chứa `|`, `&`, `\`.

```bash
fill() { grep -rlF "<$1>" CLAUDE.md README.md .claude docs tool .fvmrc 2>/dev/null | while IFS= read -r f; do sed -i "s|<$1>|$2|g" "$f"; done; }
fill app_name demo_app
fill display_name "Demo App"
fill app_summary "App ghi chú, lưu trên máy"
fill commit_prefix "Udemy demo app"
fill target_platform "Windows desktop"
fill flutter_version 3.50.1
```

Rồi kiểm còn sót không. Lệnh này không được in dòng nào:

```bash
grep -rnE '<[a-z]+(_[a-z]+)+>' CLAUDE.md README.md .claude docs tool .fvmrc 2>/dev/null
```

## 6. Kiểm

Cổng phải xanh:

```bash
bash tool/check.sh
```

Rồi thử hook commit mà không cần mở Claude. Nó in `0` khi cổng xanh và `2` khi bạn cố ý làm đỏ:

```bash
printf '{"tool_input":{"command":"git commit -F m.txt"}}' | CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/pre-commit-gate.sh; echo $?
```

## 7. Commit đầu tiên rồi bắt đầu

```bash
git add CLAUDE.md README.md .gitattributes .claude docs tool
git status --short
git commit -m "Add the workflow template"
claude
```

Mở phiên Claude Code **tại thư mục app**. Phiên mở ở gốc repo thì hook và luật quyền của app không nạp. Sau đó gõ `/requirement <ý tưởng>`. Chỉ dùng `/next-item` khi đã có `docs/TECHNICAL.md` (bước 4).

## 8. Giới hạn

`git -C <dir> commit` và commit gõ ngoài Claude Code không qua hook.
