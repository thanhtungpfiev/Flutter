# Luồng làm việc — <app_name>

Tài liệu này mô tả một thay đổi đi từ ý tưởng đến bản phát hành qua những giai đoạn nào, vai trò nào làm, và điều kiện nào phải đạt mới được sang giai đoạn sau.

Người dùng tham gia ở **hai cổng**: duyệt yêu cầu ở đầu và chạy smoke test trên bản release ở cuối. Mọi giai đoạn ở giữa do AI làm và tự kiểm, chỉ dừng hỏi khi có điểm "Cần người dùng quyết"; sau mỗi mục, phiên chính gợi ý vài ca sanity để người dùng thử ngay nếu muốn (không bắt buộc).

Phần phụ thuộc công nghệ (lệnh, thư mục, quy tắc, đóng gói) nằm riêng: [TECHNICAL.md](TECHNICAL.md), [ARCHITECTURE.md](ARCHITECTURE.md), [CONVENTIONS.md](CONVENTIONS.md), [TESTING.md](TESTING.md) và checklist [AUDIT_CHECKLIST_TECHNICAL.md](AUDIT_CHECKLIST_TECHNICAL.md).

## 1. Vai trò

| Vai trò | Ai | Trách nhiệm | Tài liệu làm chủ |
| --- | --- | --- | --- |
| Chủ sản phẩm | **Người dùng** | Quyết định app làm gì; chấp nhận bản phát hành | `test-runs/` |
| Phân tích yêu cầu | Phiên chính (`/requirement`) | Hỏi, vẽ mockup khi cần, viết yêu cầu kiểm được, chia mục backlog | REQUIREMENTS, MANUAL_TEST, BACKLOG, `design/mockups/` |
| Kiến trúc sư | Agent `architect` | Cấu trúc chung, tech stack, quyết định xuyên suốt nhiều mục | ARCHITECTURE, CONVENTIONS |
| Giao diện | Agent `ui-designer` | Người dùng thấy gì và thao tác ra sao trong một mục | UI_GUIDELINES, phần "Giao diện" của `design/` |
| Thiết kế | Agent `designer` | Cách cài đặt một mục backlog | `design/` (trừ phần "Giao diện") |
| Lập trình | Agent `implementer`, `chore` | Code, test, tài liệu của chính thay đổi đó | code, unit test, CHANGELOG (mục "Chưa phát hành") |
| Kiểm thử | Agent `tester` | Viết integration test từ yêu cầu, độc lập với người cài đặt | thư mục integration test và end-to-end |
| Review | Agent `reviewer` | Soát **một commit** so với yêu cầu và thiết kế | — (chỉ đọc) |
| Tài liệu | Agent `doc-writer` | Soát **mọi tài liệu** so với code, sửa chỗ lệch | USER_MANUAL, README, phần số liệu của ARCHITECTURE |
| Audit | Agent `auditor` (`/audit`) | Soát **cả project** theo checklist | AUDIT_REPORT |
| Sửa bug | Phiên chính (`/fix-bug`) | Tái hiện, tìm nguyên nhân gốc, rút bài học | `bugs/`, LESSONS |
| Phát hành | Phiên chính (`/release`) | Đi qua các cổng cuối, đóng gói, gắn tag, đăng GitHub Release | CHANGELOG (mục phiên bản), `release-notes/` |

Bốn vai trò soát lỗi khác nhau về phạm vi và nhịp: kiểm thử theo từng tính năng, review theo từng commit, tài liệu và audit theo từng bản phát hành. Người soát không bao giờ là phiên đã viết ra thứ đang được soát.

## 2. Các giai đoạn

### Theo từng mục backlog (`/next-item`)

| # | Giai đoạn | Vai trò | Đầu ra | Cổng để đi tiếp |
| --- | --- | --- | --- | --- |
| 1 | Yêu cầu | Người dùng + phân tích | Dòng `F..` trong [REQUIREMENTS.md](REQUIREMENTS.md) và tiêu chí trong [requirements/](requirements/README.md), ca kiểm thử thủ công `ST-F..` tương ứng, mục `B..` trong [BACKLOG.md](BACKLOG.md); mockup đã chọn trong [design/mockups/](design/README.md#mockup) nếu đạt điều kiện ở mục 3.1a | **Người dùng duyệt** |
| 2 | Kiến trúc | `architect` — chỉ khi thay đổi đụng cấu trúc chung | Quyết định ghi trong [ARCHITECTURE.md](ARCHITECTURE.md) mục Quyết định thiết kế | Không mâu thuẫn yêu cầu phi chức năng |
| 3a | Giao diện | `ui-designer` — chỉ khi mục đụng giao diện (mục 3.3a) | Phần "Giao diện" của bản thiết kế; [UI_GUIDELINES.md](UI_GUIDELINES.md) nếu giá trị dùng chung đổi | Không còn điểm nào `chờ người dùng` |
| 3b | Cách cài đặt | `designer` | Bản thiết kế trong [design/](design/README.md) | Không vi phạm ARCHITECTURE và [CONVENTIONS.md](CONVENTIONS.md); phần "Giao diện" giữ nguyên; có mục "Điểm chạm cho test" khi mục qua giai đoạn 5 |
| 4 | Code | `implementer` hoặc `chore` | Code + test + tài liệu, một commit | `bash tool/check.sh` xanh (hook chặn commit nếu đỏ) |
| 5 | Kiểm thử độc lập | `tester` — chỉ cho mục `thiết kế + cài đặt` có yêu cầu `F..`; lượt viết song song với giai đoạn 4 (mục 3.5) | Integration test viết từ tiêu chí chấp nhận, một commit | Mọi tiêu chí có test xanh |
| 6 | Review | `reviewer` | Danh sách phát hiện | Không còn High hoặc Medium |

Thứ tự chạy là 3a → 3b → 2 → 4: `architect` soát bản thiết kế nên chạy sau 3b. Mục có giai đoạn 5 thì `tester` viết test cùng lúc với giai đoạn 4, rồi ghép và chạy sau khi giai đoạn 4 đã commit.

Sau giai đoạn 6, nếu mục có thay đổi người dùng thấy được, phiên chính **gợi ý sanity test**: vài ca của [MANUAL_TEST.md](MANUAL_TEST.md) để người dùng thử ngay trên bản chạy từ mã nguồn. Đây không phải cổng: mục đã xong và đã commit, người dùng thử lúc nào cũng được, ca không đạt thì thành bug theo mục 4.

### Theo từng bản phát hành (`/release`)

| # | Giai đoạn | Vai trò | Đầu ra | Cổng để đi tiếp |
| --- | --- | --- | --- | --- |
| 7 | Đồng bộ tài liệu | `doc-writer` | Tài liệu khớp code; commit nếu có chỗ lệch | Báo `KHỚP` hoặc đã sửa hết |
| 8 | Audit | `auditor` | [AUDIT_REPORT.md](AUDIT_REPORT.md) mới; phát hiện thành mục backlog | Không còn High hoặc Medium |
| 9 | Test end-to-end | Tự động | Kết quả test end-to-end trên nền tảng phát hành | Xanh |
| 10 | Build | Tự động: `bash tool/release.sh <phiên bản>` | Gói trong `dist/` (tên ở `docs/TECHNICAL.md` mục 7) kèm USER_MANUAL và release note song ngữ (`RELEASE_NOTES.md`, bản sao của `docs/release-notes/<phiên bản>.md`) | Build thành công |
| 11 | Smoke test | **Người dùng** | Một file kết quả trong [test-runs/](test-runs/README.md), mỗi ca của [MANUAL_TEST.md](MANUAL_TEST.md) một dòng | **Người dùng chấp nhận** |
| 12 | Phát hành | Phiên chính | Commit phiên bản, tag `<app_name>-v<phiên bản>`, GitHub Release dùng đúng gói và release note đã qua smoke test; bản có yêu cầu mới thì thêm commit đổi trạng thái các yêu cầu đó thành "Có từ <phiên bản>" trong REQUIREMENTS (người dùng duyệt) | Người dùng duyệt release note và đồng ý đẩy lên GitHub |

Bản chỉ sửa lỗi (tăng số cuối của phiên bản) được bỏ qua giai đoạn 8 nếu lần audit gần nhất chưa quá một bản phát hành.

## 3. Chi tiết

### 3.1 Yêu cầu

- Mỗi yêu cầu có mã `F<số>` và **tiêu chí chấp nhận kiểm được**: một người chưa đọc code vẫn nói được đạt hay không đạt.
- Viết ca kiểm thử thủ công `ST-F<số>-<số>` **ngay lúc này**, trước khi có code, theo đúng cấu trúc trong MANUAL_TEST (mục tiêu, ưu tiên, điều kiện trước, thao tác, kết quả mong đợi), ở trạng thái `Chờ <mã mục>`. Khi duyệt yêu cầu, người dùng đã thấy mình sẽ kiểm gì ở cuối.
- Yêu cầu phi chức năng phải có số đo, không dùng từ "nhanh", "an toàn".
- Chia thành mục backlog đủ nhỏ để làm trong một phiên và một commit.
- Yêu cầu đã duyệt chỉ đổi khi người dùng duyệt lại.

#### 3.1a Mockup

Vẽ mockup khi yêu cầu làm ít nhất một điều sau:

- thêm màn hình;
- đổi phong cách chung của app (bảng màu, hình khối, chất liệu), không phải một màu hay một chuỗi lẻ;
- có luồng nhiều bước: từ lúc bắt đầu tới lúc có kết quả, người dùng qua từ hai bước trở lên (mở một bảng rồi chọn là một bước).

Không đạt thì bỏ qua. Thay đổi giao diện nhỏ hơn dùng phác thảo ASCII ở mục 3.3a, lúc làm mục backlog; người dùng không thấy khác thì không cần cả hai.

- Chạy trong `/requirement`, sau khi hỏi xong và trước khi viết tiêu chí chấp nhận: phiên chính vẽ 2–3 mockup HTML bấm được, người dùng chọn một. Không dùng Figma.
- Mockup phải có gì, đặt tên và lưu ở đâu: [design/README.md](design/README.md#mockup).
- Mockup không thay mục 3.3a: mục backlog nào của yêu cầu đó đạt điều kiện 3.3a thì vẫn qua `ui-designer`.

### 3.2 Kiến trúc

Gọi `architect` khi thay đổi có ít nhất một trong các dấu hiệu:

- Một dấu hiệu nêu ở `docs/TECHNICAL.md` mục 5 (ví dụ thêm thư viện, nâng SDK, thêm feature, lần đầu đưa vào một loại hạ tầng).
- Bản thiết kế ghi "Ảnh hưởng kiến trúc: có".
- Phát hiện audit thuộc về cấu trúc.

Mỗi quyết định để lại một dòng trong bảng Quyết định thiết kế của ARCHITECTURE: quyết định, lý do, phương án đã loại. Điểm cần người dùng quyết (đổi hướng so với kết luận đã chấp nhận, thay đổi người dùng thấy được mà REQUIREMENTS không quy định) thì người điều phối hỏi người dùng và chờ trả lời trước khi sang giai đoạn Code. Mục Tech stack của ARCHITECTURE luôn khớp khoá dependency và phiên bản SDK đã ghim.

### 3.3 Thiết kế

#### 3.3a Giao diện

Gọi `ui-designer` khi mục làm ít nhất một điều sau, xét theo nội dung mục và yêu cầu `F..`, không theo nhãn:

- thêm màn hình hoặc thành phần giao diện;
- đổi bố cục, màu, hoặc chữ hiển thị;
- đổi luồng thao tác.

Người dùng không thấy khác gì (tái cấu trúc, chỉ đổi lớp dữ liệu hay nghiệp vụ mà không đổi chữ hiển thị, test, tài liệu, công cụ) thì không gọi, kể cả khi mục sửa file giao diện.

- Chạy sau khi yêu cầu được duyệt, trước mọi agent khác của mục. Nó tạo file thiết kế; `designer` viết tiếp vào file đó. Mục `cơ học` đạt điều kiện thì làm như `cài đặt`. Mục `cài đặt` không có 3b: file chỉ gồm dòng đầu và phần "Giao diện". Phần đó cần thư viện, state hay hạ tầng mới thì mục làm như `thiết kế + cài đặt`.
- Không thêm yêu cầu. Điểm người dùng thấy được mà REQUIREMENTS, nội dung mục backlog, mockup đã chọn (mục 3.1a) và UI_GUIDELINES đều chưa quyết thì đưa 2–3 phương án phác thảo; người điều phối hỏi và chờ trả lời trước khi giao agent kế tiếp.

#### 3.3b Cách cài đặt

- Chỉ cần cho mục loại `thiết kế + cài đặt`.
- Bản thiết kế theo mẫu ở [design/README.md](design/README.md), khoảng 60 dòng. Phần **Quyết định đáng chú ý** viết cho người dùng đọc lướt.
- Đọc [LESSONS.md](LESSONS.md) trước khi thiết kế.
- Thiết kế không được nới yêu cầu. Tiêu chí không khả thi thì dừng và quay lại giai đoạn 1.
- Mục qua giai đoạn 5 thì có thêm mục "Điểm chạm cho test": phần duy nhất của bản thiết kế mà `tester` được biết.

### 3.4 Code

- Theo [CONVENTIONS.md](CONVENTIONS.md) và [TESTING.md](TESTING.md). Test trước, code sau.
- Một mục backlog = một commit. Tài liệu của chính thay đổi đó sửa trong cùng commit: ARCHITECTURE (cấu trúc, bảng lỗi, bảng test), MANUAL_TEST (chuyển ca sang `Áp dụng`), BACKLOG (tick).
- Thay đổi người dùng nhìn thấy được: thêm một dòng vào mục "Chưa phát hành" của [CHANGELOG.md](CHANGELOG.md) và sửa [USER_MANUAL.md](USER_MANUAL.md) cho khớp.
- Bị chặn thì dừng và báo, không commit dở, không nới tiêu chí.

### 3.5 Kiểm thử độc lập

- Người cài đặt viết cả code lẫn unit test; hiểu sai một tiêu chí thì cả hai sai cùng hướng và cổng vẫn xanh. `tester` viết integration test từ REQUIREMENTS, **không đọc** unit test, thân hàm của code mới, hay bản thiết kế, trừ mục "Điểm chạm cho test" (tên, chữ ký, helper, chuỗi hiển thị đã chốt mà REQUIREMENTS không ghi) do người điều phối dán vào đề bài.
- Chỉ chạy cho tính năng mới (mục `thiết kế + cài đặt` có yêu cầu `F..`). Việc cơ học, sửa nhỏ và sửa bug không qua giai đoạn này.
- **Lượt viết**, song song với giai đoạn 4, bắt đầu khi thiết kế đã chốt và không còn điểm nào chờ người dùng. `tester` làm trong một git worktree tạo từ `HEAD`, nên test chưa xanh không làm đỏ cổng của `implementer`, và code mới không có ở đó để dẫn dắt nó. Test chưa biên dịch được là bình thường: lượt này chỉ format và phân tích tĩnh.
- Cổng đòi integration test ngay khi có code nghiệp vụ hoặc dữ liệu, trước lượt ghép. Báo cáo integration đỏ trước lượt ghép (tụt dưới ngưỡng hoặc có file chưa được test) thì `implementer` thêm bài vào file khởi đầu; chưa có file đó thì tạo; không tạo file khác. File integration test khởi đầu (tên ở `docs/TECHNICAL.md` mục 2) dựng app qua file dựng app và kiểm màn hình đầu. `tester` không dùng tên đó.
- **Lượt ghép**, sau khi `implementer` đã commit: `tester` chép file test sang cây chính, chạy, sửa lỗi của chính test, rồi kết luận. Từ lúc này mọi agent lại chạy lần lượt.
- Người điều phối tạo và dọn worktree; các bước ở skill `/next-item`. Không commit từ worktree: hook chạy cổng trên cây chính, nên cổng xanh không nói gì về worktree. Worktree của phiên đã chết chỉ dọn sau khi kiểm test đã ghép chưa.
- Yêu cầu mơ hồ lộ ra ở lượt viết: hỏi người dùng ngay; hai agent làm tiếp phần không dính tiêu chí đó, và `implementer` chưa commit tới khi có câu trả lời. Lượt ghép chỉ bắt đầu khi không còn tiêu chí nào chờ người dùng.
- Điểm chạm đổi lúc cài đặt: `implementer` sửa mục đó trong bản thiết kế, cùng commit; người điều phối gửi lại mục đó khi báo ghép.
- `tester` không sửa mã nguồn. Test đỏ vì code sai thì quay lại giai đoạn 4; vì yêu cầu mơ hồ thì quay lại giai đoạn 1 để người dùng làm rõ. Sau mỗi lần sửa code theo test, người điều phối tự chạy lại test và cổng.
- Quy tắc viết ở [TESTING.md](TESTING.md) mục 4 đến 6.

### 3.6 Review

- Soát theo thứ tự: đúng yêu cầu chưa → có lỗi logic không → test có kiểm hành vi thật không → có vi phạm kiến trúc, quy ước không → có thừa không → tài liệu có khớp không.
- Mức độ dùng thang của [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md). Cách xử lý:

  | Phát hiện | Xử lý |
  | --- | --- |
  | High, Medium | Sửa trong commit riêng `... Address review of <mục>`, rồi review lại |
  | Low nhỏ: câu chữ, comment, tài liệu, thêm một khẳng định vào test có sẵn; không đụng file phải hỏi | Sửa luôn trong cùng commit `Address review of <mục>` (có High/Medium thì gộp chung). Commit chỉ có Low thì **không review lại**: người điều phối tự kiểm diff và cổng. Việc này để cắt chuỗi "sửa chữ → review → lại sửa chữ" |
  | Low phải sửa file phải hỏi (`docs/TECHNICAL.md` mục 3) | Hỏi người dùng ngay trong phiên; đồng ý thì sửa như dòng trên, không thì ghi BACKLOG |
  | Cần thiết kế, ngoài phạm vi mục, hoặc lớn (quá khoảng nửa giờ) | Ghi thành mục mới cuối BACKLOG |

  Backlog dành cho tính năng, phát hiện audit và việc lớn; không mở mục cho từng câu chữ.

### 3.7 Đồng bộ tài liệu

- Người viết code cập nhật tài liệu của thay đổi mình làm; `doc-writer` bắt chỗ sót và chỗ lệch dần qua nhiều commit.
- Chuẩn là code và REQUIREMENTS. Tài liệu lệch thì sửa tài liệu; code lệch REQUIREMENTS là bug, không sửa tài liệu cho khớp bug.
- `doc-writer` không sửa REQUIREMENTS, AUDIT_REPORT, LESSONS và các quyết định trong ARCHITECTURE.

### 3.8 Audit

- Theo [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md), đi qua mọi mục, mỗi mục một dòng trong báo cáo.
- Tìm thứ chỉ lộ ra khi nhìn cả project: lệch dần khỏi kiến trúc, quy ước áp không đều, yêu cầu thiếu test hoặc thiếu ca kiểm thử thủ công, bài học đã hết đúng.
- Phát hiện High và Medium thành mục backlog và đi lại qua giai đoạn 3–6. Còn High hoặc Medium thì chưa phát hành.
- Cổng chất lượng không phải audit: `tool/check.sh` chỉ đo format, lint, test và độ phủ.

### 3.9 Test, build, smoke test, phát hành

- `/release` chạy lần lượt: cổng chất lượng → đồng bộ tài liệu → audit → end-to-end → tăng phiên bản trong file khai phiên bản và chuyển mục "Chưa phát hành" của CHANGELOG thành phiên bản mới → viết release note song ngữ từ mục đó → build → đóng gói → dừng chờ người dùng.
- Người dùng đọc release note của phiên bản (nó nằm trong gói nên cũng được kiểm), rồi chạy các ca đang áp dụng của MANUAL_TEST trên bản giải nén từ `dist/`, ghi kết quả vào file trong `test-runs/`.
- Đạt khi mọi ca ưu tiên Cao đạt và người dùng đã quyết định về từng ca Trung bình không đạt (MANUAL_TEST mục 4). Khi đó `/release tag` commit phiên bản và gắn tag; bản có yêu cầu mới thì sau tag thêm một commit đổi trạng thái các yêu cầu của bản đó thành "Có từ <phiên bản>" trong REQUIREMENTS, người dùng duyệt trước khi sửa. Ca Cao không đạt: mỗi ca là một bug theo mục 4, rồi build lại và chạy lại toàn bộ.
- Mỗi bản phát hành là một mục trong BACKLOG, trong đó smoke test là một dòng mang nhãn **người dùng**; việc đang chờ người dùng luôn nhìn thấy được ở đó.
- "Phát hành" dừng ở gói trong `dist/`, tag và GitHub Release (gói đính kèm và release note song ngữ Anh–Việt, đúng như bản đã smoke test). CHANGELOG là lịch sử cho người phát triển, không vào gói. Push và đăng release chỉ làm khi người dùng đồng ý. Luồng này không có trình cài đặt, ký số hay đưa lên chợ ứng dụng.

## 4. Luồng sửa bug

Dùng `/fix-bug`. Chi tiết và mẫu ghi chép ở [bugs/README.md](bugs/README.md).

1. **Ghi nhận**: mở một debug log trong `docs/bugs/`, ghi triệu chứng và cách tái hiện.
2. **Tái hiện bằng test**: viết test đỏ vì đúng triệu chứng đó. Chưa có test đỏ thì chưa sửa.
3. **Tìm nguyên nhân gốc** theo [Quy tắc điều tra](bugs/README.md#quy-tắc-điều-tra): ghi lại cả giả thuyết sai.
4. **Sửa**: thay đổi nhỏ nhất làm test xanh, gỡ ra thì test đỏ lại; cổng chất lượng xanh. Bug do thiết kế hoặc cấu trúc thì quay lại giai đoạn 2 hoặc 3.
5. **Rút bài học**: thêm một dòng vào [LESSONS.md](LESSONS.md) nếu agent sau cần biết. Máy kiểm được thì thêm lint hoặc test thay vì viết lời dặn.
6. **Bổ sung ca thủ công và CHANGELOG**: bug đã tới tay người dùng thì thêm hoặc siết một ca trong MANUAL_TEST và ghi một dòng **Sửa** trong CHANGELOG.
7. **Gợi ý sanity test**: ca đã bắt được bug (hoặc ca vừa thêm) cùng các ca khác của yêu cầu đó, để người dùng xác nhận trên bản chạy từ mã nguồn.

## 5. Model của từng vai trò

| Vai trò | Model | Agent |
| --- | --- | --- |
| Chốt yêu cầu, điều phối | Model của phiên chính | — |
| Điều tra bug (`/fix-bug`) | Model của phiên chính; nên là Opus, effort `high` | — |
| Kiến trúc | Opus, effort `xhigh` | `architect` |
| Giao diện, thiết kế, review, audit | Opus, effort `high` | `ui-designer`, `designer`, `reviewer`, `auditor` |
| Viết code và test theo thiết kế đã có; kiểm thử độc lập | Sonnet, effort `medium` | `implementer`, `tester` |
| Đồng bộ tài liệu | Sonnet, effort `low` | `doc-writer` |
| Đổi tên, chuyển file, tăng phiên bản | Haiku | `chore` |

Model và effort khai báo trong `.claude/agents/*.md`; đổi ở đó, không đổi trong đề bài. Riêng việc của phiên chính chạy bằng model người dùng đang chọn: chọn bằng `/model` và `/effort` trước khi gõ lệnh. Bug mà nguyên nhân đã rõ ngay thì Sonnet là đủ.

Nguyên tắc tiết kiệm token:

- Một mục backlog một phiên. Xong thì commit, phiên sau bắt đầu sạch.
- Trạng thái nằm trong file (BACKLOG, bản thiết kế, debug log), không nằm trong hội thoại.
- Agent chỉ đọc tài liệu cần cho giai đoạn của nó (bảng "Đọc gì, khi nào" trong [CLAUDE.md](../CLAUDE.md)).
- Việc lặp lại và tất định thì viết thành script trong `tool/`, không để model làm tay.
- Vai trò tốn kém (kiến trúc, giao diện, audit) chỉ gọi khi có dấu hiệu ở mục 3.2, đạt điều kiện ở mục 3.3a hoặc theo nhịp phát hành, không gọi cho mọi mục.

## 6. "Xong" nghĩa là gì

Một mục backlog xong khi đủ cả năm điều:

1. Mọi tiêu chí "Xong khi" của mục đều đạt, có lệnh và kết quả làm bằng chứng.
2. `bash tool/check.sh` xanh.
3. Với tính năng mới: mọi tiêu chí chấp nhận có integration test xanh do `tester` viết. Review không còn phát hiện High hoặc Medium.
4. Tài liệu bị ảnh hưởng đã cập nhật trong cùng commit, kể cả CHANGELOG và USER_MANUAL khi người dùng thấy được thay đổi.
5. Mục đã được tick trong BACKLOG.md.

Sanity test của người dùng không nằm trong năm điều trên: dòng `Sanity` chưa tick không làm mục "chưa xong".

Một bản phát hành xong khi mọi mục của nó xong, tài liệu khớp code, audit không còn High hoặc Medium, test end-to-end xanh, và file kết quả smoke test trong `test-runs/` có kết luận `ĐẠT`.
