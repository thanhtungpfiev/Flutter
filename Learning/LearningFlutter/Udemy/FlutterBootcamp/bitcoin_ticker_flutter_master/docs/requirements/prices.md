# Yêu cầu: Giá

Xem giá, tải, tự làm mới, báo lỗi, nhãn giờ. Trạng thái của từng yêu cầu ở [REQUIREMENTS.md](../REQUIREMENTS.md) mục 2.

## F1 — Xem giá 3 coin theo loại tiền đang chọn

- Mỗi coin một thẻ gồm tên coin, mã, giá dạng `46,942.50` và mã loại tiền, tách riêng nhau.
- Số thập phân theo từng loại tiền.
- Có phân cách hàng nghìn.

## F3 — Biết app đang tải

- Thanh tiến trình trên thanh đáy.
- Nút Refresh bị tắt trong lúc tải.

## F4 — Tải lại thủ công

- Nút Refresh trên thanh đáy.
- Nút Retry trên thông báo lỗi.

## F5 — Thông báo lỗi dễ hiểu

- Đúng bảng message ở mục 5 của ARCHITECTURE.md.
- Không bao giờ hiện status code hay `e.toString()`.

## F7 — Hiện giá đã lưu

- Mỗi lần tải thành công thì lưu giá kèm thời điểm, theo từng loại tiền.
- Mở app hoặc đổi loại tiền: nếu có giá đã lưu thì hiện ngay kèm nhãn giờ (F12), rồi thay bằng giá mới khi tải xong.
- Tải lỗi thì giữ giá đã lưu và nhãn.
- Tải lại cùng loại tiền khi đang có giá (Refresh, Retry): giá ở nguyên trên thẻ trong lúc tải.
- Chưa từng tải được thì hiện `?` như hiện tại.
- Dữ liệu lưu bị hỏng thì coi như không có.

## F8 — Tự làm mới giá

- Tự tải lại mỗi 60 giây khi app đang mở.
- Không bao giờ có hai request chạy cùng lúc.
- Bấm Refresh hoặc đổi loại tiền thì đếm lại từ đầu.
- Mở bảng chọn loại tiền cũng đếm lại từ đầu, để app không tự làm mới trong lúc người dùng đang chọn.
- Lần tự làm mới bị lỗi thì giữ giá đang hiện, **không** bật thông báo lỗi.
- Chỉ lỗi do người dùng chủ động (mở app, Refresh, Retry, đổi loại tiền) mới bật thông báo lỗi.
- Timer dừng khi Cubit đóng.

## F10 — Không còn thông báo lỗi cũ khi tải lại

- Ngay khi bắt đầu một lần tải mới (Refresh, Retry, đổi loại tiền hay tự làm mới của F8), thông báo lỗi đang hiện bị ẩn.
- Khi đang có một request chạy, mọi yêu cầu tải khác bị bỏ qua, không có request thứ hai.
- Như bản 1.0.0, thông báo lỗi (có nút Retry) không tự ẩn theo thời gian: nó ở lại cho tới khi người dùng bấm Retry hoặc một lần tải mới bắt đầu.

## F12 — Luôn hiện giờ của giá

- **Khi nào hiện**
  - Trên thẻ có giá thì luôn có nhãn ghi giá đó được tải lúc nào, ở mọi trạng thái (tải xong, đang tải, tải lỗi, giá lấy từ bản lưu).
  - Thẻ hiện `?` thì không có nhãn.
- **Chỗ đặt và câu chữ**
  - Nhãn nằm trên thanh đáy, cạnh nút Refresh, có ngày, giờ, phút, giây theo giờ của máy (24 giờ) và múi giờ của máy viết theo độ lệch GMT, dạng `Prices from 24 Dec, 14:05:32 GMT+7` (múi giờ lẻ thì `GMT+5:30`).
  - Ở kích thước cửa sổ tối thiểu (F11) không vừa thì tách nhãn thành hai dòng (`Prices from 24 Dec,` và `14:05:32 GMT+7`), giữ đủ chữ.
- **Khi nào đổi**
  - Mỗi lần tải thành công (mở app, Refresh, Retry, đổi loại tiền, tự làm mới), nhãn đổi sang giờ của lần tải đó cùng lúc với giá, kể cả khi con số không đổi.
  - Đổi loại tiền thì nhãn theo giá của loại tiền mới.
- **Màu**
  - Nhãn có màu bình thường khi giá đến từ lần tải gần nhất; có màu cảnh báo khi giá lấy từ bản lưu hoặc lần tải gần nhất bị lỗi.
  - Trong lúc tải lại cùng loại tiền, giờ và màu của nhãn giữ nguyên tới khi có kết quả.
  - Cả hai màu có độ tương phản với nền kính từ 4,5:1 trở lên, kể cả khi phía sau là chỗ sáng nhất ở bản Tối, chỗ tối nhất ở bản Sáng (F14).
  - Màu cảnh báo đi kèm hình tam giác.
- **Cửa sổ tối thiểu**
  - Nhãn và nút Refresh không bị cắt ở kích thước cửa sổ tối thiểu.
