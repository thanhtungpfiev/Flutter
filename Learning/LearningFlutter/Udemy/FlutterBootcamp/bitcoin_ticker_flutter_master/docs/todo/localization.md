# Đa ngôn ngữ Anh/Việt

Lệnh: `/requirement đa ngôn ngữ Anh/Việt, gồm cả thông báo lỗi`

## Đã làm

- [x] Xem câu chữ trên UI đang nằm ở đâu (2026-12-27)

## Còn lại

Xếp theo thứ tự nên làm.

1. [ ] **người dùng** — Gõ `/requirement`, duyệt đổi phạm vi, chốt danh sách ngôn ngữ và ngôn ngữ mặc định
2. [ ] Yêu cầu, ca kiểm thử thủ công và mục backlog được duyệt, commit

## Ghi chú

Các ý dưới là đề xuất, chưa duyệt.

- Đang ở cột "Ngoài phạm vi" của REQUIREMENTS mục 1: phải duyệt đổi phạm vi.
- Dùng `gen-l10n` của Flutter với file `.arb`.
- Phần khó là thông báo lỗi: câu tiếng Anh nằm trong data source và đi thẳng lên UI. `Failure` nên mang loại lỗi, UI chọn câu theo ngôn ngữ. Đổi quy tắc xử lý lỗi, nên cần `architect`.
- Làm sau F14 để dùng lại chỗ lưu và cách chọn thiết lập.
