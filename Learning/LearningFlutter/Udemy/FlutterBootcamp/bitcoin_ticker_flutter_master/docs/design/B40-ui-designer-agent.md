# B40 — Thêm agent `ui-designer`

Yêu cầu: không có mã `F..`, tiêu chí là "Xong khi" của B40 trong BACKLOG.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không (chỉ tài liệu, agent, skill; không đụng `lib/`, `windows/`, `tool/`, package)

## Quyết định đáng chú ý

- **Điều kiện gọi viết một chỗ**: WORKFLOW mục 3.3a. Xét theo nội dung mục, không theo nhãn. File khác chỉ trỏ tới.
- **Không đánh lại số giai đoạn**: giai đoạn 3 tách thành 3a (Giao diện) và 3b (Cách cài đặt). Mọi chỗ đang ghi "giai đoạn 3", "2-6", "7-12", "mục 3.2", "mục 3.6" vẫn đúng.
- **Thứ tự**: `ui-designer` → hỏi người dùng nếu cần → `designer` → (`architect`) → `implementer`. CLAUDE.md đang ghi `architect` trước `designer`, trái với `/next-item`; sửa theo `/next-item`.
- **Nhãn vẫn quyết phần còn lại**: mục `cài đặt` đụng giao diện thì qua `ui-designer` rồi thẳng tới `implementer`, không thêm `designer` hay `tester`. Mục `cơ học` đụng giao diện thì làm như `cài đặt`, vì `chore` không được đổi hành vi.
- **Chỉ hỏi thứ thật sự mới**: thứ đã có trong REQUIREMENTS hoặc UI_GUIDELINES thì dùng lại, không hỏi.
- **Model**: Opus, effort `high` như `reviewer`. Đã loại `xhigh`: phạm vi là một màn hình, không phải cả app.
- Đã loại: thêm nhãn "cần ui-designer" vào BACKLOG (nơi thứ hai để lệch với điều kiện); đánh số lại 1–13 (phải sửa `/release`, `/next-item`, B18 và nhiều câu trong WORKFLOW).

## Thay đổi theo file

| File | Sửa |
| --- | --- |
| `.claude/agents/ui-designer.md` | mới, mục dưới |
| `docs/UI_GUIDELINES.md` | mới, mục dưới |
| `docs/WORKFLOW.md` | Mục 1: thêm dòng `Giao diện \| Agent ui-designer \| Người dùng thấy gì và thao tác ra sao trong một mục \| UI_GUIDELINES, phần "Giao diện" của design/` trước dòng Thiết kế; dòng Thiết kế: `design/` (trừ phần "Giao diện"). Mục 2: dòng 3 thành 3a, 3b và một câu về thứ tự. Mục 3.3: tách 3.3a, 3.3b. Mục 5: dòng "Review, audit" thành "Giao diện, review, audit", thêm `ui-designer`; câu "Vai trò tốn kém" thêm giao diện và mục 3.3a |
| `.claude/skills/next-item/SKILL.md` | Mô tả, bước 2, 3, 4 (mục dưới) |
| `.claude/agents/designer.md` | Đọc trước, ý 3: thêm UI_GUIDELINES khi bản thiết kế có phần "Giao diện". Cách làm, thêm: "File thiết kế đã có phần "Giao diện" thì viết tiếp vào file đó và làm theo; không sửa, không xoá phần này. Không làm được hoặc mâu thuẫn: dừng và báo. Mục đạt điều kiện ở WORKFLOW mục 3.3a mà chưa có phần đó: dừng và báo." Đầu ra: tạo file và dòng Danh sách **nếu chưa có**; cập nhật trạng thái và "Ảnh hưởng kiến trúc" ở dòng đầu |
| `.claude/agents/reviewer.md` | Đọc, ý 2: thêm UI_GUIDELINES. Soát, ý 1 thêm: "Có phần "Giao diện": đối chiếu từng trạng thái, chuỗi, màu, số đo với code, và UI_GUIDELINES với code; lệch là Medium. Mục đạt điều kiện ở WORKFLOW mục 3.3a mà không có phần đó: Medium, người điều phối gọi bổ sung `ui-designer`." |
| `.claude/agents/doc-writer.md` | Bảng Soát gì, thêm dòng: `docs/UI_GUIDELINES.md` so với màu, cỡ chữ, khoảng cách, chuỗi lỗi trong `lib/` và cỡ cửa sổ trong `windows/runner/`; giá trị lệch thì sửa theo code |
| `docs/design/README.md` | Câu đầu, mẫu (mục dưới), dòng B40 thành `đã cài đặt` |
| `CLAUDE.md` | Bảng đọc: "Màu, cỡ chữ, khoảng cách, mẫu thông báo lỗi đang có" → UI_GUIDELINES. Dòng `/next-item`: (`ui-designer`) → `designer` → (`architect`) → `implementer` hoặc `chore` → (`tester`) → `reviewer` → gợi ý sanity |
| `README.md` | Bảng Tài liệu: thêm UI_GUIDELINES (`doc-writer` soát bảng này đủ file) |
| `docs/BACKLOG.md` | Câu nhãn, thêm sau "rồi `tester`": "Mục đụng giao diện (điều kiện ở WORKFLOW mục 3.3a) qua `ui-designer` trước, nhãn nào cũng vậy; khi đó `cơ học` làm như `cài đặt`." Tick B40 |

Không sửa: `architect`, `implementer`, `tester`, `chore`, `auditor`, các skill `requirement`, `release`, `audit`, `fix-bug`, ARCHITECTURE, AUDIT_CHECKLIST. Đã grep: không chỗ nào trong đó sai đi vì thay đổi này. `implementer` vốn làm theo bản thiết kế và dừng khi thiếu; sửa bug "quay lại giai đoạn 3" tự gồm 3a.

### WORKFLOW, chữ cần thêm

Mục 2, thay dòng 3:

```markdown
| 3a | Giao diện | `ui-designer` — chỉ khi mục đụng giao diện (mục 3.3a) | Phần "Giao diện" của bản thiết kế; [UI_GUIDELINES.md](UI_GUIDELINES.md) nếu giá trị dùng chung đổi | Không còn điểm nào `chờ người dùng` |
| 3b | Cách cài đặt | `designer` | Bản thiết kế trong [design/](design/README.md) | Không vi phạm ARCHITECTURE và [CONVENTIONS.md](CONVENTIONS.md); phần "Giao diện" giữ nguyên |
```

Dưới bảng: "Thứ tự chạy là 3a → 3b → 2 → 4: `architect` soát bản thiết kế nên chạy sau 3b."

```markdown
#### 3.3a Giao diện

Gọi `ui-designer` khi mục làm ít nhất một điều sau, xét theo nội dung mục và yêu cầu `F..`, không theo nhãn:

- thêm màn hình hoặc widget;
- đổi bố cục, màu, hoặc chữ hiển thị;
- đổi luồng thao tác.

Người dùng không thấy khác gì (tái cấu trúc, chỉ đổi `data` hay `domain`, test, tài liệu, công cụ) thì không gọi, kể cả khi mục sửa file trong `presentation/`.

- Chạy sau khi yêu cầu được duyệt, trước mọi agent khác của mục. Nó tạo file thiết kế; `designer` viết tiếp vào file đó. Mục `cài đặt` không có 3b: file chỉ gồm dòng đầu và phần "Giao diện".
- Không thêm yêu cầu. Điểm người dùng thấy được mà cả REQUIREMENTS lẫn UI_GUIDELINES chưa có thì đưa 2–3 phương án phác thảo; người điều phối hỏi và chờ trả lời trước khi giao agent kế tiếp.
```

"#### 3.3b Cách cài đặt" giữ nguyên bốn gạch đầu dòng hiện có của mục 3.3.

### `/next-item`

- **Mô tả**: "giao diện (khi cần), thiết kế, kiến trúc (khi cần), code, …"; thêm `ui-designer` vào danh sách agent. "Giai đoạn 2-6" giữ nguyên.
- **Bước 2**, thêm sau danh sách nhãn: "Rồi xét điều kiện ở `docs/WORKFLOW.md` mục 3.3a, nhãn nào cũng vậy. Đạt thì làm ý **Giao diện** của bước 3 trước; nhãn `cơ học` khi đó làm như `cài đặt`. Không đạt thì đi đúng luồng của nhãn. Nói kết luận một câu cho người dùng."
- **Bước 3**, ý đầu tiên:

```markdown
   - **Giao diện** (chỉ khi đạt điều kiện ở bước 2). Giao agent `ui-designer` với mã mục và nhãn, trước mọi agent khác. Báo cáo ghi `CẦN NGƯỜI DÙNG QUYẾT`: dừng **trước khi giao `designer`** (mục không qua `designer` thì trước khi giao `implementer`), trình phác thảo các phương án, đề xuất, lý do, và chờ trả lời. Họ chọn đúng đề xuất thì bạn đổi `chờ người dùng` thành `người dùng chọn <phương án>, <ngày>`; chọn khác thì giao lại `ui-designer`. Câu trả lời làm đổi chữ của một tiêu chí thì sửa REQUIREMENTS theo lời người dùng ngay lúc này, vì `tester` chỉ đọc file đó. File thiết kế không còn chữ `chờ người dùng` thì `git add` file đó làm mốc. Sau khi `designer` xong, `git diff -- <file thiết kế>` không được đổi dòng nào của phần "Giao diện"; có đổi thì giao lại.
```

- Câu "Thiết kế. Giao agent `designer`…" hiện có thành ý thứ hai, ghi rõ chỉ cho nhãn `thiết kế + cài đặt`, `thiết kế`. Ý "Cần người dùng quyết" của `designer`, `architect` giữ nguyên.
- **Bước 4**: "nếu `architect` đã sửa tài liệu" thành "nếu `architect` hoặc `ui-designer` đã sửa tài liệu (ARCHITECTURE, UI_GUIDELINES, REQUIREMENTS)".

### `ui-designer.md`

```yaml
name: ui-designer
description: Quyết định giao diện của một mục backlog bitcoin_ticker trước khi thiết kế cách cài đặt - bố cục theo cỡ cửa sổ, đủ trạng thái, câu chữ, màu và tương phản, bàn phím, cỡ chữ lớn. Chỉ gọi khi mục đạt điều kiện ở docs/WORKFLOW.md mục 3.3a, trước designer. Làm chủ docs/UI_GUIDELINES.md. Không viết code, không thêm yêu cầu, không quyết định kiến trúc.
model: opus
effort: high
tools: Read, Grep, Glob, Bash, Write, Edit
color: purple
```

- **Ranh giới** (mở đầu): `/requirement` chốt app phải làm gì; bạn chốt người dùng thấy gì và thao tác ra sao; `designer` chốt code làm thế nào; `architect` chốt cấu trúc chung. Cần package, state hay hạ tầng mới thì ghi là ràng buộc cho `designer`, không tự chọn.
- **Đọc**: mục backlog, `F..` và REQUIREMENTS mục 1; UI_GUIDELINES; AUDIT_CHECKLIST mục 6; ARCHITECTURE mục 4, 5; LESSONS; `docs/design/README.md` và bản thiết kế liên quan; `lib/main.dart`, `lib/features/*/presentation/`; hằng cỡ cửa sổ trong `windows/runner/`.
- **Chỉ ghi**: `docs/design/<mã mục>-<tên-ngắn>.md` (dòng đầu, phần "Giao diện"), dòng của mục trong Danh sách, `docs/UI_GUIDELINES.md`. Không commit; đi cùng commit cài đặt. Dòng đầu: trạng thái `nháp` nếu còn `designer`, `đã chốt` nếu không; "Ảnh hưởng kiến trúc: chưa xét".
- **Các bước**:
  1. Liệt kê những gì REQUIREMENTS đã quy định: giữ nguyên, không hỏi lại. Mâu thuẫn hoặc không làm được thì dừng và báo.
  2. Quyết đủ sáu mặt của mẫu "Giao diện"; mặt nào không đổi thì ghi "không đổi".
  3. Dùng lại giá trị của UI_GUIDELINES. Chữ mới hoặc đổi màu: tương phản từ 4,5:1 (mức của F12), ghi cả màu nền và tỉ lệ.
  4. Đo hoặc tính, không ước lượng. Cần chạy thì chép `lib/`, `pubspec.*`, `.fvmrc` sang thư mục tạm ngoài repo, viết bài dò ở đó, xong thì xoá.
  5. Điểm phải hỏi (WORKFLOW mục 3.3a): viết phần "Giao diện" theo đề xuất và đánh dấu `chờ người dùng`.
  6. Giá trị dùng chung thêm hoặc đổi: sửa UI_GUIDELINES.
- **Báo cáo cuối**: dòng đầu `KHÔNG CẦN HỎI` hoặc `CẦN NGƯỜI DÙNG QUYẾT`; đường dẫn file; quyết định trong ba đến năm dòng; giá trị đã đổi trong UI_GUIDELINES; mục **Cần người dùng quyết** (mỗi điểm: 2–3 phương án có phác thảo ASCII, đề xuất, lý do); lỗi giao diện đã thấy ngoài phạm vi.

### Mẫu phần "Giao diện" (`docs/design/README.md`)

Đặt sau "Quyết định đáng chú ý". Dòng đầu của mẫu thêm giá trị `chưa xét`. Câu đầu file thêm: "Mục đụng giao diện (WORKFLOW mục 3.3a) thì `ui-designer` tạo file và viết phần "Giao diện" trước, kể cả mục `cài đặt`."

```markdown
## Giao diện
Chỉ khi mục đụng giao diện. `ui-designer` viết, agent khác không sửa. Khoảng 25 dòng; giá trị đã có thì trỏ tới UI_GUIDELINES.
- Bố cục: ở cửa sổ tối thiểu, ở ngưỡng đổi bố cục, ở cỡ mở app. Phác thảo ASCII khi thêm hoặc dời phần tử.
- Trạng thái:
  | Trạng thái (bình thường, đang tải, rỗng, lỗi, dữ liệu cũ) | Thấy gì | Bấm được gì |
  | --- | --- | --- |
- Chữ: nguyên văn mọi chuỗi mới hoặc đổi.
- Màu: mã màu, màu nền, tỉ lệ tương phản.
- Bàn phím: thứ tự Tab, phím kích hoạt, focus nằm đâu sau thao tác.
- Cỡ chữ lớn (tới 225%): cái gì phải đọc trọn, cái gì được rút gọn.
- Người dùng quyết: từng điểm, `chờ người dùng` hoặc `người dùng chọn <phương án>, <ngày>`; phương án đã loại.
```

## UI_GUIDELINES: dàn ý và giá trị

Mở đầu hai câu: ghi giao diện **đang có**, `ui-designer` làm chủ; đổi giá trị trong code thì sửa ở đây cùng commit. Rồi năm mục: Màu, Cỡ chữ, Khoảng cách, Cửa sổ, Thông báo lỗi. Cột Nguồn trong file đó ghi tên file, **không ghi số dòng** (số dòng trôi). Dưới đây `page` = `price_screen.dart`, `card` = `crypto_card.dart`, `main` = `lib/main.dart`, `remote` = `coin_rate_remote_data_source.dart`. "theme" là giá trị của `ThemeData.dark()` (`main:31`), không có trong code app; đo ngày 2026-12-25 với `material_ui` 1.14.0, nâng package thì đo lại.

| Màu | Giá trị | Tương phản | Nguồn |
| --- | --- | --- | --- |
| Nền màn hình | `Colors.white` `#FFFFFF` | — | `main:33` |
| Thẻ: nền; chữ | `Colors.lightBlueAccent` `#40C4FF`; `Colors.white` | 1,99:1 | `card:20`; `card:30` |
| Thanh chọn loại tiền: nền; chữ; chữ khi tắt | `Colors.lightBlue` `#03A9F4`; `#E6E0E9`; trắng 38% | 2,03:1; tắt 1,42:1 | `page:116`; theme |
| `AppBar`: nền; tên app và nhãn giờ; nhãn giờ cảnh báo | `#141218`; `#E6E0E9`; `Colors.amber` `#FFC107` | 14,35:1; 11,41:1 | theme; `page:68` |
| Nút Refresh; khi tắt | `#CAC4D0`; `#E6E0E9` 38% | 10,91:1 | theme |
| Thanh tiến trình: phần chạy; rãnh | `#D0BCFF`; `#4A4458` | — | theme |
| SnackBar: nền; chữ; `Retry` | `#E6E0E9`; `#322F35`; `#6750A4` | 10,17:1; 4,97:1 | theme |
| Danh sách loại tiền: nền; chữ | `#141218`; `#E6E0E9` | 14,35:1 | theme |

| Cỡ chữ (Segoe UI, theme) | Giá trị | Nguồn |
| --- | --- | --- |
| Dòng giá trên thẻ | 20 | `card:30` |
| Nhãn giờ | 11, giãn chữ 0, khoảng dòng 1,1 | `page:69`, `page:70`, `page:73` |
| Tên app; loại tiền; SnackBar và `Retry` | 22; 16; 14 | theme |

| Khoảng cách, cửa sổ (px logic) | Giá trị | Nguồn |
| --- | --- | --- |
| Lề ngoài thẻ | 18 trái, trên, phải; 0 dưới; cộng 4 mỗi phía của `Card` | `card:18`; theme |
| Đệm trong thẻ; bo góc; độ nổi | dọc 15, ngang 28; 10; 5 | `card:26`; `card:23`; `card:21` |
| `AppBar` | 60 = thanh 56 + tiến trình 4 | theme; `page:85`, `page:89` |
| Thanh chọn loại tiền | cao 150, đệm dưới 30, sát đáy | `page:113`, `page:115`, `page:99` |
| Cỡ mở app | 1280 × 720, tính cả khung cửa sổ | `windows/runner/main.cpp:29` |
| Cỡ tối thiểu | 350 × 470, chỉ vùng nội dung | `windows/runner/flutter_window.cpp:13`, `:14` |
| Nhãn giờ tách hai dòng | cửa sổ hẹp hơn 420 × cỡ chữ Windows | `page:51`–`53` |
| Nội dung cao hơn cửa sổ | cả màn hình cuộn, không tràn | `page:94`–`97` |

**Thông báo lỗi**: SnackBar ở đáy, chữ là `Failure.message`, nút `Retry` (`page:28`–`34`). Mỗi lúc một thanh (`page:26`); không tự ẩn, mất khi một lần tải bắt đầu (`page:22`); lần tự làm mới lỗi thì không hiện (`page:24`), chỉ nhãn giờ đổi màu. Câu ngắn, nói điều đã xảy ra hoặc việc nên làm, không dấu chấm cuối, không chi tiết kỹ thuật (CONVENTIONS mục 3). Khi nào ra câu nào: trỏ tới ARCHITECTURE mục 5.

| Chuỗi | Nguồn |
| --- | --- |
| `No internet connection` | `remote:27` |
| `Request timed out` | `remote:81` |
| `Too many requests, try again in a minute` | `remote:59` |
| `Failed to load coin rates` | `remote:28` |
| `Unexpected response from CoinGecko` | `remote:32` |
| `Unsupported coin: …` (chỉ khi cấu hình sai, có test chặn) | `remote:133` |

Không ghi `primaryColor` (`main:32`): đổi sang màu khác thì ảnh chụp bốn trạng thái (chưa có giá, đang tải, lỗi, mở danh sách) không đổi điểm ảnh nào. Không ghi `Could not save settings` (`coin_rate_local_data_source.dart:47`): không bao giờ lên màn hình.

## Kiểm chứng "Xong khi"

Không có test tự động và không qua `tester`: mục không có `F..` và không đổi `lib/`.

| Ý | Cách kiểm |
| --- | --- |
| Thống nhất về điều kiện gọi | `git grep -n "đổi luồng thao tác"` chỉ ra WORKFLOW và file thiết kế này; `git grep -n "3\.3a"` ra WORKFLOW, BACKLOG, `next-item`, `ui-designer`, `designer`, `reviewer`, `design/README.md` |
| Thống nhất về thứ tự | `git grep -n "ui-designer"`, đọc từng dòng: luôn trước `designer`, `architect` sau `designer` |
| Số cũ còn đúng | `git grep -nE -e "[Gg]iai đoạn [0-9]" -e "mục 3\.[0-9]"`: mọi tham chiếu có từ trước vẫn trỏ đúng chỗ |
| Giá trị UI_GUIDELINES khớp code | Mở từng `file:dòng` ở trên. Dòng "theme": bài dò như bước 4 của `ui-designer`, dựng `MyApp`, đọc màu và cỡ chữ của `RenderParagraph`, `Material.color`; thanh tiến trình đọc điểm ảnh |
| Không đổi giao diện; cổng xanh | `git diff HEAD~1 --stat -- lib test windows tool pubspec.yaml` rỗng; `bash tool/check.sh` |

**Đi thử trên giấy**, chỉ đọc các file đã sửa, ghi kết quả vào báo cáo; `reviewer` làm lại độc lập:

| Mục | Điều kiện 3.3a | Luồng phải ra |
| --- | --- | --- |
| B38 (nhãn giờ, `thiết kế + cài đặt`) | đạt: đổi bố cục, màu, chữ | `ui-designer` tạo `B38-price-time.md`, hai điểm `chờ người dùng` (tách dòng hay bỏ chữ; màu cảnh báo) → dừng hỏi → `designer` viết tiếp, không đụng "Giao diện" → `implementer` → `tester` → `reviewer` đối chiếu "Giao diện" |
| B26 (rào chắn tag của `tool/release.sh`, `cài đặt`) | không đạt: chỉ đổi công cụ | `implementer` → `reviewer`, như trước B40; không có file thiết kế |
| Giả định: đổi tên app trên `AppBar`, `cơ học` | đạt: đổi chữ hiển thị | làm như `cài đặt`: `ui-designer` → (hỏi) → `implementer` → `reviewer` |

## Ngoài phạm vi

- Sửa giao diện hay độ tương phản hiện có; dùng thử agent trên một mục thật; nhãn "thử nghiệm" (thuộc B12); thêm mục vào AUDIT_CHECKLIST.

## Rủi ro và câu hỏi mở

- **Câu hỏi mở, không chặn B40**: chữ trên thẻ giá (1,99:1) và trên thanh chọn loại tiền (2,03:1) thấp hơn nhiều so với mức 4,5:1 mà F12 đặt cho nhãn giờ. B40 chỉ ghi số thật. Đề xuất mở một yêu cầu riêng bằng `/requirement`; đó cũng có thể là lần đầu dùng `ui-designer`.
- Agent mới có thể chưa hiện trong phiên đang mở: mở phiên mới trước khi dùng.
- `git diff` chỉ giữ được mốc nếu người điều phối nhớ `git add` file thiết kế. Quên thì `reviewer` vẫn đối chiếu phần "Giao diện" với code, nhưng không biết nó đã bị sửa.

## Điều chỉnh sau review

Khác với các mục trên:

- `ui-designer` gọi bổ sung khi review thấy thiếu phần "Giao diện" (`/next-item` bước 6); quyết từ yêu cầu, không chép code.
- Điều yêu cầu chỉ cho phép hoặc không làm được thì đưa phương án; chỉ `BỊ CHẶN` khi không phương án nào đạt. Nội dung mục backlog cũng tính là đã quy định.
- Đổi chuỗi trong `data/` cũng đạt 3.3a. Phần "Giao diện" cần package, state hay hạ tầng mới thì mục làm như `thiết kế + cài đặt`.
- Đổi tiêu chí theo lời người dùng thì sửa cả ca `ST-F..`; `implementer` được báo khi file thiết kế chỉ có "Giao diện".
- Sửa thêm `architect.md` (trái thứ tự 3b → 2) và thêm nền `AppBar` khi cuộn vào UI_GUIDELINES.
