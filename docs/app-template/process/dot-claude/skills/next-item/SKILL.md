---
name: next-item
description: Làm mục backlog kế tiếp (hoặc mục được chỉ định) của <app_name> qua các giai đoạn giao diện (khi cần), thiết kế, kiến trúc (khi cần), code, kiểm thử độc lập, review bằng các agent ui-designer, designer, architect, implementer, tester, reviewer, chore. Giai đoạn 2-6 của docs/WORKFLOW.md.
argument-hint: "[mã mục, ví dụ B01]"
disable-model-invocation: true
---

# Làm một mục backlog

Mục được chỉ định (để trống là mục chưa tick đầu tiên): $ARGUMENTS

Các mục chưa làm:

!`grep -n "^- \[ \]" docs/BACKLOG.md | head -5 || true`

Trạng thái cây làm việc:

!`git status --short . | head -10 || true`

Bạn là người điều phối. Bạn không tự viết code của mục; bạn giao việc, kiểm kết quả, và quyết định đi tiếp hay dừng. Làm **đúng một** mục rồi dừng.

## Các bước

1. **Chọn mục.** Đọc toàn bộ nội dung mục đó trong `docs/BACKLOG.md`. Cây làm việc phải sạch; nếu không, dừng và hỏi người dùng. Cây sạch rồi thì chạy `git worktree list`: còn thư mục `wt-<mã>` nằm dưới `Temp/claude/` là của phiên đã chết; worktree khác thì để nguyên. Trước khi dọn (cách dọn ở ý **Dọn worktree** của bước 5), tìm trong `git log` commit `Add integration tests for <mã>` hoặc `Fix <mã> to meet acceptance tests`. Có: dọn. Không có mà mục `<mã>` đã tick: dừng, báo người dùng, đề nghị làm nốt bước 5 và 6 của mục đó từ worktree này: giao `tester` mới kèm đường dẫn `<wt-project>` của nó; test ở đó chưa đủ tiêu chí thì chạy lại lượt viết trong worktree trước khi ghép. Mục chưa tick: nói rõ file test nào sẽ bị bỏ (`git -C <wt> status --short`) rồi mới dọn.
2. **Phân loại** theo nhãn của mục:
   - `cơ học` → giao agent `chore`, bỏ qua bước 3, 5 và 6.
   - `cài đặt` → bỏ qua bước 3 và 5.
   - `thiết kế + cài đặt` hoặc `thiết kế` → làm đủ. Mục không có yêu cầu `F..` (chỉ đổi quy trình, tài liệu, công cụ) thì bỏ bước 5 và ý **Song song** của bước 4.
   - Mục phát hành (`Phát hành <phiên bản>`) → dừng, đề nghị người dùng chạy `/release`. Dòng có nhãn **người dùng** thì không làm thay và không tick khi họ chưa báo kết quả. Dòng `Sanity` chưa tick của mục trước không chặn mục này: nhắc một câu rồi làm tiếp.
   Mục chưa có tiêu chí "Xong khi" hoặc yêu cầu `F..` chưa được duyệt: dừng, đề nghị người dùng chạy `/requirement`.
   Rồi xét điều kiện ở `docs/WORKFLOW.md` mục 3.3a, nhãn nào cũng vậy. Đạt thì làm ý **Giao diện** của bước 3 trước; nhãn `cơ học` khi đó làm như `cài đặt`. Không đạt thì đi đúng luồng của nhãn. Nói kết luận một câu cho người dùng.
3. **Giao diện và thiết kế.**
   - **Giao diện** (chỉ khi đạt điều kiện ở bước 2). Giao agent `ui-designer` với mã mục và nhãn, trước mọi agent khác. Báo cáo ghi `CẦN NGƯỜI DÙNG QUYẾT`: dừng **trước khi giao `designer`** (mục không qua `designer` thì trước khi giao `implementer`), trình phác thảo các phương án, đề xuất, lý do, và chờ trả lời. Họ chọn đúng đề xuất thì bạn đổi `chờ người dùng` thành `người dùng chọn <phương án>, <ngày>`; chọn khác thì giao lại `ui-designer`. Câu trả lời làm đổi một tiêu chí thì bạn sửa REQUIREMENTS và ca `ST-F..` liên quan trong MANUAL_TEST theo lời người dùng ngay lúc này. File thiết kế không còn chữ `chờ người dùng` thì `git add` file đó làm mốc. Sau khi `designer` xong, `git diff -- <file thiết kế>` không được đổi dòng nào của phần "Giao diện"; có đổi thì giao lại. Phần "Giao diện" ghi ràng buộc cần thư viện, state hay hạ tầng mới thì mục đi tiếp như `thiết kế + cài đặt`, nhãn nào cũng vậy.
   - **Thiết kế** (chỉ nhãn `thiết kế + cài đặt`, `thiết kế`, hoặc mục đi tiếp như vậy theo ý trên). Giao agent `designer` với mã mục. Đọc bản thiết kế nó viết. Nếu có câu hỏi mở làm đổi yêu cầu: dừng và hỏi người dùng.
   - **Kiến trúc.** Bản thiết kế ghi `Ảnh hưởng kiến trúc: có`, hoặc mục có dấu hiệu ở `docs/WORKFLOW.md` mục 3.2: giao agent `architect` soát bản thiết kế và cập nhật `docs/ARCHITECTURE.md`. Nó yêu cầu sửa thì giao lại `designer` một lần; vẫn chưa đạt thì dừng và báo người dùng. Thay đổi của `architect` chưa commit, đi cùng commit cài đặt.
   - **Cần người dùng quyết.** Báo cáo của `designer` hoặc `architect` có mục "Cần người dùng quyết", hoặc `architect` đổi hướng so với một kết luận đã chấp nhận trước đó, hoặc thay đổi người dùng thấy được mà REQUIREMENTS không quy định (chỗ lưu file, thông báo mới…; điểm đã có trong phần "Giao diện" thì không hỏi lại): dừng **trước khi giao `implementer`**. Trình từng điểm cho người dùng (các phương án, đề xuất và lý do) và chờ họ trả lời. Họ chọn khác đề xuất thì giao lại đúng agent đã viết tài liệu đó sửa cho khớp.
   - Còn lại: tóm tắt phần "Quyết định đáng chú ý" và quyết định kiến trúc (nếu có) cho người dùng trong vài dòng rồi đi tiếp, không chờ duyệt.
4. **Code.** Giao agent `implementer` với mã mục và đường dẫn bản thiết kế; nếu `architect` hoặc `ui-designer` đã sửa tài liệu (ARCHITECTURE, UI_GUIDELINES), hoặc bạn đã sửa REQUIREMENTS, MANUAL_TEST ở bước 3, thì nói rõ những file đó phải vào cùng commit. Mục không qua `designer` mà có file thiết kế chỉ gồm phần "Giao diện" thì nói rõ: như vậy là đủ, phần còn lại làm theo tiêu chí của mục. Khi nó báo xong, tự kiểm: `git log -1 --stat -- .`, cây làm việc sạch (trừ tài liệu bạn vừa sửa theo câu trả lời ở ý **Song song**), `bash tool/check.sh` xanh. Không tin báo cáo khi chưa kiểm.

   **Song song**, chỉ khi mục có bước 5. Mục khác bỏ qua ý này.
   - Bắt đầu khi bước 3 đã xong hẳn: không còn điểm chờ người dùng, `architect` không còn yêu cầu sửa, bản thiết kế có mục "Điểm chạm cho test" (thiếu thì giao lại `designer`).
   - Tạo worktree, chạy từ thư mục app. `<wt>` là `<scratchpad>/wt-<mã mục>`, viết đường dẫn đầy đủ dạng `C:/...`; `<wt-project>` là `<wt>/` nối với kết quả của `git rev-parse --show-prefix`:
     ```bash
     git worktree add --detach <wt> HEAD
     cp -r docs/REQUIREMENTS.md docs/requirements docs/MANUAL_TEST.md <wt-project>/docs/
     ```
     Rồi trong `<wt-project>` chạy lệnh chuẩn bị cây (`docs/TECHNICAL.md` mục 1). Hai file và một thư mục trên phải chép vì bước 3 có thể đã sửa mà chưa commit. Không chép file nào khác, nhất là bản thiết kế.
   - Lấy mục điểm chạm: `sed -n '/^## Điểm chạm cho test/,/^## /{/^## /!p}' <file thiết kế>`.
   - Giao `implementer` (đề bài như trên, thêm: `tester` đang viết test song song; báo cáo integration đỏ trước lượt ghép (tụt dưới ngưỡng hoặc có file chưa được test) thì `implementer` thêm bài vào file khởi đầu; chưa có file đó thì tạo; không tạo file khác; tên file khởi đầu ở `docs/TECHNICAL.md` mục 2) và `tester` trong **cùng một lượt**, cả hai chạy nền. Đề bài của `tester`: "lượt viết", mã mục, mã yêu cầu `F..`, đường dẫn `<wt-project>`, và nguyên văn mục điểm chạm. **Không** đưa đường dẫn bản thiết kế, không tóm tắt cách cài đặt. Giữ mã agent của cả hai để nhắn tiếp bằng SendMessage.
   - Trong lúc hai agent chạy, bạn không sửa gì trong cây chính, trừ tài liệu sửa theo câu trả lời ở ý kế tiếp.
   - `tester` báo `YÊU CẦU MƠ HỒ` ở lượt viết:
     1. Nhắn `implementer`: tiêu chí nào đang chờ người dùng, làm tiếp phần còn lại, **chưa commit**, xong phần đó thì báo `CHỜ YÊU CẦU`. Nhắn `tester`: viết tiếp phần còn lại.
     2. Hỏi người dùng ngay, kèm hai cách hiểu, không đợi agent nào.
     3. Có câu trả lời: sửa file của yêu cầu đó trong `docs/requirements/`, chép lại sang worktree. Câu trả lời làm đổi thiết kế thì chờ `implementer` dừng rồi giao `designer` sửa trước. Sau đó nhắn cả hai câu trả lời (`tester` sửa test theo đó rồi báo `CHỜ GHÉP` lại); chỗ cần đổi trong ca `ST-F..` thì ghi vào lời nhắn để `implementer` sửa MANUAL_TEST và đưa cả REQUIREMENTS vào commit của nó.
     4. `implementer` đã commit trước khi nhận lời nhắn: bạn tự sửa cả REQUIREMENTS và MANUAL_TEST. Vẫn chép REQUIREMENTS sang worktree, vẫn nhắn `tester` câu trả lời, và giao `designer` nếu thiết kế phải đổi. Test theo câu trả lời sẽ cho thấy code có phải sửa không; các file vừa sửa vào commit kế tiếp của mục.
   - `implementer` bị chặn: `tester` cứ viết xong rồi đợi. Quay lại thiết kế thì giữ worktree; REQUIREMENTS đổi theo thì chép lại sang worktree và nhắn `tester` như ý 3 ở trên. Dừng hẳn mục thì `TaskStop` agent còn chạy, dọn worktree, và nói với người dùng rằng test chưa ghép đã bỏ.
   - `tester` chết hoặc im ở lượt viết: nhắn nó một lần; không được thì giao `tester` mới với cùng đề bài, cùng worktree, dặn đọc file nó đã viết ở đó.
   - `implementer` chết: giao `implementer` mới với cùng đề bài, dặn đọc `git status` và `git diff` dở dang trước khi làm; giữ nguyên worktree của `tester`.
5. **Kiểm thử độc lập (lượt ghép).** Đợi đủ ba điều: commit của `implementer` đã qua phần tự kiểm ở bước 4; không còn tiêu chí nào chờ người dùng; và `tester` đã báo `CHỜ GHÉP`, nếu từng có câu hỏi thì là lần báo sau khi nó nhận câu trả lời. Lấy lại mục điểm chạm bằng lệnh ở bước 4, rồi nhắn `tester`: "lượt ghép", mã commit, đường dẫn cây chính, nguyên văn mục điểm chạm **dù có đổi hay không**, và tài liệu nào bạn đã sửa mà chưa commit. Từ đây chỉ một agent chạy một lúc.
   - **Dọn worktree** ngay khi `tester` báo kết luận, kết luận nào cũng vậy, vì test đã nằm trong cây chính: `git worktree remove --force <wt>`, rồi `git worktree list` phải không còn `wt-<mã mục>`. Lệnh báo thư mục đang bị giữ thì xoá thư mục đó bằng một lần gọi `rm -rf` riêng, rồi `git worktree prune`.
   - `tester` chết hoặc im ở lượt ghép: nhắn nó một lần; không được thì xem `git status` và `git diff` của thư mục mã nguồn, hoàn lại phần mã nguồn nó phá tạm (code đã commit nên `git restore <file>` được), rồi giao `tester` mới, kèm đường dẫn `<wt-project>`, nói rõ file test nào đã chép sang cây chính và nó được làm tiếp trên các file đó.
   - `tester` báo trùng tên file: xem file trong cây chính là của ai (`git log -- <file>`), rồi cho ghi đè hoặc bảo đặt tên khác.
   - `ĐẠT`: nó đã commit test; sang bước 6.
   - `CODE SAI`: file test đỏ đang nằm trong cây chính, chưa commit. Giao `implementer` sửa code cho các test đó xanh (không sửa test, trừ khi chỉ ra được test sai so với REQUIREMENTS) và commit cả hai, cùng tài liệu chưa commit của mục và dòng của file test đó trong bảng test ở `docs/ARCHITECTURE.md` mục 9: `<commit_prefix> Fix <mã mục> to meet acceptance tests`. Sau mỗi lần `implementer` sửa, bạn tự kiểm: chạy các file test đó (lệnh test một file, `docs/TECHNICAL.md` mục 1) và `bash tool/check.sh`; đã commit và xanh thì sang bước 6. Tối đa hai vòng; vẫn chưa đạt thì dừng và báo người dùng.
   - `YÊU CẦU MƠ HỒ`: file test nằm trong cây chính, chưa commit. Dừng, trình hai cách hiểu cho người dùng; họ chọn rồi thì sửa file của yêu cầu đó trong `docs/requirements/` (và ca `ST-F..` liên quan), giao `designer` nếu thiết kế phải đổi, rồi nhắn `tester` sửa test theo câu trả lời và kết luận lại.
   - Chạy lại bước này sau review (bước 6): không có worktree, `tester` sửa test thẳng trong cây chính sau commit của `implementer`.
6. **Review.** Giao agent `reviewer` với khoảng commit của mục (cài đặt, test, sửa) và mã mục.
   - Xử lý phát hiện theo bảng ở `docs/WORKFLOW.md` mục 3.6. Tóm tắt:
     - Low nhỏ (câu chữ, comment, tài liệu, thêm khẳng định vào test có sẵn; không đụng file phải hỏi): giao `implementer` (mục `cơ học` thì `chore`) sửa luôn trong commit `<commit_prefix> Address review of <mã mục>`. Commit chỉ có Low thì **không review lại**: tự kiểm `git show --stat`, diff, cây sạch, cổng xanh.
     - Low phải sửa file phải hỏi (`docs/TECHNICAL.md` mục 3): hỏi người dùng ngay; đồng ý thì sửa như trên, không thì ghi backlog.
     - Chỉ ghi mục mới cuối `docs/BACKLOG.md` khi phát hiện cần thiết kế, ngoài phạm vi mục, hoặc lớn.
   - `ĐẠT`: xử lý Low như trên, rồi sang bước 7.
   - `CẦN SỬA`: giao lại `implementer` danh sách High và Medium (kèm các Low nhỏ), yêu cầu một commit riêng `<commit_prefix> Address review of <mã mục>`. Có phát hiện thiếu phần "Giao diện" thì chạy ý **Giao diện** của bước 3 trước (kể cả hỏi người dùng), rồi mới giao `implementer` sửa code theo phần đó cùng các phát hiện còn lại; file thiết kế và mọi tài liệu đã sửa ở bước 3 vào cùng commit đó. Tiêu chí chấp nhận có đổi và mục có qua `tester` thì chạy lại bước 5 trước khi review lại; test cũ của `tester` khẳng định tiêu chí đã đổi sẽ đỏ và chặn commit, nên trong trường hợp này `implementer` được sửa đúng những khẳng định đó theo REQUIREMENTS mới. Rồi review lại. Tối đa hai vòng; vẫn chưa đạt thì dừng và báo người dùng.
7. **Gợi ý sanity test.** Bỏ qua bước này nếu mục không đổi gì người dùng thấy được (không đụng thư mục mã nguồn, hoặc chỉ tái cấu trúc). Ngược lại, chọn ca trong `docs/MANUAL_TEST.md`:
   - mọi ca `ST-F..` của yêu cầu mà mục này cài đặt hoặc sửa;
   - thêm ca của yêu cầu khác nếu commit đụng code dùng chung với nó (xem `git show --stat` của các commit của mục: lớp, màn hình mà yêu cầu khác cũng đi qua). Không quá 5 ca; nếu thấy cần nhiều hơn thì chọn theo ưu tiên Cao trước. Không bao giờ chọn `ST-NF-01`.
   Xếp các ca đã chọn theo thứ tự của bảng ở `docs/MANUAL_TEST.md` mục 5 (thứ tự chạy, gom theo trạng thái mạng), không theo mã hay theo mức liên quan, để ca trước để lại đúng điều kiện trước của ca sau và người dùng bật/tắt mạng ít lần nhất.
   Thêm ngay dưới mục trong `docs/BACKLOG.md` một dòng `  - [ ] **người dùng** — Sanity: <các mã ca, theo thứ tự chạy>` và commit riêng file đó: `<commit_prefix> Suggest sanity cases for <mã mục>`. Không chờ người dùng chạy.
8. **Báo cáo** cho người dùng: mục đã làm, các commit, kết quả cổng, kết quả kiểm thử độc lập, phát hiện review và cách xử lý, mục kế tiếp là gì. Kết thúc bằng phần sanity: lệnh chạy app (`docs/TECHNICAL.md` mục 1), bảng các ca gợi ý theo thứ tự chạy (thứ tự, mã, tên, mạng, vì sao chọn ca này) kèm các bước chuyển giữa hai ca nếu có (ví dụ "tắt mạng trước ca 3"), và lời nhắc rằng đây là tuỳ chọn, báo lại kết quả thì phiên chính tick dòng `Sanity`, ca không đạt thì chạy `/fix-bug <mã ca>`.

## Quy tắc

- Một cây làm việc chỉ có một agent ghi tại một thời điểm, nên agent chạy lần lượt. Ngoại lệ duy nhất: lượt viết của `tester` chạy song song với `implementer`, vì nó ở worktree riêng (bước 4).
- Đề bài giao cho agent phải tự đủ: mã mục, đường dẫn file cần đọc, dữ kiện đã biết, tiêu chí xong. Agent không thấy hội thoại này.
- Agent báo bị chặn: không tự làm thay bằng cách nới tiêu chí. Tìm nguyên nhân; nếu là vấn đề của yêu cầu hay thiết kế thì quay lại đúng giai đoạn đó.
- Không push. Không gắn tag.
