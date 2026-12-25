# Giao diện — bitcoin_ticker

File này ghi giao diện **đang có** của app; agent `ui-designer` làm chủ. Đổi một giá trị trong code thì sửa ở đây trong cùng commit.

Cột Nguồn: `main.dart` là `lib/main.dart`; `price_screen.dart`, `crypto_card.dart`, `coin_rate_remote_data_source.dart` nằm trong `lib/features/coin_rates/`. "theme" là giá trị của `ThemeData.dark()` (đặt trong `main.dart`), không viết trong code app; đo ngày 2026-12-25 với `material_ui` 1.14.0, nâng package thì đo lại.

## Màu

| Thành phần | Giá trị | Tương phản | Nguồn |
| --- | --- | --- | --- |
| Nền màn hình | `Colors.white` `#FFFFFF` | — | `main.dart` |
| Thẻ: nền; chữ | `Colors.lightBlueAccent` `#40C4FF`; `Colors.white` | 1,99:1 | `crypto_card.dart` |
| Thanh chọn loại tiền: nền; chữ; chữ khi tắt | `Colors.lightBlue` `#03A9F4`; `#E6E0E9`; trắng 38% | 2,03:1; tắt 1,42:1 | `price_screen.dart`; theme |
| `AppBar`: nền; tên app và nhãn giờ; nhãn giờ cảnh báo | `#141218` (nội dung cuộn bên dưới: `#211F26`); `#E6E0E9`; `Colors.amber` `#FFC107` | 14,35:1; 11,41:1 (khi cuộn: 12,57:1; 10,00:1) | theme; `price_screen.dart` |
| Nút Refresh; khi tắt | `#CAC4D0`; `#E6E0E9` 38% | 10,91:1 | theme |
| Thanh tiến trình: phần chạy; rãnh | `#D0BCFF`; `#4A4458` | — | theme |
| SnackBar: nền; chữ; `Retry` | `#E6E0E9`; `#322F35`; `#6750A4` | 10,17:1; 4,97:1 | theme |
| Danh sách loại tiền: nền; chữ | `#141218`; `#E6E0E9` | 14,35:1 | theme |

## Cỡ chữ

Font Segoe UI, lấy từ theme.

| Chữ | Giá trị | Nguồn |
| --- | --- | --- |
| Dòng giá trên thẻ | 20 | `crypto_card.dart` |
| Nhãn giờ | 11, giãn chữ 0, khoảng dòng 1,1 | `price_screen.dart` |
| Tên app; loại tiền; SnackBar và `Retry` | 22; 16; 14 | theme |

## Khoảng cách

Đơn vị là px logic.

| Chỗ | Giá trị | Nguồn |
| --- | --- | --- |
| Lề ngoài thẻ | 18 trái, trên, phải; 0 dưới; cộng 4 mỗi phía của `Card` | `crypto_card.dart`; theme |
| Đệm trong thẻ; bo góc; độ nổi | dọc 15, ngang 28; 10; 5 | `crypto_card.dart` |
| `AppBar` | 60 = thanh 56 + tiến trình 4 | theme; `price_screen.dart` |
| Thanh chọn loại tiền | cao 150, đệm dưới 30, sát đáy | `price_screen.dart` |

## Cửa sổ

Đơn vị là px logic.

| Mặt | Giá trị | Nguồn |
| --- | --- | --- |
| Cỡ mở app | 1280 × 720, tính cả khung cửa sổ | `windows/runner/main.cpp` |
| Cỡ tối thiểu | 350 × 470, chỉ vùng nội dung | `windows/runner/flutter_window.cpp` |
| Nhãn giờ tách hai dòng | cửa sổ hẹp hơn 420 × cỡ chữ Windows | `price_screen.dart` |
| Nội dung cao hơn cửa sổ | cả màn hình cuộn, không tràn | `price_screen.dart` |

## Thông báo lỗi

Mẫu đang dùng (`price_screen.dart`):

- SnackBar ở đáy, chữ là `Failure.message`, nút `Retry`.
- Mỗi lúc một thanh; không tự ẩn, mất khi một lần tải bắt đầu.
- Lần tự làm mới lỗi thì không hiện, chỉ nhãn giờ đổi màu.
- Câu ngắn, nói điều đã xảy ra hoặc việc nên làm, không dấu chấm cuối, không chi tiết kỹ thuật ([CONVENTIONS.md](CONVENTIONS.md) mục 3).

Khi nào ra câu nào: [ARCHITECTURE.md](ARCHITECTURE.md) mục 5.

| Chuỗi | Nguồn |
| --- | --- |
| `No internet connection` | `coin_rate_remote_data_source.dart` |
| `Request timed out` | `coin_rate_remote_data_source.dart` |
| `Too many requests, try again in a minute` | `coin_rate_remote_data_source.dart` |
| `Failed to load coin rates` | `coin_rate_remote_data_source.dart` |
| `Unexpected response from CoinGecko` | `coin_rate_remote_data_source.dart` |
| `Unsupported coin: …` (chỉ khi cấu hình sai, có test chặn) | `coin_rate_remote_data_source.dart` |
