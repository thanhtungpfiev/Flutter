---
name: requirement
description: Chốt một yêu cầu mới cho bitcoin_ticker cùng người dùng - hỏi, viết mục F.. vào REQUIREMENTS, viết ca kiểm thử thủ công ST-F.. tương ứng, chia thành mục backlog. Giai đoạn Yêu cầu của docs/WORKFLOW.md.
argument-hint: "[mô tả ý tưởng]"
disable-model-invocation: true
---

# Chốt yêu cầu

Ý tưởng của người dùng: $ARGUMENTS

Đây là một trong hai cổng người dùng trực tiếp tham gia. Mục tiêu: sau bước này, một agent chưa từng nói chuyện với người dùng vẫn làm đúng, và người dùng biết trước mình sẽ kiểm gì ở cuối.

## Các bước

1. Đọc `docs/REQUIREMENTS.md`, phần đầu của `docs/MANUAL_TEST.md`, `docs/BACKLOG.md` và `docs/LESSONS.md`. Đọc `docs/ARCHITECTURE.md` mục 1 và mục 8 để biết thay đổi rơi vào đâu.
2. Nếu không có ý tưởng nào được truyền vào, hỏi người dùng muốn gì.
3. Hỏi người dùng bằng AskUserQuestion, mỗi lượt tối đa bốn câu, cho tới khi không còn điểm nào phải đoán. Luôn làm rõ:
   - Người dùng nhìn thấy gì, ở trạng thái bình thường, đang tải, lỗi, và chưa có dữ liệu.
   - Con số: chu kỳ, giới hạn, ngưỡng. Không chấp nhận "nhanh", "an toàn".
   - Cái gì cố ý không làm.
   - Tương tác với các yêu cầu đã có (liệt kê cụ thể yêu cầu nào bị ảnh hưởng).
   Mỗi câu hỏi đưa sẵn phương án, phương án khuyên dùng đặt đầu. Không hỏi thứ đã có câu trả lời trong tài liệu.
4. Phát hiện yêu cầu mâu thuẫn với phạm vi ở REQUIREMENTS mục 1 hoặc với một quyết định có chủ đích: nói rõ và hỏi người dùng có muốn đổi phạm vi không.
5. Viết ra, chưa commit:
   - `docs/REQUIREMENTS.md`: một dòng `F<số kế tiếp>` với tiêu chí chấp nhận kiểm được, đặt dưới mục "chưa làm" của mục 2; chưa có mục đó thì tạo, cùng dạng bảng với "Đã có". Yêu cầu phi chức năng mới thì thêm vào mục 3 kèm số đo.
   - `docs/MANUAL_TEST.md`: một hoặc nhiều ca `ST-F<số>-<số>` theo đúng cấu trúc của file (mục tiêu, yêu cầu, ưu tiên, điều kiện trước, bảng thao tác và kết quả mong đợi). Thêm dòng vào bảng ở mục 5 với trạng thái `Chờ <mã mục backlog>` và viết ca ở mục 7. Mỗi ca tự đủ, chạy được mà không cần ca khác; mỗi thao tác người dùng làm được trên bản release; mỗi kết quả mong đợi là thứ nhìn thấy được và có số cụ thể (bao nhiêu giây, câu chữ nào).
   - `docs/BACKLOG.md`: các mục `B<số kế tiếp>` đủ nhỏ cho một commit, ghi loại việc (`cơ học`, `cài đặt`, `thiết kế + cài đặt`) và tiêu chí "Xong khi". Mục nào cần thứ kiến trúc hiện tại chưa có (package mới, loại hạ tầng mới, sửa `lib/core/`) thì ghi thêm "cần architect".
6. Trình bày cho người dùng: tiêu chí chấp nhận, các ca kiểm thử thủ công (mã, mục tiêu, ưu tiên), danh sách mục backlog. Hỏi duyệt.
7. Chỉ sau khi người dùng duyệt: commit ba file với tiêu đề `Udemy bitcoin ticker Add requirement F<số>: <tên>`.

## Không làm

- Không thiết kế, không viết code, không chọn package ở bước này.
- Không sửa yêu cầu đã duyệt trước đó khi chưa hỏi.
