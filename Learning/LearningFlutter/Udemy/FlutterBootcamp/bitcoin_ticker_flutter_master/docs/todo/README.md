# ToDo — ý tưởng ghi nhanh

Chỗ ghi ý tưởng chưa chốt. Chưa phải yêu cầu, chưa phải việc được giao: agent không cài đặt gì từ thư mục này.

## Thứ tự nên làm

**Việc kế tiếp:** gõ `/requirement` cho phần đa ngôn ngữ (lệnh có sẵn trong [localization.md](localization.md)).

1. [x] Chốt yêu cầu ghi log: F15, mục B53 và B54 ([BACKLOG.md](../BACKLOG.md))
2. [ ] Chốt yêu cầu đa ngôn ngữ
3. [ ] Chốt yêu cầu Android và nhiều cỡ màn hình
4. [ ] Người dùng chốt thứ tự cài đặt, gồm cả vị trí của B12

Bước 1–3 chỉ đưa vào backlog, chưa viết code. Thứ tự cài đặt đang nghiêng về (đề xuất, chưa chốt):

ghi log (F15, F16) và F14 → phát hành 1.4.0 → B12 → đa ngôn ngữ → Android

- Ghi log trước: các tính năng sau có lỗi thì đã có log để tra, và B12 có sẵn mẫu log.
- Đa ngôn ngữ sau F14: dùng lại chỗ lưu và cách chọn thiết lập.
- Android cuối: lớn nhất, B12 không nên chờ.

## Đang chờ

| Ý tưởng | Ngày ghi | Đang ở đâu | Chi tiết |
| --- | --- | --- | --- |
| Đa ngôn ngữ Anh/Việt | 2026-12-27 | Mới có đề xuất | [localization.md](localization.md) |
| Chạy trên Android, co giãn theo nhiều cỡ màn hình | 2026-12-27 | Mới có đề xuất | [android-responsive.md](android-responsive.md) |
| Chỉnh bảng `Settings` và `Console log level`: tối nền phía sau, đổi màu câu mô tả; nên làm trước B49 | 2026-12-29 | Mới có đề xuất | [settings-panel-polish.md](settings-panel-polish.md) |

## Cách dùng

- **Ghi nhanh:** thêm một dòng vào bảng trên, một câu là đủ.
- **Đã bàn thêm:** tạo file `<tên-ngắn>.md` trong thư mục này theo mẫu dưới và dẫn link từ bảng.
- **Có tiến triển:** tick trong file của ý đó, rồi sửa cột "Đang ở đâu" và "Việc kế tiếp" ở trang này.
- **Muốn làm:** gõ `/requirement <ý tưởng>`. Khi yêu cầu đã commit vào [REQUIREMENTS.md](../REQUIREMENTS.md) và [BACKLOG.md](../BACKLOG.md), bỏ dòng đó khỏi bảng và tick ở "Thứ tự nên làm"; từ lúc đó tiến độ chỉ theo dõi ở BACKLOG. File chi tiết thì hỏi người dùng trước khi xoá.
- Repo công khai: không ghi thông tin cá nhân hay nội bộ công ty.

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
