# Android và nhiều cỡ màn hình

Lệnh: `/requirement chạy trên Android, bố cục co giãn theo cỡ màn hình điện thoại, máy tính bảng, desktop`

## Đã làm

- [x] Chốt nghĩa "đa màn hình": nhiều cỡ màn hình (2026-12-27)
- [x] Liệt kê chỗ đang phụ thuộc Windows (2026-12-27)

## Còn lại

Xếp theo thứ tự nên làm.

1. [ ] **người dùng** — Gõ `/requirement`, duyệt đổi phạm vi
2. [ ] **người dùng** — Chọn mockup bố cục cho điện thoại và máy tính bảng
3. [ ] Yêu cầu, ca kiểm thử thủ công và mục backlog được duyệt, commit

## Ghi chú

"Đa màn hình" là nhiều cỡ màn hình, không phải nhiều trang (người dùng xác nhận 2026-12-27). Các ý dưới là đề xuất, chưa duyệt.

- Android đang ở cột "Ngoài phạm vi" của REQUIREMENTS mục 1: phải duyệt đổi phạm vi.
- Flutter chung một codebase, không viết native riêng. Android trước; Web sau; iOS và macOS cần máy Mac.
- Chọn bố cục theo kích thước vùng hiển thị, không theo tên nền tảng. Làm bố cục màn hình nhỏ trước, thử ngay trên Windows, rồi tới lưu trữ, rồi mới thêm Android và cách phát hành.
- Cần xử lý: màn hình hẹp hơn 350 hoặc thấp hơn 470, vùng bị hệ thống che, vùng chạm của bảng chọn loại tiền, cỡ chữ hệ thống lớn, tự làm mới khi app chạy nền.
- Chỗ lưu đang phụ thuộc `%LOCALAPPDATA%`; `path_provider` đã bị loại vì kéo `jni` vào bản Windows (ARCHITECTURE mục 7), nên `architect` phải xét lại.
- Test bố cục, `tool/release.sh` và smoke test đang làm riêng cho Windows.
