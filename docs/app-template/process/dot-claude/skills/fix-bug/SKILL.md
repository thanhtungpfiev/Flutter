---
name: fix-bug
description: Sửa một bug của <app_name> theo luồng ở docs/bugs/README.md - mở debug log, tái hiện bằng test đỏ, tìm nguyên nhân gốc, sửa, rút bài học vào docs/LESSONS.md. Dùng khi người dùng báo hành vi sai, khi một ca sanity hoặc smoke test không đạt, hoặc khi test đỏ mà nguyên nhân chưa rõ.
argument-hint: "[triệu chứng, hoặc mã ca kiểm thử thủ công không đạt, ví dụ ST-F1-01]"
---

# Sửa bug

Triệu chứng được báo: $ARGUMENTS

## Các bước

1. Đọc `docs/bugs/README.md` (quy trình, mẫu), `docs/LESSONS.md`, và yêu cầu `F..` bị ảnh hưởng (file trong `docs/requirements/` mà bảng ở `docs/REQUIREMENTS.md` mục 2 dẫn tới). Nếu được cho mã ca `ST-..`: đọc ca đó trong `docs/MANUAL_TEST.md` và dòng của nó trong file kết quả mới nhất ở `docs/test-runs/`; đó là triệu chứng và cách tái hiện. Nếu phiên có skill `debug-log`, dùng nó để giữ log.
2. **Mở log** `docs/bugs/<ngày hôm nay>-<tên-ngắn>.md` theo mẫu. Điền Triệu chứng và Cách tái hiện **trước khi đọc code**. Thiếu thông tin để tái hiện (bản build, thao tác, thông báo nguyên văn) thì hỏi người dùng.
3. **Tái hiện.** Chưa tái hiện ổn định thì chưa đoán nguyên nhân. Bug chỉ thấy trên bản release: tái hiện trên bản release. Rồi xác nhận đây là bug so với `F..`: app làm đúng yêu cầu thì dừng và báo kèm câu trích, yêu cầu không nói tới thì hỏi người dùng.
4. **Viết test đỏ** ở tầng thấp nhất còn thấy triệu chứng (`docs/TESTING.md`). Chạy và xác nhận nó đỏ vì đúng triệu chứng đã ghi.
5. **Điều tra** theo mục Quy tắc điều tra của `docs/bugs/README.md`. Mỗi giả thuyết một dòng trong bảng, ghi "Nếu đúng thì sẽ thấy" trước khi chạy thí nghiệm. Gặp dấu hiệu phải dừng đoán thì thêm log và đo. Kết luận về API bên ngoài phải dựa trên response thật.
6. **Sửa nguyên nhân gốc** bằng thay đổi nhỏ nhất làm test xanh. Việc sửa đòi đổi thiết kế hoặc yêu cầu: dừng và báo người dùng. Sửa không hết lỗi: hoàn tác rồi quay lại bước 5; hai bản sửa liên tiếp thất bại thì dừng và báo.
7. **Kiểm chứng**: test mới xanh, gỡ bản sửa thì đỏ lại, lắp lại thì xanh; đã gỡ hết log tạm; `bash tool/check.sh` xanh; làm lại đúng cách tái hiện ban đầu. Bug mà test không thấy được: chờ người dùng xác nhận trên app rồi mới sang bước 8.
8. **Đầu ra** (mục 7 của log), làm từng dòng hoặc ghi rõ vì sao không cần:
   - Bài học vào `docs/LESSONS.md`: một quy tắc, lý do, nguồn trỏ về log. Chỉ thêm khi nó giúp agent sau tránh được lỗi cùng loại và không suy ra được từ code.
   - Lint hoặc test chặn cả lớp lỗi, nếu làm được.
   - Ca kiểm thử thủ công mới hoặc siết lại trong `docs/MANUAL_TEST.md`, nếu bug đã tới tay người dùng. Ghi đường dẫn debug log vào cột Bug của file kết quả trong `docs/test-runs/`.
   - Bảng lỗi ở `docs/ARCHITECTURE.md` mục 5, nếu message hoặc cách xử lý đổi.
   - Một dòng vào bảng Danh sách của `docs/bugs/README.md`.
9. **Commit** bản sửa, test, log và tài liệu trong một commit: `<commit_prefix> Fix <triệu chứng ngắn gọn>`. Thân commit theo mục Quy ước commit của `CLAUDE.md`.
10. Báo người dùng: nguyên nhân gốc trong hai câu, đã sửa gì, test nào bảo vệ, điều gì chưa kiểm được, bài học đã ghi, và gợi ý sanity test: ca đã bắt được bug hoặc ca vừa thêm, cùng các ca khác của yêu cầu đó (không quá 5 ca), xếp theo thứ tự của bảng ở `docs/MANUAL_TEST.md` mục 5 (thứ tự chạy, gom theo trạng thái mạng) kèm bước chuyển giữa các ca nếu có, chạy bằng lệnh chạy app ở `docs/TECHNICAL.md` mục 1. Nếu bug lộ ra trong smoke test của một bản phát hành thì nói rõ: sau sanity vẫn phải chạy lại `/release` và smoke test toàn bộ.

## Phân công

Điều tra và quyết định cách sửa do phiên chính làm, bằng model của phiên; nên là Opus, effort `high` (`docs/WORKFLOW.md` mục 5). Phiên đang chạy model nhỏ hơn mà nguyên nhân chưa rõ thì nhắc người dùng đổi trước khi điều tra, rồi làm tiếp theo lựa chọn của họ. Khi đã có test đỏ và nguyên nhân gốc rõ, có thể giao phần sửa cho agent `implementer`; bug có đụng tới logic bất đồng bộ hoặc dữ liệu lưu trên máy thì giao thêm agent `reviewer` soát commit.

## Không làm

- Không sửa khi chưa có test đỏ.
- Không sửa triệu chứng (bắt exception rồi bỏ qua, thêm `if` che trường hợp lỗi) khi chưa biết nguyên nhân gốc.
- Không vá chồng lên một bản sửa đã thất bại.
- Không gộp việc dọn dẹp hay cải tiến khác vào commit sửa bug.
