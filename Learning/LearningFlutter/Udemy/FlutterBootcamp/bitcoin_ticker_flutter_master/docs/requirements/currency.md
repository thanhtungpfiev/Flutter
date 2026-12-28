# Yêu cầu: Loại tiền

Chọn, nhớ và khóa loại tiền. Trạng thái của từng yêu cầu ở [REQUIREMENTS.md](../REQUIREMENTS.md) mục 2.

## F2 — Đổi loại tiền

- Chọn trong bảng chọn loại tiền thì tải lại giá.
- Kết quả của loại tiền cũ về muộn không ghi đè loại tiền mới.

## F6 — Nhớ loại tiền đã chọn

- Mở lại app thì nút loại tiền và giá dùng loại tiền lần trước.
- Giá trị đã lưu không nằm trong `currenciesList` thì dùng `defaultCurrency`.
- Lưu thất bại không chặn việc xem giá.

## F9 — Khóa chọn loại tiền khi đang tải

- Trong lúc tải (thanh tiến trình đang chạy), nút loại tiền bị tắt giống nút Refresh: mờ đi, vẫn hiện loại tiền đang tải, bấm vào không mở bảng chọn.
- Tải xong, dù thành công hay lỗi, nút bật lại.
- Tiêu chí của F2 (kết quả của loại tiền cũ về muộn không ghi đè) vẫn giữ.
