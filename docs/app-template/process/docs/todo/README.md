# ToDo — ý tưởng ghi nhanh

Chỗ ghi ý tưởng chưa chốt. Chưa phải yêu cầu, chưa phải việc được giao: agent không cài đặt gì từ thư mục này.

## Thứ tự nên làm

Chưa có.

## Đang chờ

| Ý tưởng | Ngày ghi | Đang ở đâu | Chi tiết |
| --- | --- | --- | --- |

## Cách dùng

- **Ghi nhanh:** thêm một dòng vào bảng trên, một câu là đủ.
- **Đã bàn thêm:** tạo file `<tên-ngắn>.md` trong thư mục này theo mẫu dưới và dẫn link từ bảng.
- **Có tiến triển:** tick trong file của ý đó, rồi sửa cột "Đang ở đâu" và phần "Thứ tự nên làm" ở trang này.
- **Muốn làm:** gõ `/requirement <ý tưởng>`. Khi yêu cầu đã commit vào [REQUIREMENTS.md](../REQUIREMENTS.md) và [BACKLOG.md](../BACKLOG.md), bỏ dòng đó khỏi bảng và tick ở "Thứ tự nên làm"; từ lúc đó tiến độ chỉ theo dõi ở BACKLOG. File chi tiết thì hỏi người dùng trước khi xoá.
- Repo có thể công khai: không ghi thông tin cá nhân hay nội bộ công ty.

```markdown
# <Tên ý tưởng>

Lệnh: `/requirement <ý tưởng>`

## Đã làm
- [x] <việc> (<ngày>)

## Còn lại
Xếp theo thứ tự nên làm.
1. [ ] <việc>

## Ghi chú
<vì sao, phạm vi, điều còn mở; ghi rõ phần nào người dùng đã đồng ý, phần nào mới là đề xuất>
```
