# Sanity test — bitcoin_ticker

Checklist thủ công do **người dùng** chạy trên bản release trước mỗi lần phát hành. Mất khoảng 10 phút. Mỗi bước mang mã của yêu cầu trong [REQUIREMENTS.md](REQUIREMENTS.md) mà nó kiểm.

## Chuẩn bị

1. Chạy `/release` (hoặc `bash tool/release.sh`) để có bản build trong `dist/`.
2. Giải nén file zip ra một thư mục **ngoài** project và chạy `bitcoin_ticker.exe` từ đó.
3. Đọc mục của phiên bản này trong [CHANGELOG.md](CHANGELOG.md) để biết cái gì mới; dùng [USER_MANUAL.md](USER_MANUAL.md) làm mô tả hành vi đúng.
4. Máy có mạng. Chuẩn bị sẵn cách ngắt mạng nhanh (tắt Wi-Fi hoặc rút cáp).

## Cách ghi

Tick từng bước đạt. Bước nào không đạt: ghi ngắn gọn thấy gì vào cột Ghi chú và dừng phát hành; mỗi bước hỏng là một bug theo [bugs/README.md](bugs/README.md). Xong thì thêm một dòng vào bảng Kết quả ở cuối file, rồi bỏ tick để dùng cho lần sau.

## Các bước

### Bản hiện tại

| # | Mã | Thao tác | Kết quả mong đợi | Đạt | Ghi chú |
| --- | --- | --- | --- | --- | --- |
| 1 | F1, F3 | Mở app | Trong lúc tải có thanh tiến trình dưới thanh tiêu đề. Sau đó ba thẻ BTC, ETH, LTC hiện giá theo USD dạng `1 BTC = 46,942.50 USD` | [ ] | |
| 2 | F1 | So giá BTC với coingecko.com | Lệch không quá vài phần trăm | [ ] | |
| 3 | F2 | Chọn `EUR` trong dropdown | Ba thẻ đổi sang giá kết thúc bằng `EUR`; dropdown hiện `EUR` | [ ] | |
| 4 | F1 | Chọn `JPY` | Giá không có phần thập phân, có dấu phẩy hàng nghìn, ví dụ `7,139,729 JPY` | [ ] | |
| 5 | F2 | Đổi nhanh liên tiếp `USD` → `GBP` → `EUR` | Kết thúc ở giá `EUR`; không có lúc nào dropdown và đơn vị trên thẻ lệch nhau | [ ] | |
| 6 | F3, F4 | Bấm nút Refresh trên thanh tiêu đề | Thanh tiến trình hiện, nút Refresh mờ đi trong lúc tải, rồi giá hiện lại | [ ] | |
| 7 | F5 | Ngắt mạng, bấm Refresh | Thanh thông báo ở đáy hiện `No internet connection` hoặc `Request timed out`, có nút `Retry`. Không có mã lỗi, không có chữ kỹ thuật | [ ] | |
| 8 | F4 | Bật mạng lại, bấm `Retry` trên thanh thông báo | Giá hiện lại | [ ] | |
| 9 | F1 | Thu nhỏ cửa sổ hết mức theo cả hai chiều, rồi phóng to toàn màn hình | Không có sọc vàng đen báo tràn; cửa sổ nhỏ thì cuộn được tới dropdown; cửa sổ lớn thì dropdown nằm sát đáy | [ ] | |
| 10 | — | Đóng app bằng nút X | App thoát hẳn, không còn tiến trình `bitcoin_ticker.exe` trong Task Manager | [ ] | |

### Thêm khi tính năng tương ứng đã làm xong

Các bước dưới đây đã được chốt cùng yêu cầu. Chuyển từng bước lên bảng trên khi mục backlog của nó hoàn thành.

| # | Mã | Thao tác | Kết quả mong đợi | Đạt | Ghi chú |
| --- | --- | --- | --- | --- | --- |
| 11 | F6 | Chọn `GBP`, đợi giá hiện, đóng app, mở lại | Dropdown hiện `GBP` và giá theo `GBP`, không quay về `USD` | [ ] | |
| 12 | F7 | Ngay sau bước 11, để ý lúc app vừa mở | Giá lần trước hiện ngay kèm nhãn `Prices from HH:mm`; khi tải xong thì giá cập nhật và nhãn biến mất | [ ] | |
| 13 | F7 | Đóng app, ngắt mạng, mở lại | Giá lần trước và nhãn `Prices from HH:mm` vẫn hiện; có thông báo lỗi mạng; không có dấu `?` | [ ] | |
| 14 | F7 | Vẫn ngắt mạng, chọn một loại tiền chưa từng chọn | Thẻ hiện `?` kèm đơn vị mới; có thông báo lỗi mạng | [ ] | |
| 15 | F8 | Bật mạng, để app mở hơn 2 phút, không chạm vào | Thanh tiến trình tự hiện khoảng mỗi phút một lần và giá được cập nhật | [ ] | |
| 16 | F8 | Ngắt mạng, để app mở hơn 2 phút, không chạm vào | Giá cũ vẫn hiện kèm nhãn thời điểm; **không** có thanh thông báo lỗi nào bật lên | [ ] | |
| 17 | F8 | Vẫn ngắt mạng, bấm Refresh | Lần này thanh thông báo lỗi có bật lên | [ ] | |

## Kết quả

| Ngày | Phiên bản | Kết quả | Bước hỏng | Người chạy |
| --- | --- | --- | --- | --- |
| | | | | |
