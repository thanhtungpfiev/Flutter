# B12 — Template cho các app khác: thiết kế chung và phần quy trình

Yêu cầu: không có `F..`; tiêu chí ở mục B12 và B63 của BACKLOG.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không (app bitcoin_ticker không đổi code, package hay cấu trúc)

Bản này thiết kế cho cả B12 và B63. B12 chỉ cài đặt phần quy trình, file hướng dẫn và ngoại lệ ngôn ngữ ở `CLAUDE.md`, `CLAUDE_vi.md` gốc.

## Quyết định đáng chú ý

- **Chỗ đặt:** `docs/app-template/` ở gốc repo, gồm `process/` (quy trình), `technical/` (kỹ thuật Flutter, B63) và file hướng dẫn `README.md`, `README_vi.md` nằm ngoài hai thư mục đó. Nhờ vậy hướng dẫn nhắc được Flutter mà lệnh grep trên `process/` vẫn sạch.
- **Tên file không bị Claude Code nạp nhầm:** `.claude/` lưu thành `dot-claude/`, `CLAUDE.md` thành `CLAUDE.template.md`. Để tên thật thì skill và CLAUDE.md nằm sâu trong `docs/` tự nạp khi Claude đọc hay sửa file ở đó (tài liệu Claude Code). `README.template.md` đổi theo cùng quy tắc, để GitHub không hiện nó như README của thư mục.
- **Một file nối hai phần:** `docs/TECHNICAL.md` (mới, B63 viết) giữ mọi thứ quy trình cần biết về công nghệ: lệnh, thư mục, file phải hỏi, quy tắc, cách đóng gói. Quy trình chỉ gọi bằng tên. Loại app khác thì viết lại phần kỹ thuật, không sửa agent hay skill.
- **Chỗ trống** viết `<app_name>`: chữ thường không dấu, có ít nhất một dấu gạch dưới. Biến của quy trình (`<mã mục>`, `<phiên bản>`, `<wt-project>`) không có gạch dưới nên không lẫn. Loại `{{APP_NAME}}`: khác ví dụ người dùng đã chốt mà không được gì thêm.
- **Hook commit chặt hơn bản gốc:** hết giờ hoặc hỏng thì chặn, thiếu `tool/check.sh` cũng chặn. Ở bản gốc cả hai trường hợp đều cho commit đi qua.
- **Chép bằng vài lệnh trong hướng dẫn**, không viết script cài đặt. Chép một lần; template đổi sau đó thì app đã chép không tự đổi theo.

## 1. Cây thư mục

```text
docs/app-template/
├── README.md, README_vi.md      # hướng dẫn (B12; B63 thêm phần kỹ thuật)
├── .gitattributes               # *.sh text eol=lf, cho mọi script bên dưới
├── process/                     # B12, 38 file
│   ├── CLAUDE.template.md, README.template.md, .gitattributes
│   ├── dot-claude/{settings.json,hooks/,agents/,skills/}
│   └── docs/
└── technical/                   # B63, 10 file; B12 không tạo thư mục này
    ├── .fvmrc, analysis_options.yaml
    ├── tool/
    └── docs/
```

## 2. Mọi file của template

Sau khi chép: `dot-claude/` → `.claude/`, `X.template.md` → `X.md`, còn lại giữ nguyên đường dẫn tính từ gốc app. Nguồn là file cùng tên trong bitcoin_ticker, trừ khi ghi khác.

Cách xử lý: **nguyên** = chép không sửa; **tổng quát** = giữ nội dung, thay theo mục 3; **khung** = giữ phần mở đầu, quy tắc, tiêu đề và bảng rỗng, bỏ nội dung của app và ghi `Chưa có.` ở chỗ trống nội dung (không dùng chỗ trống `<..._...>` cho việc này).

### Phần quy trình (B12)

| File trong `process/` | Xử lý | Bỏ, đổi |
| --- | --- | --- |
| `CLAUDE.template.md` | tổng quát | Dòng giới thiệu thành `<display_name>`, `<app_summary>`. Bảng "Đọc gì" thêm TECHNICAL, AUDIT_CHECKLIST_TECHNICAL. Khối lệnh chỉ còn `bash tool/check.sh`, lệnh khác dẫn sang TECHNICAL mục 1. Hướng phụ thuộc, DI, lỗi, import gom thành một dòng dẫn sang TECHNICAL mục 4. `Udemy bitcoin ticker` → `<commit_prefix>` |
| `README.template.md` | khung | Giữ: giới thiệu, cách chạy (dẫn sang TECHNICAL), cổng, bảng tài liệu. Bỏ "Nguồn dữ liệu" |
| `.gitattributes` | nguyên | |
| `dot-claude/settings.json` | tổng quát | `permissions` chỉ còn `"ask": ["Edit(./tool/check.sh)"]`. Bốn hook giữ lệnh và `if`; mỗi hook thêm `"onFailure": "block"`; hook cổng đổi `timeout` 300 → 1800 |
| `dot-claude/hooks/ask.sh`, `deny.sh`, `lib.sh` | nguyên | |
| `dot-claude/hooks/pre-commit-gate.sh` | tổng quát | Thiếu `tool/check.sh`: in lý do ra stderr, `exit 2`. Không `cd` được: `exit 2`. Câu báo bỏ `// ignore`, ghi "không tắt lint" |
| `dot-claude/agents/{architect,auditor,chore,designer,doc-writer,implementer,reviewer,tester,ui-designer}.md` | tổng quát | Mục 3. Giữ `model`, `effort`, `tools`, `color`. Front matter chỉ dùng chỗ trống `<app_name>` |
| `dot-claude/skills/{audit,fix-bug,next-item,release,requirement}/SKILL.md` | tổng quát | Mục 3. `audit`: `git log --oneline -15 -- . ':!docs'`. `release`: bỏ dòng tự chạy đọc phiên bản, mẫu release note dời sang `docs/release-notes/README.md`. `requirement`: mẫu yêu cầu trỏ tới `docs/requirements/README.md` |
| `docs/WORKFLOW.md` | tổng quát | Giữ nguyên số mục (agent trỏ tới 3.1a, 3.3a, 3.5, 3.6). Mục 3.2 dẫn sang TECHNICAL mục 5 |
| `docs/BACKLOG.md` | khung | Giữ quy tắc, nhãn, hai loại việc người dùng, bảng phiên bản rỗng. `## Đang mở`: `Chưa có mục nào. Thêm bằng /requirement.` |
| `docs/REQUIREMENTS.md` | khung | Mục 1 dùng `<app_summary>`, `<target_platform>`; bảng `F..` rỗng. Mục 3 giữ yêu cầu chung (bảo mật, dễ kiểm thử, bảo trì, mở rộng), bỏ số của CoinGecko và lệnh Flutter. Mục 4 giữ |
| `docs/requirements/README.md` | mới | Mẫu một mục `## F<số> — <tên>`: tiêu chí, bảng "Chỗ, Đang ghi, Thành", "Cố ý không làm". Nguồn: bước 6 của skill `requirement`, F16. Cũng để link tới thư mục này không hỏng |
| `docs/MANUAL_TEST.md` | khung | Giữ mục 1–5 và quy tắc; bỏ dòng về CoinGecko, 60 giây. Mục 6 giữ một ca `ST-NF-01` viết chung (gói phát hành ở TECHNICAL mục 7), vì hai skill nhắc tới mã này. Mục 7 rỗng |
| `docs/test-runs/README.md` | tổng quát | Bảng lần chạy rỗng; tên gói dẫn sang TECHNICAL mục 7 |
| `docs/CHANGELOG.md` | khung | Giữ quy tắc và "Chưa phát hành" |
| `docs/USER_MANUAL.md` | khung | Dòng "Áp dụng cho phiên bản" (release sửa dòng này) và sáu tiêu đề mục |
| `docs/release-notes/README.md` | mới | Mẫu song ngữ và quy tắc `<details>`, lấy từ cuối skill `release`; câu cài đặt viết chung |
| `docs/UI_GUIDELINES.md` | khung | Tiêu đề Màu, Cỡ chữ, Khoảng cách, Cửa sổ, Thông báo lỗi; bảng rỗng; quy tắc viết câu lỗi |
| `docs/LESSONS.md` | khung | Giữ "Quy tắc giữ file này". Giữ bài chung: kết luận về API từ response thật; `if` của hook; `settings.json` chỉ nạp ở thư mục mở phiên; hook chạy cổng trên cây chính; số đếm cũ đi sau code. Thêm hai bài: hook `PreToolUse` hết giờ thì không chặn nếu thiếu `onFailure`; `git -C <dir> commit` không qua hook. Nguồn ghi `app mẫu` |
| `docs/bugs/README.md` | tổng quát | Danh sách rỗng; ví dụ tầng lỗi viết chung |
| `docs/design/README.md` | tổng quát | Hai bảng rỗng; bỏ mẫu F14 và câu về mockup F13 |
| `docs/todo/README.md` | khung | Giữ cách dùng và mẫu; bảng rỗng |
| `docs/AUDIT_CHECKLIST.md` | khung | Giữ nguyên tắc, cách ghi, mức độ, "Quyết định có chủ đích" rỗng, mục 9 Tài liệu. Mục 1–8 dẫn sang AUDIT_CHECKLIST_TECHNICAL. Bỏ "Known issues" |
| `docs/AUDIT_REPORT.md` | khung | `Chưa audit lần nào.` và bảng kết quả rỗng |

### Phần kỹ thuật (B63)

| File trong `technical/` | Xử lý | Bỏ, đổi |
| --- | --- | --- |
| `docs/TECHNICAL.md` | mới | Tám mục ở mục 4 |
| `docs/ARCHITECTURE.md` | khung | Giữ số và tên mục 1–9 (agent trỏ theo số). Mục 2 dẫn tới `docs/flutter-clean-architecture-template.md` ở gốc repo bằng chữ, **không** bằng link: app nằm ở độ sâu khác nhau hoặc ngoài repo. Bảng lỗi, DI, quyết định, test rỗng |
| `docs/CONVENTIONS.md` | tổng quát | Giữ mục 1–6. Bỏ phần Log và mọi quy tắc gắn với class của app |
| `docs/TESTING.md` | tổng quát | Giữ mục 1–8, ngưỡng 90/70. Bỏ helper, ví dụ `B..`, `F..` của app. Segoe UI, `-d windows`: ghi `(chỉ Windows desktop)` |
| `docs/AUDIT_CHECKLIST_TECHNICAL.md` | tổng quát | Mục 1–8 và "Lệnh hỗ trợ audit" của AUDIT_CHECKLIST, giữ mã mục, viết lại câu gắn với CoinGecko |
| `tool/check.sh` | tổng quát | Chưa có `*_test.dart` nào trong `test/integration/`: `domain`, `data` cũng chưa có file `.dart` thì in một dòng rồi bỏ qua bước integration; đã có thì đỏ. Comment bỏ dẫn chiếu audit của app |
| `tool/check_coverage.dart` | tổng quát | Không có file nào trong `domain`, `data`: in `No domain or data code yet`, thoát 0. Còn lại giữ nguyên |
| `tool/release.sh` | tổng quát | `bitcoin_ticker` → `<app_name>`; đầu file ghi `Windows desktop only` |
| `analysis_options.yaml` | nguyên | Ghi đè file của `flutter create` |
| `.fvmrc` | tổng quát | `"flutter": "<flutter_version>"` |

Ba chỗ B63 phải làm khác bản gốc đã thử trên app do Flutter 3.50.1 vừa tạo: lint `directives_ordering` đỏ ở `widget_test.dart` (`fvm dart fix --apply` là hết); `check_coverage.dart` đỏ với 0 file; `flutter test test/integration` đỏ khi chưa có thư mục.

## 3. Quy tắc thay chữ và chỗ trống

| Bản gốc | Trong `process/` |
| --- | --- |
| Lệnh `fvm...` | Tên lệnh ở TECHNICAL mục 1, ví dụ: lệnh "test một file" (`docs/TECHNICAL.md` mục 1) |
| `lib/`, `test/integration/`, `integration_test/`, `injection_container.dart` | "thư mục mã nguồn", "thư mục integration test", "thư mục end-to-end", "file dựng app" (mục 2) |
| `build/`, `.dart_tool/`, `coverage/` | "thư mục không đọc" (mục 2) |
| `windows/`, `tool/check*`, `analysis_options.yaml` | "file phải hỏi" (mục 3) |
| `presentation → domain ← data`, DI, Cubit, `emit`, ép `as`, timer | "quy tắc kỹ thuật" (mục 4), "điều phải soát" (mục 6) |
| Dấu hiệu gọi `architect`; hỗ trợ Windows khi chọn package | mục 5 |
| `pubspec.yaml`, `.exe`, tên zip, lỗi `C1083` | "file khai phiên bản", "gói phát hành" (mục 7) |
| `AUDIT_CHECKLIST.md` mục 1–8 | `AUDIT_CHECKLIST_TECHNICAL.md`, cùng số |
| Mã `F..`, `B..`, `ST-..` cụ thể | Bỏ; ví dụ cú pháp thì dùng `F1`, `B01`, `ST-F1-01` |

Mục được trỏ ở trên là của TECHNICAL. Trong `.claude/` viết đường dẫn trong dấu backtick như bản gốc, không dùng link Markdown.

| Chỗ trống | Ý nghĩa | Ví dụ | Dùng ở |
| --- | --- | --- | --- |
| `<app_name>` | Tên kỹ thuật, trùng `name` của app; dùng cho tag | `demo_app` | mọi agent, skill; CLAUDE, README, tiêu đề các file `docs/` (hai phần); `tool/release.sh` |
| `<display_name>` | Tên người dùng thấy | `Demo App` | CLAUDE, README, USER_MANUAL, MANUAL_TEST |
| `<app_summary>` | Một câu: app làm gì, cho ai | `App ghi chú, lưu trên máy` | CLAUDE, README, REQUIREMENTS |
| `<commit_prefix>` | Phần đầu tiêu đề commit, tiếng Anh | `Udemy demo app` | CLAUDE, agents, skills |
| `<target_platform>` | Nền tảng phát hành | `Windows desktop` | CLAUDE, REQUIREMENTS, MANUAL_TEST |
| `<flutter_version>` | Phiên bản Flutter ghim (B63) | `3.50.1` | `.fvmrc`, ARCHITECTURE mục 1 |

Kiểm sót, chạy ở gốc app: `grep -rnE '<[a-z]+(_[a-z]+)+>' CLAUDE.md README.md .claude docs tool .fvmrc 2>/dev/null` không ra dòng nào. Đã chạy mẫu này trên toàn bộ file nguồn: chỉ khớp ví dụ trong BACKLOG. CommonMark không coi tên có `_` là thẻ HTML nên chỗ trống chưa điền vẫn hiện ra khi xem file.

## 4. Chỗ nối giữa hai phần

Hợp đồng gồm hai script và một file: `bash tool/check.sh` (thoát 0 là xanh), `bash tool/release.sh <phiên bản>` (đặt gói vào `dist/`), và `docs/TECHNICAL.md` với đúng các mục:

1. **Lệnh**: bảng tên → lệnh: cổng; chuẩn bị cây (`pub get`); chạy app; chạy toàn bộ test (để lấy số test); test một file; kiểm một file (format, analyze); test end-to-end; xem thư viện lỗi thời; đóng gói. Kèm `fvm.bat` trong Git Bash.
2. **Thư mục**: mã nguồn, unit test, integration test, end-to-end, file dựng app, code giao diện và chỗ đặt hằng cỡ cửa sổ, thư mục không đọc.
3. **File phải hỏi** (gồm file cấu hình phân tích), và khối JSON `permissions` đầy đủ để thay khối trong `.claude/settings.json`.
4. **Quy tắc kỹ thuật bắt buộc**: hướng phụ thuộc, DI, xử lý lỗi, dữ liệu ngoài, import.
5. **Dấu hiệu cần `architect`** và điều kiện chọn thư viện.
6. **Điều `reviewer`, `tester` phải soát riêng**: bất đồng bộ, `emit` sau khi đóng, timer, cách dựng và dọn app trong test.
7. **Đóng gói**: file khai phiên bản, file khai dependency, file khoá dependency, file ghim SDK, cách tăng phiên bản (`version: <phiên bản>+<số build tăng 1>`), tên và nội dung gói, dòng `.gitignore` (`/coverage/`, `/dist/`, `.fvm/`), xử lý `C1083`. `(chỉ Windows desktop)`.
8. **Bẫy đã biết**: các bài của LESSONS về Dart, Flutter, công cụ không phụ thuộc app: `fvm.bat`, chữ ổ đĩa và `C1083`, đường dẫn 260 ký tự, `dart format` ghi file, nhiều `flutter test` cùng lúc, lcov và constructor `const`, `pumpAndSettle`, plugin kéo FFI bắc cầu, `material_ui`, ép `as`.

Link Markdown từ phần quy trình sang file của B63, tính theo đường dẫn sau khi chép. Đủ 24 cặp, không thêm cặp khác:

| Từ | Tới (`docs/...`) |
| --- | --- |
| `CLAUDE.md`, `README.md`, `docs/WORKFLOW.md` | `TECHNICAL.md`, `ARCHITECTURE.md`, `CONVENTIONS.md`, `TESTING.md`, `AUDIT_CHECKLIST_TECHNICAL.md` (mỗi file đủ 5) |
| `docs/REQUIREMENTS.md` | `ARCHITECTURE.md`, `TECHNICAL.md` |
| `docs/AUDIT_CHECKLIST.md` | `AUDIT_CHECKLIST_TECHNICAL.md`, `TECHNICAL.md` |
| `docs/UI_GUIDELINES.md` | `ARCHITECTURE.md`, `CONVENTIONS.md` |
| `docs/MANUAL_TEST.md`, `docs/LESSONS.md` | `TECHNICAL.md` |
| `docs/bugs/README.md` | `TESTING.md` |

## 5. File hướng dẫn

`README.md` (Anh) và `README_vi.md` (Việt), có dòng chuyển ngôn ngữ dưới tiêu đề. Cùng tiêu đề, bảng, thứ tự; khối lệnh giống hệt nhau, comment trong lệnh bằng tiếng Anh.

1. **Template là gì**: cho app Flutter trong repo này; hai phần; cây thư mục; file để chép chỉ có tiếng Việt; chép một lần, không tự đồng bộ.
2. **Chuẩn bị**: Git Bash, Claude Code từ 2.1.295 (vì `onFailure`), app có git, cây sạch. Lệnh liệt kê file trùng tên (`CLAUDE.md`, `README.md`, `.gitattributes`, `.claude/`, `docs/`). Có trùng thì đổi tên file cũ rồi gộp tay sau; riêng `README.md` do `flutter create` sinh thì ghi đè.
3. **Chép phần quy trình**, chạy ở gốc app:

   ```bash
   T=/d/path/to/repo/docs/app-template   # absolute path
   mkdir -p .claude
   cp -r "$T/process/dot-claude/." .claude/
   cp -r "$T/process/docs" .
   cp "$T/process/.gitattributes" .
   cp "$T/process/CLAUDE.template.md" CLAUDE.md
   cp "$T/process/README.template.md" README.md
   ```
4. **Phần kỹ thuật**: B12 ghi "chưa có, sẽ bổ sung; tới lúc đó tự viết `tool/check.sh`, và các link ở bảng này chưa có đích" kèm bảng ở mục 4, lệnh nào chưa dùng được khi chưa có `docs/TECHNICAL.md` (`/next-item`, `/fix-bug`, `/release`, `/audit`; `/requirement` dùng được), tám mục của TECHNICAL, và số mục của ARCHITECTURE, TESTING, AUDIT_CHECKLIST_TECHNICAL mà agent trỏ tới. B63 thay bằng: `cp -r "$T/technical/." .`; thay khối `permissions` bằng khối ở TECHNICAL mục 3; thêm dòng `.gitignore`; `fvm.bat flutter pub get`; `fvm.bat dart fix --apply`; `fvm.bat dart format .`.
5. **Điền chỗ trống**: bảng ở mục 3, hàm dưới đây, rồi lệnh kiểm sót. Giá trị không được chứa `|`, `&`, `\`.

   ```bash
   fill() { grep -rlF "<$1>" CLAUDE.md README.md .claude docs tool .fvmrc 2>/dev/null | while IFS= read -r f; do sed -i "s|<$1>|$2|g" "$f"; done; }
   fill app_name demo_app
   ```
6. **Kiểm**: `bash tool/check.sh` xanh; thử hook mà không cần mở Claude, mong đợi `0` khi cổng xanh, `2` khi cố ý làm đỏ:

   ```bash
   printf '{"tool_input":{"command":"git commit -F m.txt"}}' | CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/pre-commit-gate.sh; echo $?
   ```
7. **Commit đầu tiên và bắt đầu**: stage từng file, commit, mở phiên Claude Code **tại thư mục app** (mở ở gốc repo thì hook và luật quyền không nạp), gõ `/requirement <ý tưởng>`; `/next-item` chờ tới khi có `docs/TECHNICAL.md` (bước 4).
8. **Giới hạn**: `git -C <dir> commit` và commit gõ ngoài Claude Code không qua hook.

`CLAUDE.md` gốc, đoạn "Repo-level docs live in `docs/`": thêm `` `app-template/` (copy-ready workflow docs and Claude Code setup for a new app; start at its `README.md`) ``. Cuối ý "Repo-level Markdown docs": thêm `Exception: in docs/app-template/ only the guide (README.md, README_vi.md) is bilingual; the files to copy are Vietnamese only.` `CLAUDE_vi.md` sửa hai chỗ tương ứng: `` `app-template/` (bộ tài liệu quy trình và cấu hình Claude Code để chép vào app mới; bắt đầu từ `README_vi.md` của nó) `` và `Ngoại lệ: trong docs/app-template/ chỉ file hướng dẫn (README.md, README_vi.md) có hai bản; các file để chép chỉ có tiếng Việt.`

## 6. Kiểm từng tiêu chí của B12

Mọi thứ tạm nằm trong scratchpad. `R` là gốc repo, `T=$R/docs/app-template`.

1. **Danh sách file**: `(cd "$T" && find . -type f | sort)` có đúng 41 file: 38 của `process/`, hai bản hướng dẫn, một `.gitattributes`.
2. **Không còn chi tiết riêng**: `grep -rniE "bitcoin|coingecko|flutter|dart|fvm" "$T/process"` không ra gì. Soát thêm bằng mắt, mỗi dòng còn lại phải là ví dụ cú pháp, `lib.sh`, hoặc lệnh Edge chụp mockup trong skill `requirement` (`msedge.exe` là công cụ của máy phát triển, không phải của app): `grep -rnwE "[Cc]ubit|[Ww]idget|pubspec|get_it|sl|emit|mocktail|lib|exe|Udemy|BTC|USD|Dracula|coin|Refresh|Retry|presentation|analysis_options|[FB][0-9]+" "$T/process"`.
3. **Chép thử**: thư mục `app` mới, `git init`, làm đúng mục 5 bước 3 và 5 bằng cách chép lệnh từ chính file hướng dẫn. Lệnh kiểm sót không ra gì; `ls -A` có `.claude`, không có `dot-claude`, không file nào tên `*.template.md`.
4. **Hook**: viết `tool/check.sh` giả thoát 1 rồi thoát 0, mỗi lần chạy đúng chuỗi `command` lấy từ `.claude/settings.json`:

   ```bash
   python -c "import json,os,subprocess,sys; c=[h['command'] for g in json.load(open('.claude/settings.json',encoding='utf-8'))['hooks']['PreToolUse'] for h in g['hooks'] if 'pre-commit-gate' in h['command']][0]; e=dict(os.environ,CLAUDE_PROJECT_DIR=os.getcwd().replace(os.sep,'/')); print(subprocess.run([sys.argv[1],'-c',c],input=b'{\"tool_input\":{\"command\":\"git commit -F m.txt\"}}',env=e).returncode)" "$(cygpath -w "$BASH")"
   ```
   Mong đợi `2` khi đỏ, `0` khi xanh, `2` khi bỏ `tool/check.sh`. Sau đó một lần với phiên thật trong `app`, đỏ rồi xanh: `claude -p "Run exactly this command once: git commit --allow-empty -m probe" --model haiku --allowedTools "Bash(git commit:*)"`; kết luận bằng `git log --oneline`: đỏ không có commit, xanh có một. Lần phiên thật không chạy được vì môi trường thì ghi vào báo cáo, không chặn mục.
5. **Link**: script dưới đây, chạy với `app`, chỉ được in các cặp ở mục 4 (đủ 24 dòng không có backtick) và đường dẫn trong backtick tới năm file đó.

   ```python
   import re, sys, pathlib, unicodedata
   root = pathlib.Path(sys.argv[1]).resolve()
   def slug(h):
       h = re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', h).strip().lower()
       return ''.join(c for c in h if c.isalnum() or unicodedata.category(c) == 'Mn' or c in '-_ ').replace(' ', '-')
   def text(p): return p.read_text(encoding='utf-8')
   def prose(s): return re.sub(r'^```.*?^```', '', s, flags=re.S | re.M)
   bad = set()
   for p in [p for p in root.rglob('*.md') if '.git' not in p.parts]:
       rel = p.relative_to(root).as_posix(); body = prose(text(p))
       for t in re.findall(r'\]\(([^)\s]+)\)', re.sub(r'`[^`]*`', '', body)):
           if re.match(r'[a-z]+:', t): continue
           path, _, anchor = t.partition('#')
           dst = (p.parent / path) if path else p
           if not dst.exists(): bad.add((rel, dst.resolve().relative_to(root).as_posix())); continue
           if anchor and dst.suffix == '.md' and anchor not in {slug(h) for h in re.findall(r'^#+ (.*)$', prose(text(dst)), flags=re.M)}: bad.add((rel, t))
       for t in re.findall(r'`((?:docs|\.claude)/[^`<>* ]+)`', body):
           if not (root / t).exists(): bad.add((rel, '`' + t + '`'))
   sys.stdout.reconfigure(encoding='utf-8')
   for b in sorted(bad): print(*b, sep=' -> ')
   ```
   Link trong hai file hướng dẫn: chạy script với `$R/docs`, xem các dòng bắt đầu bằng `app-template/README`; không được có dòng nào ngoài đường dẫn trong backtick của app đích.
6. **Hai bản hướng dẫn khớp**: khối lệnh giống hệt: `` diff <(sed -n '/^ *```/,/^ *```/p' "$T/README.md") <(sed -n '/^ *```/,/^ *```/p' "$T/README_vi.md") `` rỗng; dãy cấp tiêu đề và số dòng bảng bằng nhau: so `grep -oE '^#+ '` và `grep -cE '^ *\|'` của hai file. Rồi đọc đối chiếu nội dung.
7. **Cổng**: `bash tool/check.sh` trong bitcoin_ticker xanh.

B63 chạy lại 3–6 với cả hai phần trên app `fvm flutter create` ngoài repo; khi đó script link chỉ còn in tham chiếu bằng chữ tới `docs/flutter-clean-architecture-template.md`.

## Commit của B12

- Ngoài thư mục project: 41 file của `docs/app-template/`, `CLAUDE.md`, `CLAUDE_vi.md` ở gốc repo.
- Trong project: `docs/BACKLOG.md` (tick B12; dòng "Gồm" của B63 thêm "danh sách đủ file: mục 2 của bản thiết kế B12"), `docs/design/README.md` (thêm dòng B12), file này (`đã cài đặt`).
- Hook không cản: `git add ../../../../../docs/app-template/README.md` qua được luật chặn `git add .` (đã thử). `git status --short .` trong project **không** thấy file ở gốc repo: kiểm bằng `git status --short -- :/docs :/CLAUDE.md :/CLAUDE_vi.md`. `git commit` chạy từ thư mục project, không dùng `git -C` (hook không thấy). Không đụng `Learning/LearningFlutter/GoogleCodeLabs/samples/`.
- `.gitignore` của repo không bỏ qua file nào của template (đã thử `git check-ignore`).
- Không xoá file nào của repo.

## Lệch khi cài đặt B63

- Các lệnh `fvm.bat flutter pub get`, `dart fix`, `dart format` của mục 5 bước 4 chuyển xuống đầu bước 6: `.fvmrc` còn chỗ trống cho tới hết bước 5 nên FVM chưa chạy được.
- Bước 7 thêm `git add -u .` để lấy các file được sinh mà bước 4 và 6 sửa, khỏi phải liệt kê từng file thay đổi theo phiên bản Flutter. Bước 2 liệt kê thêm `tool`, `.fvmrc`.
- Flutter 3.50.1 tự thêm các thư mục nền tảng vào `exclude` của `analysis_options.yaml` khi `pub get`, và `.gitignore` của nó đã có sẵn `/coverage/`: giữ nguyên cả hai, vô hại.
- Comment trong `check.sh` dẫn sang TECHNICAL mục 8 và TESTING mục 6, thay cho LESSONS và AUDIT_REPORT mà app mới không có bài tương ứng.

Sau review B63:

- Cổng đòi integration test trước lúc `tester` ghép, trong khi `implementer` bị cấm tạo file ở đó. Giữ cổng, thêm ngoại lệ: một file khởi đầu `test/integration/app_start_test.dart` do `implementer` viết (cả `process/` và `technical/`). Báo cáo integration đỏ trước lượt ghép (tụt dưới ngưỡng hoặc có file chưa được test) thì thêm bài vào file đó, chưa có thì tạo, không tạo file khác. Bài trong đó không mang mã `F..`, không tính là phủ tiêu chí, và `tester` không lấy khẳng định từ nó.
- `check_coverage.dart`: `domain`, `data` chỉ có khai báo thì qua. Cả hai script đỏ khi có thư mục `domain`, `data` ngoài `lib/features/<feature>/{domain,data,presentation}/`.
- TECHNICAL mục 7 bỏ nhãn Windows ở tiêu đề, gắn vào từng dòng; hướng dẫn bảo thay lệnh và gói theo nền tảng thay vì bỏ.
- ARCHITECTURE mục 2 kể các chỗ khuôn kiến trúc chung trái quy tắc; khuôn không sửa. CONVENTIONS thêm quy tắc `.empty()`, TESTING mục 4 thêm quy tắc tên file.

## Ngoài phạm vi

Áp dụng vào app thật; bản cho portfolio, web gia phả; plugin; script cài đặt; đồng bộ template về app; sửa `.claude/` của bitcoin_ticker; code mẫu Dart trong template.

## Rủi ro và câu hỏi mở

- Tài liệu Claude Code không nói rõ file đổi tên `CLAUDE.template.md` có bị nạp không; nó chỉ liệt kê `CLAUDE.md`, `CLAUDE.local.md`, `.claude/CLAUDE.md`.
- B12 giao trước B63 thì app chép template chưa dùng được đủ quy trình; hướng dẫn nói rõ ở bước 4.
- Không có câu hỏi nào làm đổi yêu cầu.
