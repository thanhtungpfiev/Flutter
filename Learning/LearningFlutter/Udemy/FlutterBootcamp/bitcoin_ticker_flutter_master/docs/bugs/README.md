# Sửa bug — quy trình và ghi chép

Mỗi bug thật để lại hai thứ: một **debug log** (hồ sơ đầy đủ, ít khi đọc lại) và, nếu đáng, một dòng trong [LESSONS.md](../LESSONS.md) (ngắn, agent nào cũng đọc). Luồng tổng quát nằm ở [WORKFLOW.md](../WORKFLOW.md) mục 3; lệnh là `/fix-bug`.

## Khi nào mở debug log

- Hành vi sai so với REQUIREMENTS.md, dù do người dùng báo, sanity hoặc smoke test không đạt, hay agent tự phát hiện.
- Test đỏ mà nguyên nhân không rõ sau lần xem đầu tiên.

Không cần debug log cho: lỗi gõ nhầm sửa trong một phút, lint, test đỏ do chính thay đổi đang làm dở.

## Quy trình

1. **Mở log** `docs/bugs/<YYYY-MM-DD>-<tên-ngắn>.md`, điền Triệu chứng và Cách tái hiện trước khi đọc code.
2. **Tái hiện ổn định**, trên đúng bản có bug. Chưa tái hiện được thì chưa đoán nguyên nhân. Rồi xác nhận đây là bug: hành vi trái với mục `F..` nào. App làm đúng yêu cầu thì dừng, báo người dùng kèm câu trích; yêu cầu không nói tới thì hỏi.
3. **Viết test đỏ** ở tầng thấp nhất còn thấy được triệu chứng ([TESTING.md](../TESTING.md)).
4. **Điều tra** theo bảng giả thuyết và [Quy tắc điều tra](#quy-tắc-điều-tra).
5. **Sửa nguyên nhân gốc**, không sửa triệu chứng. Thay đổi nhỏ nhất làm test xanh.
6. **Kiểm chứng**: test mới xanh; tạm gỡ bản sửa thì test đỏ lại đúng triệu chứng, lắp lại thì xanh; `bash tool/check.sh` xanh; chạy lại đúng cách tái hiện ban đầu. Bug mà test không thấy được (nét chữ, trình đọc màn hình, cửa sổ Windows thật): đưa người dùng các bước thử và kết quả đúng trông thế nào, chờ họ xác nhận rồi mới rút bài học và commit.
7. **Rút bài học** và quyết định đầu ra (mục cuối của log).
8. **Commit**: bản sửa, test, debug log và dòng LESSONS trong cùng một commit.

## Quy tắc điều tra

Rút từ chín luật của Agans (*Debugging*), talk *Debugging with the Scientific Method* của Halloway, chương *Fast Debugging Methodology* của Bekman và kinh nghiệm sửa bug với AI.

**Trước khi đặt giả thuyết**

- **Loại nguyên nhân hiển nhiên**: đúng nhánh, đã build lại, đang chạy đúng bản (zip hay mã nguồn), dữ liệu đã lưu từ lần chạy trước. Nghi mình sửa nhầm chỗ thì tạm `throw` ở đó xem app có vỡ không.
- **Tìm trong [LESSONS.md](../LESSONS.md) và bảng Danh sách** ở cuối file này: có thể đã gặp rồi.
- **Trước đây có chạy đúng không?** Có thì xem đã đổi gì từ đó (`git log`, `git diff bitcoin_ticker-v<phiên bản>`); nhiều commit thì chia đôi bằng `git bisect`.

**Khi thử giả thuyết**

- **Ghi "Nếu đúng thì sẽ thấy" trước khi chạy.** Không nói được kết quả nào sẽ bác bỏ giả thuyết thì đó chưa phải giả thuyết.
- **Mỗi thí nghiệm đổi một thứ và loại được một phần lớn vùng nghi**: lỗi ở data, domain hay presentation; do response, dữ liệu đã lưu hay cách hiển thị. Dùng dữ liệu nhỏ nhất còn thấy lỗi.
- **Ghi thêm, không xoá.** Giữ giả thuyết sai; chưa đủ chứng cứ thì kết luận là `❓`. Một bằng chứng nghịch chưa giải thích được là đủ để chưa kết luận.
- **Chỗ ném exception chưa chắc là chỗ hỏng.** Lần ngược về nơi giá trị bắt đầu sai. Output lạ, kể cả trông không liên quan, phải hiểu được mới bỏ qua.
- **"Lỗi đã biết" trên mạng chỉ là một giả thuyết**, khớp thông báo chưa phải bằng chứng. Phải thử trên app này trước khi hạ phiên bản hay viết vòng tránh.

**Khi phải dừng đoán và đo**

Gặp một trong các dấu hiệu sau thì thêm log ở đúng chỗ cần biết, chạy, rồi kết luận từ dữ liệu thật (cần thao tác trên app thì nhờ người dùng chạy và dán output): đã chồng quá ba giả định; hai nguyên nhân khả dĩ ngang nhau; lỗi lúc có lúc không; lỗi phụ thuộc thứ tự bất đồng bộ; một bản sửa vừa thất bại. Gỡ hết log tạm trước khi commit.

**Khi bản sửa không hết lỗi**

- Hoàn tác bản sửa đó, ghi vào bảng, quay lại bước 4. Không vá chồng lên.
- Hai bản sửa liên tiếp thất bại thì dừng và báo người dùng: đã loại gì, còn nghi gì, cần thêm dữ liệu nào. Muốn góc nhìn mới thì giao một agent khác, chỉ kể triệu chứng và cách tái hiện, không kể giả thuyết của mình.

## Mẫu debug log

Bảy mục, theo skill `debug-log` nếu phiên có skill đó.

```markdown
# <Triệu chứng trong một câu>

- Ngày: YYYY-MM-DD · Phát hiện bởi: người dùng / sanity hoặc smoke, ca ST-.. / agent · Mức độ: High / Medium / Low
- Yêu cầu bị ảnh hưởng: F..

## 1. Triệu chứng
Thấy gì, mong đợi gì. Chép nguyên văn thông báo lỗi.

## 2. Cách tái hiện
Các bước đánh số, môi trường (bản build, mạng, kích thước cửa sổ). Tỉ lệ tái hiện.

## 3. Giả thuyết và thí nghiệm
| # | Giả thuyết | Thí nghiệm | Nếu đúng thì sẽ thấy | Thấy thật | Kết luận |
| --- | --- | --- | --- | --- | --- |

## 4. Nguyên nhân gốc
Cơ chế gây ra lỗi, chỉ tới file và dòng. Vì sao test hiện có không bắt được.

## 5. Cách sửa và kiểm chứng
Đã đổi gì, vì sao cách này. Test nào giờ bảo vệ; gỡ bản sửa thì nó có đỏ lại không. Lệnh đã chạy và kết quả. Điều gì chưa kiểm được.

## 6. Nhìn lại
Điều gì làm mất thời gian. Dấu hiệu nào lẽ ra phải thấy sớm hơn. Quy tắc điều tra nào đã giúp hoặc đã bị bỏ qua.

## 7. Đầu ra
- [ ] Test tái hiện: `test/...`
- [ ] Bài học trong LESSONS.md (hoặc ghi "không có gì mới")
- [ ] Lint hoặc test mới chặn cả lớp lỗi này (nếu làm được)
- [ ] Ca kiểm thử thủ công mới hoặc siết lại (nếu bug đã lọt tới người dùng)
- [ ] Bảng lỗi trong ARCHITECTURE.md mục 5 (nếu message hoặc cách xử lý đổi)
```

## Mức độ

Dùng thang của [AUDIT_CHECKLIST.md](../AUDIT_CHECKLIST.md): **High** là sai dữ liệu hiển thị, crash, không phục hồi được; **Medium** là trải nghiệm kém hoặc thiếu test cho nhánh lỗi; **Low** là trình bày, tài liệu.

## Danh sách

| Ngày | Bug | Mức độ | Bài học |
| --- | --- | --- | --- |
| 2026-12-26 | [Trình đọc màn hình không thấy bảng chọn, lỗi `ui::AXTree`](2026-12-26-panel-missing-from-screen-readers.md) | Medium | `ModalBarrier` không đi cùng `OverlayPortal` |
