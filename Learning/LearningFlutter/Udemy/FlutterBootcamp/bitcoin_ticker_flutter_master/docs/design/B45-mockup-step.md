# B45 — Thêm bước mockup bấm được vào `/requirement`

Yêu cầu: không có mã `F..`, tiêu chí là "Xong khi" của B45 trong BACKLOG.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không (chỉ tài liệu, agent, skill)

## Quyết định đáng chú ý

- **Mỗi thứ viết một chỗ**: điều kiện và thứ tự ở WORKFLOW mục 3.1a (mới); nội dung bắt buộc, tên file, nơi lưu ở `design/README.md` mục Mockup; các bước làm ở skill `/requirement`. File khác chỉ trỏ tới.
- **Hai điều kiện, hai lúc**: 3.1a xét **yêu cầu**, trước khi viết tiêu chí; 3.3a xét **từng mục backlog**, khi làm mục. Có mockup rồi, mục đạt 3.3a vẫn qua `ui-designer`.
- **Phiên chính vẽ**, vì đang nói chuyện với người dùng. Bản nháp nằm trong scratchpad; chỉ bản được chọn vào repo, cùng commit với yêu cầu.
- **Một trang cho mỗi hướng**: mọi cỡ cửa sổ hiện cùng lúc, một hàng nút đổi trạng thái cho tất cả. Đã loại cách xếp mọi cảnh nối nhau như F13: năm trạng thái nhân ba cỡ thì trang quá dài để so các hướng.
- **Sơ đồ luồng nằm trong chính file mockup**, nên được lưu cùng, không có file thứ hai để lệch.
- Mockup F13 giữ nguyên, không vẽ bù cảnh thiếu.

## Thay đổi theo file

Chữ trong khối là chữ cuối cùng, chép nguyên văn.

### `docs/WORKFLOW.md`

- Mục 1, dòng Phân tích yêu cầu: trách nhiệm thành "Hỏi, vẽ mockup khi cần, viết yêu cầu kiểm được, chia mục backlog"; tài liệu làm chủ thêm `design/mockups/`.
- Mục 2, dòng 1, cột Đầu ra: thêm vào cuối `; mockup đã chọn trong [design/mockups/](design/README.md#mockup) nếu đạt điều kiện ở mục 3.1a`.
- Mục 3.1: thêm vào cuối mục:

```markdown
#### 3.1a Mockup

Vẽ mockup khi yêu cầu làm ít nhất một điều sau:

- thêm màn hình;
- đổi phong cách chung của app (bảng màu, hình khối, chất liệu), không phải một màu hay một chuỗi lẻ;
- có luồng nhiều bước: từ lúc bắt đầu tới lúc có kết quả, người dùng qua từ hai bước trở lên (mở một bảng rồi chọn là một bước).

Không đạt thì bỏ qua. Thay đổi giao diện nhỏ hơn dùng phác thảo ASCII ở mục 3.3a, lúc làm mục backlog; người dùng không thấy khác thì không cần cả hai.

- Chạy trong `/requirement`, sau khi hỏi xong và trước khi viết tiêu chí chấp nhận: phiên chính vẽ 2–3 mockup HTML bấm được, người dùng chọn một. Không dùng Figma.
- Mockup phải có gì, đặt tên và lưu ở đâu: [design/README.md](design/README.md#mockup).
- Mockup không thay mục 3.3a: mục backlog nào của yêu cầu đó đạt điều kiện 3.3a thì vẫn qua `ui-designer`.
```

- Mục 3.3a, gạch đầu dòng cuối: "mà REQUIREMENTS, nội dung mục backlog và UI_GUIDELINES đều chưa quyết" thành "mà REQUIREMENTS, nội dung mục backlog, mockup đã chọn (mục 3.1a) và UI_GUIDELINES đều chưa quyết". Ba điều kiện của 3.3a giữ nguyên.

### `docs/design/README.md`

- Mẫu, dòng "Người dùng quyết": thêm vào cuối "; chỗ khác mockup và lý do, nếu yêu cầu có mockup".
- Mục Mockup: giữ đoạn đầu và dòng F13. Thêm giữa đoạn đầu và bảng:

```markdown
Khi nào vẽ: [WORKFLOW.md](../WORKFLOW.md) mục 3.1a. Mockup mới phải có:

- **Đầu trang**: mã và tên yêu cầu, ngày người dùng chọn, link tới REQUIREMENTS, những gì bấm thử được, chỗ nào là số giả.
- **Khung**: mỗi cỡ bố cục ở UI_GUIDELINES mục Cửa sổ một khung đúng px, khung nhỏ nhất đúng cỡ cửa sổ tối thiểu; hướng nào có thêm cỡ bố cục thì thêm khung. Nhiều màn hình thì mỗi màn hình đủ các khung. Bố cục chỉ gặp khi tăng cỡ chữ Windows thì để `ui-designer`.
- **Trạng thái**: một hàng link ở đầu trang đổi trạng thái của mọi khung cùng lúc: `#binh-thuong`, `#dang-tai`, `#loi`, `#chua-co-du-lieu`, `#du-lieu-cu`. Mở file kèm phần `#...` là vào thẳng trạng thái đó. Trạng thái không áp dụng vẫn có tên trong hàng, không bấm được, ghi `không áp dụng: <lý do>`; cỡ không áp dụng cũng ghi như vậy ở chỗ của khung.
- **Bấm được**: thao tác chính của yêu cầu chạy được trong từng khung, bằng số giả.
- **Luồng nhiều bước**: một sơ đồ luồng ngay dưới đầu trang, vẽ bằng HTML hoặc SVG trong chính file: ô là bước, mũi tên là thao tác, có cả nhánh huỷ và nhánh lỗi. Các bước cũng bấm qua được trong khung.

Ảnh `.png` chụp cả trang ở trạng thái bình thường. Mockup F13 có trước quy định này nên thiếu vài cảnh; không vẽ bù.
```

- Cột "Bản thiết kế" của yêu cầu mới ghi `chưa có`; `ui-designer` thay bằng link khi tạo bản thiết kế.

### `.claude/skills/requirement/SKILL.md`

- Mô tả: "hỏi, viết mục F.." thành "hỏi, vẽ mockup khi cần, viết mục F..".
- Chèn bước 5 sau bước 4; các bước 5, 6, 7 cũ thành 6, 7, 8:

```markdown
5. **Mockup**, chỉ khi yêu cầu đạt điều kiện ở `docs/WORKFLOW.md` mục 3.1a. Không đạt thì sang bước 6.
   - Đọc `docs/design/README.md` mục Mockup và `docs/UI_GUIDELINES.md`.
   - Vẽ 2–3 hướng khác nhau rõ về bố cục, phong cách hoặc luồng. Mỗi hướng một file `<tên-ngắn>-A.html`, `-B.html`, `-C.html` trong thư mục `mockup/` của scratchpad, không đặt trong repo. Tự mở từng trạng thái để kiểm trước khi đưa.
   - Đưa người dùng đường dẫn đầy đủ dạng `file:///C:/...` của từng file để mở bằng trình duyệt, mỗi hướng một câu về điểm mạnh và điểm yếu. Hỏi chọn bằng AskUserQuestion, hướng khuyên dùng đặt đầu.
   - Họ muốn chỉnh hoặc trộn các hướng: vẽ thành file mới với chữ cái kế tiếp, giữ các file cũ để so, rồi hỏi lại. Lặp tới khi họ chọn đúng một file.
   - Mockup làm lộ điểm chưa chốt thì hỏi như bước 3 trước khi viết tiêu chí.
```

- Bước 6 (cũ 5), thêm ý cuối:

```markdown
   - Có mockup: chép bản được chọn thành `docs/design/mockups/F<số>-<tên-ngắn>.html`, điền ngày chọn, chụp `.png` cùng tên, thêm dòng vào bảng Mockup của `docs/design/README.md`, và dẫn link cả hai file từ dòng `F..` (hoặc mục chi tiết của nó). Điều gì trong mockup là bắt buộc thì viết thành tiêu chí: mockup chỉ minh họa. Lệnh chụp, chiều cao tăng tới khi ảnh đủ cả trang; hai đường dẫn file là đường dẫn tuyệt đối dạng `D:/...`, không dùng `/d/...` (Edge báo `ERR_FILE_NOT_FOUND`):
     `"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless --disable-gpu --hide-scrollbars --user-data-dir="<scratchpad>/mockup/edge" --window-size=1345,<cao> --screenshot="<đường dẫn D:/... của file .png>" "file:///<đường dẫn D:/... của file .html>#binh-thuong"`
```

- Bước 7 (cũ 6): "danh sách mục backlog" thành "danh sách mục backlog, mockup đã chọn (nếu có)".
- Bước 8 (cũ 7), thay cả bước:

```markdown
8. Chỉ sau khi người dùng duyệt: stage từng file theo tên rồi commit với tiêu đề `Udemy bitcoin ticker Add requirement F<số>: <tên>`. Ba file ở bước 6; có mockup thì cùng commit đó thêm file `.html`, `.png` và `docs/design/README.md`. Xong thì xoá thư mục `mockup/` trong scratchpad, gồm cả các hướng không chọn. Người dùng dừng giữa chừng cũng xoá thư mục đó; file mockup đã chép vào repo thì hỏi trước khi xoá.
```

- "Không làm", dòng đầu thành: "Không thiết kế cách cài đặt, không viết code của app, không chọn package ở bước này. Mockup ở bước 5 là ngoại lệ duy nhất: nó cho người dùng chọn hướng, không quyết cách làm."

### `.claude/agents/ui-designer.md`

- Ranh giới: "`/requirement` chốt app phải làm gì" thành "`/requirement` chốt app phải làm gì, và hướng giao diện khi có mockup".
- Đọc trước, thêm vào cuối ý 1: "Yêu cầu có link mockup thì đọc cả file HTML: ảnh chỉ có trạng thái bình thường."
- Chỉ ghi, ý 2: thêm "và cột Bản thiết kế của bảng Mockup".
- Các bước, thêm vào cuối bước 1:

```markdown
   Yêu cầu có mockup: bố cục, phong cách, luồng, chữ và cách hiện từng trạng thái trong đó là người dùng đã chọn, không hỏi lại. Khi lệch nhau thì theo thứ tự: REQUIREMENTS, nội dung mục, bản thiết kế trước của cùng yêu cầu, mockup, UI_GUIDELINES. Trạng thái hoặc cỡ mà mockup không vẽ là chưa quyết.
```

- Bước 4, thêm vào cuối: "Số trong mockup không phải số đo: màu và tương phản, cỡ, ngưỡng đổi bố cục, bàn phím, cỡ chữ lớn vẫn phải tự đo hoặc quyết."
- Bước 5, thêm vào cuối: "Không theo được mockup thì chọn cách gần nhất và ghi ở "Người dùng quyết": `Khác mockup: <chỗ nào, vì sao>`. Chỉ hỏi khi REQUIREMENTS không buộc phải khác và người dùng sẽ thấy khác rõ: bố cục, luồng, mất phần tử, đổi hẳn sắc màu."

### `CLAUDE.md`, `docs/BACKLOG.md`

- Bảng tài liệu, sau dòng "Mẫu bản thiết kế": `| Mockup người dùng đã chọn, mockup phải có gì | [design/README.md](docs/design/README.md#mockup) |`.
- Bảng lệnh, dòng `/requirement`: "Chốt yêu cầu với người dùng: (mockup) → REQUIREMENTS + ca kiểm thử thủ công + mục backlog".
- BACKLOG: tick B45. Bảng Danh sách ở `design/README.md`: B45 thành `đã cài đặt`; dòng Trạng thái của file này cũng vậy.

Không sửa: `next-item` (trỏ tới 3.3a, điều kiện không đổi), `designer` và `reviewer` (theo phần "Giao diện", không theo mockup), `doc-writer` (đã soát mọi bảng của `design/README.md`), `auditor`, REQUIREMENTS (F13 đã có link).

## Kiểm chứng "Xong khi"

Không có test Dart và không qua `tester`: mục không có `F..`, không đổi `lib/`.

| Ý | Cách kiểm |
| --- | --- |
| Thống nhất về điều kiện | `git grep -n "luồng nhiều bước"`: định nghĩa chỉ ở WORKFLOW 3.1a (ngoài BACKLOG và file này); `git grep -n "3\.1a"`: skill, README của design và WORKFLOW cùng trỏ về đó |
| Thống nhất về thứ tự và nơi lưu | `git grep -n -i "mockup"`, đọc từng dòng: sau khi hỏi, trước tiêu chí; nháp ở scratchpad, bản chọn ở `docs/design/mockups/`. Số bước trong skill liền từ 1 tới 8 và mọi "bước N" trong đó trỏ đúng |
| Luồng cũ giữ nguyên | Đi thử trên giấy ba ca dưới, ghi kết quả vào báo cáo; `reviewer` làm lại độc lập |
| F13 mở được, không cần mạng | Hai lệnh dưới bảng |
| Chỉ đổi tài liệu; cổng xanh | `git diff HEAD~1 --stat -- lib test integration_test windows tool pubspec.yaml` rỗng; `bash tool/check.sh` |

| Ca đi thử | 3.1a | Luồng phải ra |
| --- | --- | --- |
| Đổi chu kỳ tự làm mới | không đạt | bước 4 → 6, commit ba file; 3.3a cũng không đạt |
| Đổi chữ trên nút `Retry` | không đạt | bước 4 → 6; khi làm mục thì đạt 3.3a, `ui-designer` như cũ |
| Thêm màn hình cài đặt | đạt | mockup → chọn → tiêu chí → duyệt → một commit sáu file → `ui-designer` đọc mockup |

F13, chạy ở gốc project. Lệnh đầu phải không ra gì. Lệnh sau chặn mọi tên miền rồi chụp; ảnh phải đủ năm cảnh như file `.png` trong repo:

```bash
grep -nE "https?://|url\(|@import|<link|src=|fetch\(|import\(" docs/design/mockups/F13-dracula-glass.html
"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless --disable-gpu --hide-scrollbars --user-data-dir="<scratchpad>/b45/edge" --host-resolver-rules="MAP * ~NOTFOUND" --window-size=1345,3133 --screenshot="<scratchpad>/b45/f13.png" "file:///<gốc project, dạng D:/...>/docs/design/mockups/F13-dracula-glass.html"
```

Đã chạy lúc thiết kế (2026-12-27): grep rỗng, ảnh đủ năm cảnh; cách đổi trạng thái bằng `#...` cũng chạy đúng với `file:///`. Edge in vài dòng lỗi của chính nó, không phải của trang. Xong thì xoá thư mục tạm.

## Ngoài phạm vi

- Vẽ bù cảnh thiếu của F13; làm thử `/requirement` với một yêu cầu thật; file khung mockup dùng lại, script chụp ảnh, agent mới; template của B12.

## Rủi ro và câu hỏi mở

- Lần dùng thật đầu tiên là yêu cầu kế tiếp đạt 3.1a; hàng nút trạng thái có thể phải chỉnh sau lần đó.
- Không có câu hỏi mở.
