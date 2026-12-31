---
name: audit
description: Chạy một lượt audit toàn bộ <app_name> theo docs/AUDIT_CHECKLIST.md bằng agent auditor, đưa phát hiện vào backlog và commit báo cáo. Dùng trước mỗi bản phát hành có thay đổi tính năng hoặc khi người dùng muốn rà soát.
argument-hint: "[phạm vi cần chú ý, để trống là toàn bộ]"
disable-model-invocation: true
---

# Audit

Điều cần chú ý thêm trong lượt này: $ARGUMENTS

Lần audit gần nhất và thay đổi từ đó:

!`git log -1 --format="%h %ad %s" --date=short -- docs/AUDIT_REPORT.md || true`

!`git log --oneline -15 -- . ':!docs' || true`

## Các bước

1. Cây làm việc phải sạch và `bash tool/check.sh` xanh. Cổng đỏ thì sửa trước, không audit trên trạng thái đang hỏng.
2. Giao agent `auditor`, kèm điều cần chú ý ở trên nếu có. Nó viết lại `docs/AUDIT_REPORT.md` và thêm mục vào `docs/BACKLOG.md`.
3. Đọc báo cáo. Kiểm ngẫu nhiên ít nhất hai phát hiện nặng nhất bằng cách mở đúng `file:dòng` được nêu: phát hiện không tái hiện được hoặc sai mức độ thì sửa lại trong báo cáo và ghi lý do.
4. Phát hiện thuộc về cấu trúc (không phải một chỗ code): giao agent `architect` quyết định hướng xử lý trước khi thành mục backlog.
5. Auditor đề xuất sửa checklist: trình cho người dùng, chỉ sửa `docs/AUDIT_CHECKLIST.md` hay `docs/AUDIT_CHECKLIST_TECHNICAL.md` khi họ đồng ý.
6. Commit `docs/AUDIT_REPORT.md` và `docs/BACKLOG.md`: `<commit_prefix> Audit <ngày>`.
7. Báo người dùng: sẵn sàng phát hành hay chưa, số phát hiện theo mức độ, các mục backlog mới. Không tự sửa các phát hiện trong lệnh này; chúng đi qua `/next-item`.
