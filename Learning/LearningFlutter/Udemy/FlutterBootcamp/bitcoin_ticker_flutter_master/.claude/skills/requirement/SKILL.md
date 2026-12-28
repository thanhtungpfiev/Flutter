---
name: requirement
description: Chốt một yêu cầu mới cho bitcoin_ticker cùng người dùng - hỏi, vẽ mockup khi cần, viết mục F.. vào REQUIREMENTS, viết ca kiểm thử thủ công ST-F.. tương ứng, chia thành mục backlog. Giai đoạn Yêu cầu của docs/WORKFLOW.md.
argument-hint: "[mô tả ý tưởng]"
disable-model-invocation: true
---

# Chốt yêu cầu

Ý tưởng của người dùng: $ARGUMENTS

Đây là một trong hai cổng người dùng trực tiếp tham gia. Mục tiêu: sau bước này, một agent chưa từng nói chuyện với người dùng vẫn làm đúng, và người dùng biết trước mình sẽ kiểm gì ở cuối.

## Các bước

1. Đọc `docs/REQUIREMENTS.md`, các file trong `docs/requirements/` mà ý tưởng đụng tới, phần đầu của `docs/MANUAL_TEST.md`, `docs/BACKLOG.md` và `docs/LESSONS.md`. Đọc `docs/ARCHITECTURE.md` mục 1 và mục 8 để biết thay đổi rơi vào đâu.
2. Nếu không có ý tưởng nào được truyền vào, hỏi người dùng muốn gì.
3. Hỏi người dùng bằng AskUserQuestion, mỗi lượt tối đa bốn câu, cho tới khi không còn điểm nào phải đoán. Luôn làm rõ:
   - Người dùng nhìn thấy gì, ở trạng thái bình thường, đang tải, lỗi, và chưa có dữ liệu.
   - Con số: chu kỳ, giới hạn, ngưỡng. Không chấp nhận "nhanh", "an toàn".
   - Cái gì cố ý không làm.
   - Tương tác với các yêu cầu đã có (liệt kê cụ thể yêu cầu nào bị ảnh hưởng).
   Mỗi câu hỏi đưa sẵn phương án, phương án khuyên dùng đặt đầu. Không hỏi thứ đã có câu trả lời trong tài liệu.
4. Phát hiện yêu cầu mâu thuẫn với phạm vi ở REQUIREMENTS mục 1 hoặc với một quyết định có chủ đích: nói rõ và hỏi người dùng có muốn đổi phạm vi không.
5. **Mockup**, chỉ khi yêu cầu đạt điều kiện ở `docs/WORKFLOW.md` mục 3.1a. Không đạt thì sang bước 6.
   - Đọc `docs/design/README.md` mục Mockup và `docs/UI_GUIDELINES.md`.
   - Vẽ 2–3 hướng khác nhau rõ về bố cục, phong cách hoặc luồng. Mỗi hướng một file `<tên-ngắn>-A.html`, `-B.html`, `-C.html` trong thư mục `mockup/` của scratchpad, không đặt trong repo. Tự mở từng trạng thái, ở từng cỡ cửa sổ, để kiểm trước khi đưa.
   - Đưa người dùng đường dẫn đầy đủ dạng `file:///C:/...` của từng file để mở bằng trình duyệt, mỗi đường dẫn một khối code riêng để dễ chép, kèm một câu về điểm mạnh và điểm yếu; nói rõ hướng khuyên dùng. Viết các câu cần trả lời ở cuối tin nhắn rồi dừng lượt, chờ người dùng xem file và trả lời bằng tin nhắn. Không dùng AskUserQuestion ở bước này: hộp hỏi hiện lên trước khi họ kịp thấy đường dẫn và mở file.
   - Họ muốn chỉnh hoặc trộn các hướng: vẽ thành file mới với chữ cái kế tiếp, giữ các file cũ để so, rồi hỏi lại. Lặp tới khi họ chọn đúng một file.
   - Mockup làm lộ điểm chưa chốt thì hỏi như bước 3 trước khi viết tiêu chí.
6. Viết ra, chưa commit:
   - `docs/REQUIREMENTS.md`: một dòng `F<số kế tiếp>` ngắn trong bảng ở mục 2, trạng thái `Chờ <phiên bản>`, dẫn tới mục của nó trong file chủ đề. Không viết tiêu chí ở đây. Yêu cầu phi chức năng mới thì thêm vào mục 3 kèm số đo.
   - `docs/requirements/<chủ đề>.md`: mục `## F<số> — <tên>` ở cuối file hợp chủ đề; không file nào hợp thì tạo file mới. Tiêu chí chấp nhận kiểm được, mỗi ý một gạch đầu dòng, từ ba câu trở lên thì gom dưới một nhãn in đậm. Đổi yêu cầu đã duyệt thì thêm bảng "Chỗ, Đang ghi, Thành". Cuối mục là "Cố ý không làm". Mẫu: F16 trong `docs/requirements/settings-and-log.md`.
   - `docs/MANUAL_TEST.md`: một hoặc nhiều ca `ST-F<số>-<số>` theo đúng cấu trúc của file (mục tiêu, yêu cầu, ưu tiên, điều kiện trước, bảng thao tác và kết quả mong đợi). Thêm dòng vào bảng ở mục 5 với trạng thái `Chờ <mã mục backlog>` và viết ca ở mục 7. Mỗi ca tự đủ, chạy được mà không cần ca khác; mỗi thao tác người dùng làm được trên bản release; mỗi kết quả mong đợi là thứ nhìn thấy được và có số cụ thể (bao nhiêu giây, câu chữ nào).
   - `docs/BACKLOG.md`: các mục `B<số kế tiếp>` đủ nhỏ cho một commit, ghi loại việc (`cơ học`, `cài đặt`, `thiết kế + cài đặt`) và tiêu chí "Xong khi". Mục nào cần thứ kiến trúc hiện tại chưa có (package mới, loại hạ tầng mới, sửa `lib/core/`) thì ghi thêm "cần architect".
   - Có mockup: chép bản được chọn thành `docs/design/mockups/F<số>-<tên-ngắn>.html`, điền ngày chọn, chụp `.png` cùng tên, thêm dòng vào bảng Mockup của `docs/design/README.md`, và dẫn link cả hai file từ mục `F..` trong `docs/requirements/`. Điều gì trong mockup là bắt buộc thì viết thành tiêu chí: mockup chỉ minh họa. Lệnh chụp, chiều cao tăng tới khi ảnh đủ cả trang; hai đường dẫn file là đường dẫn tuyệt đối dạng `D:/...`, không dùng `/d/...` (Edge báo `ERR_FILE_NOT_FOUND`):
     `"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless --disable-gpu --hide-scrollbars --user-data-dir="<scratchpad>/mockup/edge" --window-size=1345,<cao> --screenshot="<đường dẫn D:/... của file .png>" "file:///<đường dẫn D:/... của file .html>#tong-quan"`
7. Trình bày cho người dùng: tiêu chí chấp nhận, các ca kiểm thử thủ công (mã, mục tiêu, ưu tiên), danh sách mục backlog, mockup đã chọn (nếu có). Hỏi duyệt.
8. Chỉ sau khi người dùng duyệt: stage từng file theo tên rồi commit với tiêu đề `Udemy bitcoin ticker Add requirement F<số>: <tên>`. Các file ở bước 6; có mockup thì cùng commit đó thêm file `.html`, `.png` và `docs/design/README.md`. Xong thì xoá thư mục `mockup/` trong scratchpad, gồm cả các hướng không chọn. Người dùng dừng giữa chừng cũng xoá thư mục đó; file mockup đã chép vào repo thì hỏi trước khi xoá.

## Không làm

- Không thiết kế cách cài đặt, không viết code của app, không chọn package ở bước này. Mockup ở bước 5 là ngoại lệ duy nhất: nó cho người dùng chọn hướng, không quyết cách làm.
- Không sửa yêu cầu đã duyệt trước đó khi chưa hỏi.
