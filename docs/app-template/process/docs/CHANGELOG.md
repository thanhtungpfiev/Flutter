# Nhật ký thay đổi — <app_name>

Ghi những gì **người dùng nhìn thấy** đổi qua từng phiên bản, và cần chạy lại ca nào của [MANUAL_TEST.md](MANUAL_TEST.md). Thay đổi nội bộ (tái cấu trúc, test, công cụ) không ghi ở đây; chúng nằm trong lịch sử git.

Quy tắc:

- Mỗi thay đổi một dòng, viết theo góc nhìn người dùng, kèm mã yêu cầu `F..` hoặc mã debug log.
- Nhóm theo: **Thêm**, **Đổi**, **Sửa**, **Bỏ**, **Giới hạn đã biết**.
- Thay đổi vừa làm xong ghi vào mục "Chưa phát hành", trong cùng commit với code. `/release` chuyển mục đó thành phiên bản mới.
- Số phiên bản `A.B.C`: tính năng mới tăng `B`; chỉ sửa lỗi tăng `C`; thay đổi làm mất dữ liệu đã lưu hoặc bỏ tính năng tăng `A`.

## Chưa phát hành
