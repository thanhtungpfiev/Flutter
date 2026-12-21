# Kết quả smoke test — 1.0.0 — 2026-12-15

| | |
| --- | --- |
| Bản build | `dist/bitcoin_ticker-1.0.0-windows.zip`, code tại commit `e015738` |
| Môi trường | Windows 11 (10.0.26200), mạng: không ghi |
| Người chạy | Chủ repo, ngày chạy 2026-12-21 |
| Đặc tả | [MANUAL_TEST.md](../MANUAL_TEST.md), 10 ca đang áp dụng |

| Ca | Ưu tiên | Kết quả | Thực tế (chỉ ghi khi không đạt hoặc không chạy được) | Bug |
| --- | --- | --- | --- | --- |
| ST-NF-01 Cài từ file zip và khởi động | Cao | Đạt | | |
| ST-F1-01 Xem giá ba coin khi mở app | Cao | Đạt | | |
| ST-F1-02 Định dạng giá theo loại tiền | Cao | Đạt | | |
| ST-F2-01 Đổi loại tiền | Cao | Đạt | | |
| ST-F2-02 Đổi loại tiền liên tiếp | Trung bình | Đạt | | |
| ST-F4-01 Tải lại bằng nút Refresh | Cao | Đạt | | |
| ST-F5-01 Báo lỗi dễ hiểu khi mất mạng | Cao | Đạt | | |
| ST-F4-02 Thử lại sau lỗi bằng Retry | Cao | Đạt | | |
| ST-F1-03 Đổi kích thước cửa sổ | Trung bình | Đạt | | |
| ST-NF-02 Đóng app | Trung bình | Đạt | | |

Kết quả ghi một trong ba: `Đạt`, `Không đạt` (kèm số thao tác sai và nguyên văn thứ đã thấy), `Không chạy được` (kèm lý do).

## Quan sát khác

- ST-F1-03: thu cửa sổ nhỏ hết mức thì không tràn, nhưng giá khó đọc. Người dùng đề xuất đặt kích thước tối thiểu cho cửa sổ để giá luôn đọc rõ. Đây là yêu cầu mới, không phải lỗi của 1.0.0; đưa qua `/requirement`.

## Kết luận

`ĐẠT` — 10/10 ca đạt (7 ca Cao, 3 ca Trung bình). Không có ca nào không đạt. Đề xuất giới hạn kích thước cửa sổ ở mục Quan sát khác là yêu cầu mới cho bản sau, không chặn phát hành 1.0.0.
