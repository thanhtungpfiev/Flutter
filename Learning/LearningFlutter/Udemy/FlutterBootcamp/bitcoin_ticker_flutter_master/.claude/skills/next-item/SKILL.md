---
name: next-item
description: Làm mục backlog kế tiếp (hoặc mục được chỉ định) của bitcoin_ticker qua đủ ba giai đoạn thiết kế, code, review bằng các agent designer, implementer, reviewer, chore. Giai đoạn 2-4 của docs/WORKFLOW.md.
argument-hint: "[mã mục, ví dụ B08]"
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

1. **Chọn mục.** Đọc toàn bộ nội dung mục đó trong `docs/BACKLOG.md`. Cây làm việc phải sạch; nếu không, dừng và hỏi người dùng.
2. **Phân loại** theo nhãn của mục:
   - `cơ học` → giao agent `chore`, bỏ qua bước 3 và bước 5.
   - `cài đặt` → bỏ qua bước 3.
   - `thiết kế + cài đặt` hoặc `thiết kế` → làm đủ.
   Mục chưa có tiêu chí "Xong khi" hoặc yêu cầu `F..` chưa được duyệt: dừng, đề nghị người dùng chạy `/requirement`.
3. **Thiết kế.** Giao agent `designer` với mã mục. Đọc bản thiết kế nó viết. Nếu có câu hỏi mở làm đổi yêu cầu: dừng và hỏi người dùng. Nếu không: tóm tắt phần "Quyết định đáng chú ý" cho người dùng trong vài dòng rồi đi tiếp, không chờ duyệt.
4. **Code.** Giao agent `implementer` với mã mục và đường dẫn bản thiết kế. Khi nó báo xong, tự kiểm: `git log -1 --stat -- .`, cây làm việc sạch, `bash tool/check.sh` xanh. Không tin báo cáo khi chưa kiểm.
5. **Review.** Giao agent `reviewer` với mã commit và mã mục.
   - `ĐẠT`: sang bước 6. Phát hiện Low đáng làm thì thêm thành mục mới cuối `docs/BACKLOG.md`.
   - `CẦN SỬA`: giao lại `implementer` danh sách High và Medium, yêu cầu một commit riêng `Udemy bitcoin ticker Address review of <mã mục>`. Rồi review lại. Tối đa hai vòng; vẫn chưa đạt thì dừng và báo người dùng.
6. **Báo cáo** cho người dùng: mục đã làm, các commit, kết quả cổng, phát hiện review và cách xử lý, bước sanity nào đã được chuyển lên bảng chính, mục kế tiếp là gì.

## Quy tắc

- Agent chạy lần lượt, không song song: chúng dùng chung cây làm việc.
- Đề bài giao cho agent phải tự đủ: mã mục, đường dẫn file cần đọc, dữ kiện đã biết, tiêu chí xong. Agent không thấy hội thoại này.
- Agent báo bị chặn: không tự làm thay bằng cách nới tiêu chí. Tìm nguyên nhân; nếu là vấn đề của yêu cầu hay thiết kế thì quay lại đúng giai đoạn đó.
- Không push. Không gắn tag.
