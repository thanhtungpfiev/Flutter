# Ghi log ra file

Lệnh: `/requirement ghi log ra file để chẩn đoán lỗi, giữ 5 ngày, không đổi giao diện`

## Đã làm

- [x] Xem app đang mất dấu lỗi ở đâu (2026-12-27)
- [x] Người dùng đồng ý phạm vi (2026-12-27)

## Còn lại

Xếp theo thứ tự nên làm.

1. [ ] **người dùng** — Gõ `/requirement`, chọn vào bản 1.4.0 cùng F14 hay để bản sau
2. [ ] Yêu cầu, ca kiểm thử thủ công và mục backlog được duyệt, commit

## Ghi chú

**Vì sao:** `catch (_)` ở hai data source bỏ mất lỗi gốc, và bản release không có console. Khi người dùng báo "không tải được giá" thì không biết do proxy, DNS, chứng chỉ hay JSON lạ.

**Người dùng đã đồng ý (2026-12-27):**

- Lưu ở `%LOCALAPPDATA%\bitcoin_ticker\logs\`, mỗi ngày một file, giữ 5 ngày; dùng lại `package:file`.
- Ghi: mở app kèm phiên bản, mỗi lần tải (loại tiền, thời gian, kết quả), lỗi gốc kèm stack trace, lỗi đọc và ghi file, lỗi không ai bắt, state của Cubit (chỉ tên, không ghi cả bảng giá).
- `AppLogger` truyền qua constructor, không gọi static. Lỗi khi ghi log không được làm hỏng app.
- UI không đổi, vẫn chỉ hiện `Failure.message`. USER_MANUAL thêm cách lấy file log.
- Không làm: màn hình chỉnh mức log, xoay file theo dung lượng, `path_provider`, `shared_preferences`.

**Còn mở:**

- Dùng package `logger` hay tự viết một lớp nhỏ: `architect` quyết.
- Truyền thư mục log từ ngoài vào để sau này dễ thêm Android.
- Vào bản 1.4.0 cùng F14 hay để bản sau.
- Đổi quyết định "Không có logging service" ở ARCHITECTURE mục 7, và dòng tương ứng trong CONVENTIONS, AUDIT_CHECKLIST.
