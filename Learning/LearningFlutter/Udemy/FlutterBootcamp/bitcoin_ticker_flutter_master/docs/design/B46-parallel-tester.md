# B46 — `tester` viết integration test song song với `implementer`

Yêu cầu: không có mã `F..`, tiêu chí là "Xong khi" của B46 trong BACKLOG.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không (chỉ tài liệu, agent, skill)

## Quyết định đáng chú ý

- **Hai lượt của `tester`**: lượt viết chạy cùng lúc với `implementer`, trong worktree riêng; lượt ghép chạy trong cây chính, sau khi `implementer` đã commit. Chỉ lượt viết là song song.
- **Phiên chính tạo và dọn worktree**, đặt trong scratchpad, tạo từ `HEAD` dạng detached. `tester` không commit trong đó. Phiên chết giữa chừng thì lần `/next-item` sau xử lý: chỉ dọn ngay khi test đã ghép, và không bỏ test chưa ghép của mục đã tick.
- **Bản thiết kế không có trong worktree** vì chưa commit, nên `tester` khó đọc nhầm; nó vẫn mở được cây chính bằng đường dẫn ngoài worktree, việc đó chỉ có quy tắc trong `tester.md` chặn. Phiên chính dán nguyên văn mục "Điểm chạm cho test" vào đề bài.
- **Worktree chỉ để viết, format và analyze, không chạy test**: đường dẫn ở đó quá dài, `flutter test` hỏng. Test chạy lần đầu ở lượt ghép.
- **`YÊU CẦU MƠ HỒ` giữa chừng**: hỏi người dùng ngay. Cả hai agent làm tiếp phần không dính tiêu chí đó; `implementer` chưa commit tới khi có câu trả lời. Đã loại dừng hẳn (bỏ phí phần không liên quan) và làm tới cùng (commit một cách hiểu đoán mò).
- **Điểm chạm đổi lúc cài đặt**: `implementer` sửa mục đó trong bản thiết kế, phiên chính luôn gửi lại mục đó khi báo ghép. Không cần báo giữa chừng, vì trước lúc ghép test chưa gặp code mới.

## Trình tự mới, từ sau bước 3 của `/next-item`

| Lúc | Phiên chính | `implementer` (cây chính) | `tester` |
| --- | --- | --- | --- |
| Thiết kế đã chốt, không còn điểm chờ người dùng | Tạo worktree, giao hai agent trong một lượt | Unit và widget test, code, tài liệu | Viết test trong worktree |
| `implementer` báo xong | Tự kiểm commit, cây sạch, cổng | Nghỉ | Viết nốt, báo `CHỜ GHÉP` |
| Đủ cả hai, không còn tiêu chí chờ người dùng | Nhắn `tester`: mã commit, mục điểm chạm hiện tại | Nghỉ | Chép test sang cây chính, chạy, sửa lỗi của chính test, kết luận |
| Có kết luận | Dọn worktree, xử lý kết luận | Sửa nếu `CODE SAI` | Nghỉ |
| Test đã xanh và đã commit | Giao `reviewer` | | |

Chỉ dòng đầu là song song. Mục `cài đặt`, `cơ học`, mục không có `F..`, sửa bug và sửa theo review vẫn lần lượt, không có worktree.

## Điều đã kiểm trên máy (2026-12-27)

| Điều | Kết quả |
| --- | --- |
| Tạo worktree trong scratchpad | 2,5 giây, 2472 file, 85 MB; `.fvmrc` có sẵn; `.dart_tool` thiếu, `fvm.bat flutter pub get` tạo lại trong 5 giây |
| Sau `pub get` | Ba file sinh ra trong `windows/flutter/` hiện `M` trong worktree. Không chép về cây chính |
| Test dùng widget chưa có | `dart format` chạy được; `flutter analyze <file>` chỉ báo đúng các tên còn thiếu |
| `flutter test` trong worktree | Hỏng: `Could not write file ... ink_sparkle.frag.spirv`, đường dẫn 265 ký tự. Bản chép của project ở đường dẫn ngắn hơn (183 ký tự) thì xanh |
| Hook khi `git commit` từ worktree | Kiểm **cây chính**: worktree đang đỏ format mà lệnh vẫn được chạy (thử bằng `--dry-run`) |
| Cổng ở cây chính khi worktree cũng chạy Flutter | Xanh, 86 giây so với 81 giây khi chạy một mình; giới hạn của hook là 300 giây |
| Ghép test (lần thử trọn vẹn) | `analyze` file test trong worktree sạch; chép sang cây chính, `flutter test` ở đó: `+5: All tests passed!`; gỡ worktree xong chỉ còn cây chính |
| Dọn | `git worktree remove` bị từ chối vì có file chưa commit; thêm `--force` thì sạch, `git worktree list` chỉ còn cây chính |

## Thay đổi theo file

Chữ trong khối là chữ cuối cùng, chép nguyên văn.

### `docs/WORKFLOW.md`

- Mục 2, dòng 3b, cột Đầu ra, thêm vào cuối: `; có mục "Điểm chạm cho test" khi mục qua giai đoạn 5`.
- Mục 2, dòng 5, cột Vai trò: "`tester` — chỉ cho mục `thiết kế + cài đặt`" thành "`tester` — chỉ cho mục `thiết kế + cài đặt` có yêu cầu `F..`; lượt viết song song với giai đoạn 4 (mục 3.5)".
- Mục 2, câu "Thứ tự chạy là...", thêm vào cuối: "Mục có giai đoạn 5 thì `tester` viết test cùng lúc với giai đoạn 4, rồi ghép và chạy sau khi giai đoạn 4 đã commit."
- Mục 3.3b, thêm gạch đầu dòng: "Mục qua giai đoạn 5 thì có thêm mục "Điểm chạm cho test": phần duy nhất của bản thiết kế mà `tester` được biết."
- Mục 3.5, thay cả mục:

```markdown
### 3.5 Kiểm thử độc lập

- Người cài đặt viết cả code lẫn unit test; hiểu sai một tiêu chí thì cả hai sai cùng hướng và cổng vẫn xanh. `tester` viết integration test từ REQUIREMENTS, **không đọc** unit test, thân hàm của code mới, hay bản thiết kế, trừ mục "Điểm chạm cho test" (tên, chữ ký, helper, chuỗi hiển thị đã chốt mà REQUIREMENTS không ghi) do người điều phối dán vào đề bài.
- Chỉ chạy cho tính năng mới (mục `thiết kế + cài đặt` có yêu cầu `F..`). Việc cơ học, sửa nhỏ và sửa bug không qua giai đoạn này.
- **Lượt viết**, song song với giai đoạn 4, bắt đầu khi thiết kế đã chốt và không còn điểm nào chờ người dùng. `tester` làm trong một git worktree tạo từ `HEAD`, nên test chưa xanh không làm đỏ cổng của `implementer`, và code mới không có ở đó để dẫn dắt nó. Test chưa biên dịch được là bình thường: lượt này chỉ format và analyze.
- **Lượt ghép**, sau khi `implementer` đã commit: `tester` chép file test sang cây chính, chạy, sửa lỗi của chính test, rồi kết luận. Từ lúc này mọi agent lại chạy lần lượt.
- Người điều phối tạo và dọn worktree; các bước ở skill `/next-item`. Không commit từ worktree: hook chạy cổng trên cây chính, nên cổng xanh không nói gì về worktree. Worktree của phiên đã chết chỉ dọn sau khi kiểm test đã ghép chưa.
- Yêu cầu mơ hồ lộ ra ở lượt viết: hỏi người dùng ngay; hai agent làm tiếp phần không dính tiêu chí đó, và `implementer` chưa commit tới khi có câu trả lời. Lượt ghép chỉ bắt đầu khi không còn tiêu chí nào chờ người dùng.
- Điểm chạm đổi lúc cài đặt: `implementer` sửa mục đó trong bản thiết kế, cùng commit; người điều phối gửi lại mục đó khi báo ghép.
- `tester` không sửa `lib/`. Test đỏ vì code sai thì quay lại giai đoạn 4; vì yêu cầu mơ hồ thì quay lại giai đoạn 1 để người dùng làm rõ. Sau mỗi lần sửa code theo test, người điều phối tự chạy lại test và cổng.
- Quy tắc viết ở [TESTING.md](TESTING.md) mục 4 đến 6.
```

### `.claude/skills/next-item/SKILL.md`

- Bước 1, thêm vào cuối: "Cây sạch rồi thì chạy `git worktree list`: còn thư mục `wt-<mã>` nằm dưới `Temp/claude/` là của phiên đã chết; worktree khác thì để nguyên. Trước khi dọn (cách dọn ở ý **Dọn worktree** của bước 5), tìm trong `git log` commit `Add integration tests for <mã>` hoặc `Fix <mã> to meet acceptance tests`. Có: dọn. Không có mà mục `<mã>` đã tick: dừng, báo người dùng, đề nghị làm nốt bước 5 và 6 của mục đó từ worktree này: giao `tester` mới kèm đường dẫn `<wt-project>` của nó; test ở đó chưa đủ tiêu chí thì chạy lại lượt viết trong worktree trước khi ghép. Mục chưa tick: nói rõ file test nào sẽ bị bỏ (`git -C <wt> status --short`) rồi mới dọn."
- Bước 2, dòng "`thiết kế + cài đặt` hoặc `thiết kế` → làm đủ.", thêm: "Mục không có yêu cầu `F..` (chỉ đổi quy trình, tài liệu, công cụ) thì bỏ bước 5 và ý **Song song** của bước 4."
- Bước 4: đoạn đang có chỉ thêm ngoại lệ cho "cây làm việc sạch": tài liệu vừa sửa theo câu trả lời ở ý **Song song**. Thêm ngay sau đoạn đó:

````markdown
   **Song song**, chỉ khi mục có bước 5. Mục khác bỏ qua ý này.
   - Bắt đầu khi bước 3 đã xong hẳn: không còn điểm chờ người dùng, `architect` không còn yêu cầu sửa, bản thiết kế có mục "Điểm chạm cho test" (thiếu thì giao lại `designer`).
   - Tạo worktree, chạy từ thư mục project. `<wt>` là `<scratchpad>/wt-<mã mục>`, viết đường dẫn đầy đủ dạng `C:/...`; `<wt-project>` là `<wt>/` nối với kết quả của `git rev-parse --show-prefix`:
     ```bash
     git worktree add --detach <wt> HEAD
     cp docs/REQUIREMENTS.md docs/MANUAL_TEST.md <wt-project>/docs/
     (cd <wt-project> && fvm.bat flutter pub get)
     ```
     Hai file phải chép vì bước 3 có thể đã sửa mà chưa commit. Không chép file nào khác, nhất là bản thiết kế.
   - Lấy mục điểm chạm: `sed -n '/^## Điểm chạm cho test/,/^## /{/^## /!p}' <file thiết kế>`.
   - Giao `implementer` (đề bài như trên, thêm: `tester` đang viết test song song) và `tester` trong **cùng một lượt**, cả hai chạy nền. Đề bài của `tester`: "lượt viết", mã mục, mã yêu cầu `F..`, đường dẫn `<wt-project>`, và nguyên văn mục điểm chạm. **Không** đưa đường dẫn bản thiết kế, không tóm tắt cách cài đặt. Giữ mã agent của cả hai để nhắn tiếp bằng SendMessage.
   - Trong lúc hai agent chạy, bạn không sửa gì trong cây chính, trừ tài liệu sửa theo câu trả lời ở ý kế tiếp.
   - `tester` báo `YÊU CẦU MƠ HỒ` ở lượt viết:
     1. Nhắn `implementer`: tiêu chí nào đang chờ người dùng, làm tiếp phần còn lại, **chưa commit**, xong phần đó thì báo `CHỜ YÊU CẦU`. Nhắn `tester`: viết tiếp phần còn lại.
     2. Hỏi người dùng ngay, kèm hai cách hiểu, không đợi agent nào.
     3. Có câu trả lời: sửa `docs/REQUIREMENTS.md`, chép lại sang worktree. Câu trả lời làm đổi thiết kế thì chờ `implementer` dừng rồi giao `designer` sửa trước. Sau đó nhắn cả hai câu trả lời (`tester` sửa test theo đó rồi báo `CHỜ GHÉP` lại); chỗ cần đổi trong ca `ST-F..` thì ghi vào lời nhắn để `implementer` sửa MANUAL_TEST và đưa cả REQUIREMENTS vào commit của nó.
     4. `implementer` đã commit trước khi nhận lời nhắn: bạn tự sửa cả REQUIREMENTS và MANUAL_TEST. Vẫn chép REQUIREMENTS sang worktree, vẫn nhắn `tester` câu trả lời, và giao `designer` nếu thiết kế phải đổi. Test theo câu trả lời sẽ cho thấy code có phải sửa không; các file vừa sửa vào commit kế tiếp của mục.
   - `implementer` bị chặn: `tester` cứ viết xong rồi đợi. Quay lại thiết kế thì giữ worktree; REQUIREMENTS đổi theo thì chép lại sang worktree và nhắn `tester` như ý 3 ở trên. Dừng hẳn mục thì `TaskStop` agent còn chạy, dọn worktree, và nói với người dùng rằng test chưa ghép đã bỏ.
   - `tester` chết hoặc im ở lượt viết: nhắn nó một lần; không được thì giao `tester` mới với cùng đề bài, cùng worktree, dặn đọc file nó đã viết ở đó.
   - `implementer` chết: giao `implementer` mới với cùng đề bài, dặn đọc `git status` và `git diff` dở dang trước khi làm; giữ nguyên worktree của `tester`.
````

- Bước 5, thay cả bước:

```markdown
5. **Kiểm thử độc lập (lượt ghép).** Đợi đủ ba điều: commit của `implementer` đã qua phần tự kiểm ở bước 4; không còn tiêu chí nào chờ người dùng; và `tester` đã báo `CHỜ GHÉP`, nếu từng có câu hỏi thì là lần báo sau khi nó nhận câu trả lời. Lấy lại mục điểm chạm bằng lệnh ở bước 4, rồi nhắn `tester`: "lượt ghép", mã commit, đường dẫn cây chính, nguyên văn mục điểm chạm **dù có đổi hay không**, và tài liệu nào bạn đã sửa mà chưa commit. Từ đây chỉ một agent chạy một lúc.
   - **Dọn worktree** ngay khi `tester` báo kết luận, kết luận nào cũng vậy, vì test đã nằm trong cây chính: `git worktree remove --force <wt>`, rồi `git worktree list` phải không còn `wt-<mã mục>`. Lệnh báo thư mục đang bị giữ thì xoá thư mục đó bằng một lần gọi `rm -rf` riêng, rồi `git worktree prune`.
   - `tester` chết hoặc im ở lượt ghép: nhắn nó một lần; không được thì xem `git status` và `git diff -- lib`, hoàn lại phần `lib/` nó phá tạm (code đã commit nên `git restore <file>` được), rồi giao `tester` mới, kèm đường dẫn `<wt-project>`, nói rõ file test nào đã chép sang cây chính và nó được làm tiếp trên các file đó.
   - `tester` báo trùng tên file: xem file trong cây chính là của ai (`git log -- <file>`), rồi cho ghi đè hoặc bảo đặt tên khác.
   - `ĐẠT`: nó đã commit test; sang bước 6.
   - `CODE SAI`: file test đỏ đang nằm trong cây chính, chưa commit. Giao `implementer` sửa code cho các test đó xanh (không sửa test, trừ khi chỉ ra được test sai so với REQUIREMENTS) và commit cả hai, cùng tài liệu chưa commit của mục và dòng của file test đó trong bảng test ở `docs/ARCHITECTURE.md` mục 9: `Udemy bitcoin ticker Fix <mã mục> to meet acceptance tests`. Sau mỗi lần `implementer` sửa, bạn tự kiểm: chạy các file test đó (`fvm.bat flutter test <file>`) và `bash tool/check.sh`; đã commit và xanh thì sang bước 6. Tối đa hai vòng; vẫn chưa đạt thì dừng và báo người dùng.
   - `YÊU CẦU MƠ HỒ`: file test nằm trong cây chính, chưa commit. Dừng, trình hai cách hiểu cho người dùng; họ chọn rồi thì sửa `docs/REQUIREMENTS.md` (và ca `ST-F..` liên quan), giao `designer` nếu thiết kế phải đổi, rồi nhắn `tester` sửa test theo câu trả lời và kết luận lại.
   - Chạy lại bước này sau review (bước 6): không có worktree, `tester` sửa test thẳng trong cây chính sau commit của `implementer`.
```

- Quy tắc, dòng đầu: "Agent chạy lần lượt, không song song: chúng dùng chung cây làm việc." thành "Một cây làm việc chỉ có một agent ghi tại một thời điểm, nên agent chạy lần lượt. Ngoại lệ duy nhất: lượt viết của `tester` chạy song song với `implementer`, vì nó ở worktree riêng (bước 4)."

### `.claude/agents/tester.md`

- Mô tả: "không đọc bản thiết kế hay unit test. Dùng sau implementer và trước reviewer" thành "chỉ biết mục Điểm chạm cho test của bản thiết kế, không đọc unit test. Viết song song với implementer trong git worktree riêng, ghép vào cây chính sau khi implementer commit, trước reviewer".
- Đoạn mở đầu: "Người cài đặt đã viết cả code lẫn unit test" thành "Người cài đặt viết cả code lẫn unit test".
- Mục "Giữ độc lập", đoạn "Không đọc", thay bằng:

```markdown
**Không đọc**: bản thiết kế trong `docs/design/`, ở cả hai lượt. Bạn chỉ biết mục "Điểm chạm cho test" mà người điều phối dán vào đề bài: tên widget, chữ ký, helper, và chuỗi hiển thị đã chốt mà REQUIREMENTS không ghi. Nó cho biết tìm phần tử bằng cách nào, không cho biết app phải làm gì; điều đó lấy từ REQUIREMENTS. Trước khi viết xong test cũng không đọc unit test và widget test của tính năng, thân hàm của code mới.
```

- Chèn trước mục "Cách làm":

```markdown
## Hai lượt

Đề bài ghi rõ lượt nào.

**Lượt viết**, khi `implementer` còn đang code:

- Đọc và ghi **chỉ trong worktree** được giao, bằng đường dẫn tuyệt đối; Grep và Glob luôn kèm `path` trong worktree, vì mặc định chúng tìm ở cây chính. Không mở cây chính. Code mới không có trong worktree là đúng.
- Làm bước 1 đến 3. Chỉ tạo **file mới** trong `test/integration/`; hàm phụ để ngay trong file đó. Helper mà mục điểm chạm nói `implementer` sẽ viết thì cứ import và gọi, không tự tạo. Việc phải sửa file có sẵn (test cũ, `integration_test/`, ARCHITECTURE) để tới lượt ghép.
- Gặp tiêu chí có hai cách hiểu đều hợp lý: dừng ngay, báo `YÊU CẦU MƠ HỒ` với cả hai cách hiểu, không đoán. Rà việc này ở bước 1, trước khi viết test đầu tiên. Người điều phối sẽ nhắn bạn viết tiếp.
- Kiểm bằng `(cd <wt-project> && fvm.bat dart format <file>)` và `(cd <wt-project> && fvm.bat flutter analyze <file>)`: lỗi còn lại chỉ được là tên có trong mục điểm chạm mà code chưa có, và lỗi kéo theo từ chúng. Không chạy `flutter test` ở đây: đường dẫn quá dài nên nó luôn hỏng (docs/LESSONS.md).
- Không commit, không dọn worktree. Kết thúc bằng báo cáo dòng đầu `CHỜ GHÉP`, kèm danh sách file và bảng tiêu chí → test.

**Lượt ghép**, sau khi `implementer` đã commit:

- Chép từng file test từ worktree sang cùng chỗ trong cây chính bằng `cp`; ở đó đã có file cùng tên thì dừng và báo, rồi ghi đè hoặc đổi tên theo lời người điều phối. Đề bài nói file đã chép từ trước thì làm tiếp trên bản ở cây chính, không chép đè. Không chép gì khác, và từ đây chỉ làm trong cây chính.
- Đối chiếu mục điểm chạm vừa nhận với bản cũ, sửa tên trong test nếu khác. Test không biên dịch được vì một tên không có trong mục đó: tìm tên thật trong chữ ký công khai và ghi vào báo cáo.
- Làm bước 4 đến 7.
- Đề bài không có worktree (chạy lại sau review): làm bước 1 đến 7 thẳng trong cây chính.
```

- Bước 7, thay bằng:

```markdown
7. Kết luận `ĐẠT` và `bash tool/check.sh` xanh: commit riêng `Udemy bitcoin ticker Add integration tests for <mã mục>`, kèm dòng mới trong bảng test của `docs/ARCHITECTURE.md` mục 9 và những tài liệu người điều phối nói là chưa commit. Dòng cuối `Co-Authored-By` theo Quy ước commit của `CLAUDE.md`. `CODE SAI` hoặc `YÊU CẦU MƠ HỒ`: **không commit**, để nguyên file test trong cây chính.
```

- Báo cáo cuối, câu đầu thành: "Lượt viết: dòng đầu `CHỜ GHÉP` hoặc `YÊU CẦU MƠ HỒ`. Lượt ghép: dòng đầu `ĐẠT` (mọi tiêu chí có test xanh), `CODE SAI` hoặc `YÊU CẦU MƠ HỒ`."

### `.claude/agents/implementer.md`

- Cách làm, thêm vào cuối ý 2: "Bản thiết kế có mục "Điểm chạm cho test" thì giữ đúng từng tên, chữ ký và helper ở đó: `tester` đang viết test theo chúng. Buộc phải đổi một tên hay chữ ký thì sửa mục đó cho khớp code, trong cùng commit, và ghi `cũ → mới` trong báo cáo. Phải đổi hành vi hay cấu trúc thì vẫn dừng và báo."
- Giới hạn, thêm hai dòng:

```markdown
- Mục có `tester` chạy song song: không tạo file mới trong `test/integration/`, không đụng worktree của nó. Test tích hợp có sẵn mà yêu cầu mới làm sai thì bạn sửa.
- Được nhắn rằng một tiêu chí đang chờ người dùng: bỏ qua phần đó, làm phần còn lại, **không commit**, rồi báo với dòng đầu `CHỜ YÊU CẦU`. Có câu trả lời thì làm nốt và commit một lần.
```
- Cách làm ý 6: dòng cuối `Co-Authored-By` ghi tên model đã làm việc đó, theo Quy ước commit của `CLAUDE.md`, thay cho tên ghi cứng.

### `.claude/agents/designer.md`

- Cách làm, thêm sau ý về liệt kê test:

```markdown
- Mục có yêu cầu `F..` thì viết mục "Điểm chạm cho test" theo mẫu. `tester` chỉ thấy đúng mục này và viết test khi chưa có code, nên nó phải tự đủ: không trỏ sang phần khác của bản thiết kế. Chỉ ghi tên, chữ ký, cách tìm phần tử, và nguyên văn chuỗi hiển thị đã chốt ở phần "Giao diện" mà REQUIREMENTS không ghi; không ghi hành vi, giá trị mong đợi khác hay cách cài đặt, để `tester` lấy những thứ đó từ REQUIREMENTS.
```

### `docs/design/README.md`

- Mẫu, chèn trước `## Test cần viết`:

```markdown
## Điểm chạm cho test
Chỉ khi mục có yêu cầu `F..`. Tối đa khoảng 15 dòng. `tester` chỉ được đọc mục này, nên nó phải tự đủ. Không ghi hành vi, cách cài đặt, hay giá trị mong đợi ngoài chuỗi hiển thị nói dưới đây.
- Tìm phần tử: tên widget và file, `Key`, tooltip hoặc nhãn semantics của phần tử mới hay đổi.
- Chữ ký công khai mới hay đổi mà test cần để dựng app và thay biên ngoài: constructor, kiểu đăng ký trong `init()`.
- Chuỗi hiển thị đã chốt ở phần "Giao diện" mà REQUIREMENTS không ghi: chép nguyên văn, để `tester` không phải đoán chữ.
- Helper trong `test/helpers/`: file, chữ ký, một câu nó làm gì. `implementer` viết.
- Không có gì mới thì ghi `Không có điểm mới`.
```

- Danh sách: thêm dòng `| B46 | [B46-parallel-tester.md](B46-parallel-tester.md) | đã cài đặt |`.

### `docs/TESTING.md`, `docs/LESSONS.md`, `CLAUDE.md`, `docs/BACKLOG.md`

- TESTING mục 4, gạch cuối: "không đọc bản thiết kế và unit test" thành "không đọc unit test, và chỉ biết mục "Điểm chạm cho test" của bản thiết kế. Nó viết khi code chưa có và chạy lần đầu sau khi ghép ([WORKFLOW.md](WORKFLOW.md) mục 3.5)". Mục 6 không đổi: test xanh ngay ở lượt ghép vẫn phải phá code để thấy đỏ.
- LESSONS mục Công cụ, thêm hai dòng:

```markdown
- **`flutter test` hỏng khi đường dẫn file build từ 260 ký tự trở lên**, kể cả khi Windows và git đã bật đường dẫn dài: bộ biên dịch shader báo `Could not write file ... ink_sparkle.frag.spirv`. Worktree trong scratchpad dính lỗi này (265 ký tự); `pub get`, `dart format`, `flutter analyze` ở đó vẫn chạy. *Nguồn: mục B46.*
- **Hook `git commit` luôn chạy cổng trên cây chính**, kể cả khi lệnh gõ từ một worktree, vì nó `cd` về `CLAUDE_PROJECT_DIR`. Commit từ worktree là commit thứ chưa được kiểm. *Nguồn: mục B46.*
```

- CLAUDE.md, bảng lệnh, dòng `/next-item`: "→ `implementer` hoặc `chore` → (`tester`) → `reviewer`" thành "→ `implementer` (song song với `tester` viết test) hoặc `chore` → (`tester` ghép và chạy test) → `reviewer`".
- BACKLOG, đoạn nhãn ở đầu file: "`implementer`, rồi `tester`" thành "`implementer` song song với `tester` (WORKFLOW mục 3.5)". Tick B46.
- Trạng thái của file này thành `đã cài đặt`.

Không sửa: `reviewer.md` (vẫn chạy sau cùng, tiêu chí soát không đổi), `ui-designer.md`, `architect.md`, `chore.md`, `/fix-bug`, `.claude/settings.json`, các hook, `tool/check.sh`.

## Kiểm chứng "Xong khi"

Không có test Dart và không qua `tester`: mục không có `F..`, không đổi `lib/`.

| Ý | Cách kiểm |
| --- | --- |
| Thống nhất về thứ tự, nơi làm việc, thứ `tester` được đọc | `git grep -nE "song song\|worktree\|Điểm chạm\|CHỜ GHÉP\|CHỜ YÊU CẦU" -- docs .claude CLAUDE.md`, đọc từng dòng; `git grep -n "không đọc bản thiết kế" -- docs .claude` chỉ còn BACKLOG và bản thiết kế |
| Mục `cài đặt`, `cơ học` giữ luồng cũ | Đi thử trên giấy năm ca dưới, ghi vào báo cáo; `reviewer` làm lại độc lập |
| Đã thử tạo, ghép, dọn một lần | Các lệnh dưới, ghi kết quả vào báo cáo |
| Chỉ đổi tài liệu; cổng xanh | `git diff HEAD~1 --stat -- lib test integration_test windows tool pubspec.yaml` rỗng; `bash tool/check.sh` |

| Ca đi thử | Luồng phải ra |
| --- | --- |
| `cơ học` | `chore`; không review, không worktree |
| `cài đặt` | `implementer` → review; không worktree, không `tester` |
| `thiết kế + cài đặt`, `ĐẠT` | tạo worktree → hai agent → commit code → ghép → commit test → dọn → review |
| Như trên, mơ hồ ở lượt viết | hỏi ngay → hai agent làm phần khác → trả lời → REQUIREMENTS vào commit của `implementer` → ghép |
| Như trên, `implementer` đổi một tên và `CODE SAI` | bản thiết kế sửa cùng commit → gửi lại mục → ghép → dọn → commit `Fix ... to meet acceptance tests` → review |

Thử trọn vẹn, chạy từ thư mục project trước khi commit; mượn một test có sẵn thay cho test mới:

```bash
git worktree add --detach <scratchpad>/wt-B46 HEAD
cp docs/REQUIREMENTS.md docs/MANUAL_TEST.md <wt-project>/docs/
(cd <wt-project> && fvm.bat flutter pub get)
cp <wt-project>/test/integration/price_flow_test.dart <wt-project>/test/integration/claude_temp_b46_flow_test.dart
(cd <wt-project> && fvm.bat flutter analyze test/integration/claude_temp_b46_flow_test.dart)
cp <wt-project>/test/integration/claude_temp_b46_flow_test.dart <project>/test/integration/
fvm.bat flutter test test/integration/claude_temp_b46_flow_test.dart   # ở cây chính, phải xanh
rm <project>/test/integration/claude_temp_b46_flow_test.dart           # một lần gọi Bash riêng, đường dẫn đầy đủ
git worktree remove --force <scratchpad>/wt-B46
git worktree list                                                      # chỉ còn cây chính
```

Cuối cùng `git status --short .` chỉ được còn các file tài liệu của mục này.

## Ngoài phạm vi

- Script tạo và dọn worktree trong `tool/`; `implementer` làm trong worktree; `reviewer` chạy song song; đổi model của agent; sửa hook để nhận ra worktree.
- `isolation: "worktree"` của công cụ Agent: đã loại, vì không chọn được chỗ đặt và không chép tài liệu chưa commit vào trước khi agent chạy.
- Đặt worktree ở đường dẫn ngắn để chạy được test: đã loại, vì phải ra ngoài scratchpad, mà phần lớn test chưa biên dịch được lúc đó.

## Rủi ro và câu hỏi mở

- Lần thử ở trên không gồm việc nhắn tiếp cho agent bằng SendMessage và hai agent chạy thật cùng lúc. Mục tính năng kế tiếp là lần dùng thật đầu tiên.
- Test chạy lần đầu ở lượt ghép nên lượt đó có thể phải sửa lỗi dựng app nhiều hơn trước; đổi lại phần viết không còn nằm trên đường chờ.
- Không có câu hỏi mở.
