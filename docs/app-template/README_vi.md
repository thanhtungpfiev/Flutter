# Template cho app mới

> [English](README.md) · Tiếng Việt

Bộ tài liệu quy trình và cấu hình Claude Code (agent, skill, hook) để chép vào app mới và dùng ngay.

## 1. Template là gì

Dành cho các app Flutter trong repo này. Gồm hai phần:

- `process/`: quy trình (backlog, vai trò, lệnh, mẫu bản thiết kế và debug log, bài học, quy ước commit). Không phụ thuộc công nghệ.
- `technical/`: phần Flutter (lệnh, cổng chất lượng, kiến trúc, quy ước code, test).

```text
docs/app-template/
├── README.md, README_vi.md      # this guide
├── .gitattributes
├── process/
│   ├── CLAUDE.template.md, README.template.md, .gitattributes
│   ├── dot-claude/              # becomes .claude/ in the app
│   └── docs/                    # becomes docs/ in the app
└── technical/
    ├── .fvmrc, analysis_options.yaml
    ├── tool/                    # gate, coverage check, release
    └── docs/                    # merged into docs/ in the app
```

Tên `dot-claude/` và `*.template.md` để Claude Code và GitHub không nạp các file này khi chúng còn nằm trong repo. Các file để chép chỉ có tiếng Việt. Chép một lần; template đổi sau đó thì app đã chép không tự đổi theo.

## 2. Chuẩn bị

Cần Git Bash, FVM, Claude Code từ 2.1.295 (vì hook dùng `onFailure`), và một app đã có git, cây làm việc sạch. Chạy ở gốc app:

```bash
claude --version
git status --short
ls -d CLAUDE.md README.md .gitattributes .claude docs tool .fvmrc 2>/dev/null   # names the copy would reuse
```

Lệnh cuối liệt kê được gì thì đổi tên file hoặc thư mục cũ trước, gộp tay sau. `README.md` do `flutter create` sinh ra thì cứ ghi đè, `analysis_options.yaml` của nó cũng vậy (bước 4).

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

## 4. Chép phần kỹ thuật

Chạy ở gốc app, `T` vẫn là biến đặt ở bước 3:

```bash
cp -r "$T/technical/." .
printf '\n# Coverage, release packages, FVM cache\n/coverage/\n/dist/\n.fvm/\n' >> .gitignore
```

Lệnh này thêm `docs/` (`TECHNICAL.md`, kiến trúc, quy ước code, test, phần kỹ thuật của checklist audit), `tool/` (cổng, kiểm độ phủ, đóng gói) và `.fvmrc`, đồng thời ghi đè `analysis_options.yaml` do `flutter create` sinh ra. Đã sửa file đó thì gộp lại các dòng của bạn.

Rồi mở `.claude/settings.json` và thay khối `permissions` bằng khối ở `docs/TECHNICAL.md` mục 3. File phải còn là JSON hợp lệ.

App không phát hành trên Windows desktop thì xem từng chỗ ghi `(chỉ Windows desktop)`. Lệnh và các dòng về gói phát hành thì thay bằng bản của nền tảng mình, giữ tên và số mục: agent gọi chúng bằng tên. Các chỗ ghi nhãn còn lại thì bỏ. `tool/release.sh` chỉ dành cho Windows, nên khi đó `/release` cần một `tool/release.sh` bạn tự viết: cùng cách gọi, đặt gói vào `dist/`.

Về kiến trúc, app theo `docs/flutter-clean-architecture-template.md` ở gốc repo này. `docs/ARCHITECTURE.md` vừa chép là khung rỗng, điền dần khi có code.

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

Chuẩn bị cây trước. Bước này cần `.fvmrc` đã điền; máy chưa có phiên bản Flutter đó thì chạy `fvm.bat install` một lần. `dart fix` và `dart format` chỉnh code được sinh cho khớp lint mới.

```bash
fvm.bat flutter pub get
fvm.bat dart fix --apply
fvm.bat dart format .
```

Cổng phải xanh:

```bash
bash tool/check.sh
```

Rồi thử hook commit mà không cần mở Claude. Nó in `0` khi cổng xanh và `2` khi bạn cố ý làm đỏ, ví dụ bằng một test hỏng:

```bash
printf '{"tool_input":{"command":"git commit -F m.txt"}}' | CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/pre-commit-gate.sh; echo $?
```

## 7. Commit đầu tiên rồi bắt đầu

```bash
git add CLAUDE.md README.md .gitattributes .claude docs tool .fvmrc
git add -u .   # generated files that steps 4 and 6 changed
git status --short
git commit -m "Add the workflow template"
claude
```

Mở phiên Claude Code **tại thư mục app**. Phiên mở ở gốc repo thì hook và luật quyền của app không nạp. Sau đó gõ `/requirement <ý tưởng>`, rồi `/next-item` để làm.

## 8. Giới hạn

`git -C <dir> commit` và commit gõ ngoài Claude Code không qua hook.
