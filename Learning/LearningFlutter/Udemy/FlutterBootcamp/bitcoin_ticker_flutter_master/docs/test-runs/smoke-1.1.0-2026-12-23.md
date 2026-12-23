# Kết quả smoke test — 1.1.0 — 2026-12-23

| | |
| --- | --- |
| Bản build | `dist/bitcoin_ticker-1.1.0-windows.zip`, code tại commit `dbc29b5` cộng thay đổi phiên bản chưa commit (`pubspec.yaml`, CHANGELOG, USER_MANUAL, release note) |
| Môi trường | Windows 11 (10.0.26200), mạng: không ghi |
| Người chạy | Chủ repo, ngày chạy 2026-12-23 |
| Đặc tả | [MANUAL_TEST.md](../MANUAL_TEST.md) tại commit `dbc29b5`, 13 ca đang áp dụng (8 Cao, 5 Trung bình), chạy theo thứ tự ở mục 5 |

| Ca | Ưu tiên | Mạng | Kết quả | Thực tế (chỉ ghi khi không đạt hoặc không chạy được) | Bug |
| --- | --- | --- | --- | --- | --- |
| ST-NF-01 Cài từ file zip và khởi động | Cao | có | Đạt | | |
| ST-F1-01 Xem giá ba coin khi mở app | Cao | có | Đạt | | |
| ST-F1-02 Định dạng giá theo loại tiền | Cao | có | Đạt | | |
| ST-F2-01 Đổi loại tiền | Cao | có | Đạt | | |
| ST-F9-01 Dropdown bị khóa khi đang tải | Trung bình | có | Đạt | | |
| ST-F4-01 Tải lại bằng nút Refresh | Cao | có | Đạt | | |
| ST-F5-01 Báo lỗi dễ hiểu khi mất mạng | Cao | có | Đạt | | |
| ST-F9-02 Dropdown mở lại sau khi tải lỗi | Cao | tắt | Đạt | | |
| ST-F10-01 Tải lại thì ẩn thông báo lỗi cũ | Trung bình | tắt | Đạt | | |
| ST-F4-02 Thử lại sau lỗi bằng Retry | Cao | tắt | Đạt | | |
| ST-F1-03 Đổi kích thước cửa sổ | Trung bình | có | Đạt | | |
| ST-F11-01 Kích thước cửa sổ tối thiểu | Trung bình | có | Đạt | | |
| ST-NF-02 Đóng app | Trung bình | có | Đạt | | |

Kết quả ghi một trong ba: `Đạt`, `Không đạt` (kèm số thao tác sai và nguyên văn thứ đã thấy), `Không chạy được` (kèm lý do).

## Quan sát khác

## Kết luận

`ĐẠT` — 13/13 ca đạt (8 Cao, 5 Trung bình). Không có ca nào không đạt.
