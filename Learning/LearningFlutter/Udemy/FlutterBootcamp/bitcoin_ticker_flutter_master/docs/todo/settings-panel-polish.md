# Chỉnh giao diện bảng Settings và Console log level

Lệnh: `/requirement làm tối nền phía sau bảng Settings và Console log level, đổi màu câu mô tả mức log`

## Đã làm

- [x] Xem hai bảng ở ba cỡ cửa sổ và chữ 150% (2026-12-29)

## Còn lại

Xếp theo thứ tự nên làm.

1. [ ] **người dùng** — Gõ `/requirement`, duyệt hai chỗ đổi; nên trước B49 để bộ màu Sáng tính luôn lớp phủ
2. [ ] Yêu cầu, ca kiểm thử thủ công và mục backlog được duyệt, commit

## Ghi chú

Người dùng đồng ý ghi lại hai chỗ dưới (2026-12-29); cách làm và thứ tự mới là đề xuất.

- **Nền phía sau tối đi khi bảng mở.** Hiện giá và ký hiệu coin vẫn sáng, bị cắt ngang ở mép bảng nên rối, và trông như vẫn bấm được dù đang bị chặn. Đổi một quyết định cũ: bản thiết kế B56 ghi phần còn lại của cửa sổ không tối đi. Màu, độ đậm lớp phủ và tương phản chữ trên kính cần xét lại.
- **Câu mô tả mức log dùng màu của nhãn** (`#CECFCC`). Hiện cùng màu, cùng cỡ với các giá trị ngay dưới nên khó tách. Không tốn thêm chiều cao.
- **Còn mở:** bảng chọn loại tiền có tối nền theo không.
- **Không đổi:** cỡ chữ, đệm và khe. Chỗ trống đang dành cho phần `Theme` của F14; nới ra thì bảng phải cuộn ở cửa sổ cao 470.
