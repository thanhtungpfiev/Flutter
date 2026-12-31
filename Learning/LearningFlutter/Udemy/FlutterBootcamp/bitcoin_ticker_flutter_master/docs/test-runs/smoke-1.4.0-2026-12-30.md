# Kết quả smoke test — 1.4.0 — 2026-12-30

| | |
| --- | --- |
| Bản build | `dist/bitcoin_ticker-1.4.0-windows.zip` (11.469.046 byte), code tại commit `8c2a9c3` cộng thay đổi phiên bản chưa commit (`pubspec.yaml`, CHANGELOG, USER_MANUAL, release note) |
| Môi trường | Windows 11 (10.0.26200), mạng: không ghi |
| Người chạy | Chủ repo, báo kết quả ngày 2026-12-31 |
| Đặc tả | [MANUAL_TEST.md](../MANUAL_TEST.md) tại commit `8c2a9c3`, 43 ca đang áp dụng (23 Cao, 19 Trung bình, 1 Thấp), chạy theo thứ tự ở mục 5 |

| Ca | Ưu tiên | Mạng | Kết quả | Thực tế (chỉ ghi khi không đạt hoặc không chạy được) | Bug |
| --- | --- | --- | --- | --- | --- |
| ST-NF-01 Cài từ file zip và khởi động | Cao | có | Đạt | | |
| ST-F1-01 Xem giá ba coin khi mở app | Cao | có | Đạt | | |
| ST-F7-01 Hiện giá đã lưu khi mở app | Cao | có | Đạt | | |
| ST-F1-02 Định dạng giá theo loại tiền | Cao | có | Đạt | | |
| ST-F2-01 Đổi loại tiền | Cao | có | Đạt | | |
| ST-F9-01 Nút loại tiền bị khóa khi đang tải | Trung bình | có | Đạt | | |
| ST-F4-01 Tải lại bằng nút Refresh | Cao | có | Đạt | | |
| ST-F8-01 Tự làm mới giá | Cao | có | Đạt | | |
| ST-F12-01 Nhãn giờ luôn hiện và đổi sau mỗi lần tải | Cao | có | Đạt | | |
| ST-F5-01 Báo lỗi dễ hiểu khi mất mạng | Cao | có | Đạt | | |
| ST-F9-02 Nút loại tiền mở lại sau khi tải lỗi | Cao | tắt | Đạt | | |
| ST-F7-02 Giữ giá đã lưu khi mất mạng | Cao | tắt | Đạt | | |
| ST-F10-01 Tải lại thì ẩn thông báo lỗi cũ | Trung bình | tắt | Đạt | | |
| ST-F7-03 Loại tiền chưa từng tải khi mất mạng | Trung bình | tắt | Đạt | | |
| ST-F4-02 Thử lại sau lỗi bằng Retry | Cao | tắt | Đạt | | |
| ST-F8-02 Tự làm mới bị lỗi thì im lặng | Cao | có | Đạt | | |
| ST-F8-03 Lỗi do người dùng bấm vẫn được báo | Trung bình | tắt | Đạt | | |
| ST-F12-02 Nhãn đổi màu khi giá cũ | Cao | có | Đạt | | |
| ST-F13-04 Thông báo lỗi không che giá | Cao | có | Đạt | | |
| ST-F1-03 Đổi kích thước cửa sổ | Trung bình | có | Đạt | | |
| ST-F11-01 Kích thước cửa sổ tối thiểu | Trung bình | có | Đạt | | |
| ST-F13-01 Giao diện mới khi có giá | Trung bình | có | Đạt | | |
| ST-F13-02 Bố cục theo cỡ cửa sổ | Trung bình | có | Đạt | | |
| ST-F13-03 Bảng chọn loại tiền | Cao | có | Đạt | | |
| ST-F15-01 Log ghi lần mở app và lần tải giá | Trung bình | có | Đạt | | |
| ST-F15-02 Log ghi lỗi gốc khi mất mạng | Trung bình | có | Đạt | | |
| ST-F17-01 Log ghi vị trí trong mã nguồn | Trung bình | có | Đạt | | |
| ST-F17-02 Màu theo mức trên console | Thấp | có | Đạt | | |
| ST-F16-01 Mở và đóng bảng Settings | Cao | có | Đạt | | |
| ST-F16-02 Đổi mức log có hiệu lực ngay | Cao | có | Đạt | | |
| ST-F16-03 Nhớ mức log đã chọn | Trung bình | có | Đạt | | |
| ST-F16-04 Bảng Settings ở cửa sổ nhỏ nhất và khi không ghi được log | Trung bình | có | Đạt | | |
| ST-F16-05 Mức log của console chỉ dành cho dev | Trung bình | có | Đạt | | |
| ST-F18-01 Nền tối đi khi mở bảng Settings | Trung bình | có | Đạt | | |
| ST-F18-02 Câu mô tả có màu theo mức log | Trung bình | có | Đạt | | |
| ST-F14-01 Đổi giao diện bằng công tắc | Cao | có | Đạt | | |
| ST-F14-02 Nhớ giao diện đã chọn | Cao | có | Đạt | | |
| ST-F14-03 Theo chế độ của Windows | Cao | có | Đạt | | |
| ST-F14-04 Bản Sáng đọc được ở mọi trạng thái | Trung bình | có | Đạt | | |
| ST-F6-01 Nhớ loại tiền đã chọn | Cao | có | Đạt | | |
| ST-F15-03 Chỉ giữ log của 5 ngày | Trung bình | có | Đạt | | |
| ST-F15-04 Không ghi được log thì app vẫn chạy | Cao | có | Đạt | | |
| ST-NF-02 Đóng app | Trung bình | có | Đạt | | |

Kết quả ghi một trong ba: `Đạt`, `Không đạt` (kèm số thao tác sai và nguyên văn thứ đã thấy), `Không chạy được` (kèm lý do).

## Quan sát khác

## Kết luận

`ĐẠT` — 43/43 ca đạt (23 Cao, 19 Trung bình, 1 Thấp). Không có ca nào không đạt. Người dùng báo kết quả chung cho cả 43 ca trong hội thoại.
