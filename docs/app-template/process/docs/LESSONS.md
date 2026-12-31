# Bài học — <app_name>

Những điều đã trả giá mới biết. Agent đọc file này trước khi thiết kế, viết code hoặc sửa bug. Mỗi mục: quy tắc, lý do, nguồn.

Quy tắc giữ file này:

- Chỉ ghi điều **không suy ra được** từ code, lint hay tài liệu khác, và đã thật sự xảy ra.
- Máy kiểm được thì thêm test hoặc lint, rồi ghi ở đây một dòng trỏ tới nó.
- Mục nào không còn đúng thì xoá. File dài quá 60 dòng thì gộp hoặc bỏ bớt.

Bài về ngôn ngữ và công cụ không phụ thuộc app này: [TECHNICAL.md](TECHNICAL.md) mục 8. Các mục dưới đây đến từ app mẫu; mục mới lấy nguồn từ debug log trong [bugs/](bugs/README.md), mục backlog hoặc review.

## API bên ngoài

- **Kết luận về API phải dựa trên response thật của đúng endpoint app gọi.** Danh sách hỗ trợ công bố có thể lệch với endpoint thật; suy từ danh sách đó đã dẫn tới một phát hiện audit sai mức độ. *Nguồn: app mẫu.*

## Công cụ

- **Bộ lọc `if` của hook không đáng tin một mình.** Gặp lệnh phức tạp không phân tích được, Claude Code vẫn chạy hook; một hook chặn `git add .` đã chặn nhầm lệnh không có `git add`. Mỗi script trong `.claude/hooks/` tự kiểm lại nội dung lệnh (`lib.sh`). *Nguồn: app mẫu.*
- **`.claude/settings.json` chỉ được nạp từ thư mục mở phiên**, không dò lên thư mục cha (agent và skill thì có). Mở phiên ở gốc repo thì hook và luật quyền của app không chạy. *Nguồn: app mẫu.*
- **Hook `git commit` luôn chạy cổng trên cây chính**, kể cả khi lệnh gõ từ một worktree, vì nó `cd` về `CLAUDE_PROJECT_DIR`. Commit từ worktree là commit thứ chưa được kiểm. *Nguồn: app mẫu.*
- **Hook `PreToolUse` hết giờ thì không chặn lệnh, trừ khi có `"onFailure": "block"`.** Không có nó, cổng chạy quá `timeout` là commit đi qua dù chưa xanh. Giữ khoá này ở mọi hook chặn và đặt `timeout` dài hơn cổng. *Nguồn: app mẫu.*
- **`git -C <dir> commit` không qua hook**, vì luật lọc chỉ khớp lệnh bắt đầu bằng `git commit`; commit gõ ngoài Claude Code cũng vậy. Commit từ thư mục app. *Nguồn: app mẫu.*
- **Số đếm trong tài liệu cũ đi sau code.** Một báo cáo audit ghi số cảnh báo, tới lúc sửa thì đã khác vì có file thêm sau. Chạy lại lệnh, đừng tin con số đã ghi. *Nguồn: app mẫu.*
