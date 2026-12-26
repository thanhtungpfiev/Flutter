# Giao diện — bitcoin_ticker

File này ghi giao diện **đang có** của app; agent `ui-designer` làm chủ. Đổi một giá trị trong code thì sửa ở đây trong cùng commit.

Cột Nguồn: `main.dart` là `lib/main.dart`; `price_screen.dart`, `crypto_card.dart`, `coin_rate_remote_data_source.dart` nằm trong `lib/features/coin_rates/`. "theme" là giá trị mặc định của `ThemeData` dựng trong `main.dart`, không viết trong code app; đo ngày 2026-12-25 với `material_ui` 1.14.0, nâng package thì đo lại.

## Màu

Mọi màu lấy từ bảng Dracula hoặc pha từ bảng đó (F13). Mã màu chỉ nằm ở `dracula_colors.dart` (`DraculaColors`); file ở cột Nguồn dùng tên lấy từ đó.

| Thành phần | Giá trị | Tương phản | Nguồn |
| --- | --- | --- | --- |
| Nền màn hình | `#191A21` | — | `main.dart` |
| Thẻ: nền; tên coin, giá và `?`; mã loại tiền | `#282A36`; `#F8F8F2`; `#CECFCC` (`#F8F8F2` 80% trên nền thẻ) | 13,36:1; 9,10:1 | `crypto_card.dart` |
| Màu nhận diện, dùng cho mã coin: BTC; ETH; LTC | `#BD93F9`; `#FF79C6`; `#8BE9FD` | 5,90:1; 5,97:1; 10,29:1 | `crypto_card.dart` |
| Hình ký hiệu coin: ba cột; ba hàng và xếp dọc | màu nhận diện mờ 50%, không có chữ đè lên; mờ 25%, chỉ tên coin và giá được đè lên | tên và giá trên hình 25%, BTC; ETH; LTC: 8,40:1; 8,55:1; 6,85:1 | `crypto_card.dart` |
| `AppBar`: nền, kể cả khi nội dung cuộn bên dưới; tên app và nhãn giờ; nhãn giờ cảnh báo | `#21222C`; `#F8F8F2`; `#FFB86C` | 14,81:1; 9,27:1 | `main.dart`; `price_screen.dart` |
| Nút Refresh; khi tắt | `#F8F8F2`; `#F8F8F2` 38% | 14,81:1; tắt 3,34:1 | `main.dart` |
| Thanh tiến trình: phần chạy; rãnh | `#50FA7B`; `#44475A` | — | `main.dart` |
| Dải chọn loại tiền: nền; chữ và mũi tên; khi tắt; gạch dưới | `#21222C`; `#F8F8F2`; `#F8F8F2` 38%; `#44475A` | 14,81:1; tắt 3,34:1 | `price_screen.dart` |
| Danh sách loại tiền: nền; chữ; dòng đang chọn hoặc có focus | `#44475A`; `#F8F8F2`; phủ `#F8F8F2` 12% | 8,59:1; 6,19:1 | `price_screen.dart`; `main.dart` |
| SnackBar: nền; chữ; `Retry` | `#44475A`; `#F8F8F2`; `#8BE9FD` | 8,59:1; 6,61:1 | `main.dart` |
| Chú thích `Refresh` khi rê chuột: nền; chữ | `#44475A`; `#F8F8F2` | 8,59:1 | `main.dart` |

## Cỡ chữ

Font Segoe UI, lấy từ theme. Ba cỡ cửa sổ (Rộng, Vừa, Nhỏ) ở mục Cửa sổ.

| Chữ | Rộng | Vừa | Nhỏ | Nguồn |
| --- | --- | --- | --- | --- |
| Giá, đậm 600, khoảng dòng 1,1 | 50, giãn chữ −1 | 36 | 26 | `crypto_card.dart` |
| Tên coin; mã coin, đậm 600 | 24; 16 | 17; 13 | 17; 13 | `crypto_card.dart` |
| Mã loại tiền trên thẻ | 18 | 13 | 13 | `crypto_card.dart` |
| Hình ký hiệu coin, đậm 700, không theo cỡ chữ Windows; `V` ở mục Khoảng cách | 0,785 × `V`, tối đa 320 | 0,785 × `V`, tối đa 160 | như Vừa | `crypto_card.dart` |

| Chữ, mọi cỡ cửa sổ | Giá trị | Nguồn |
| --- | --- | --- |
| Nhãn giờ | 11, giãn chữ 0, khoảng dòng 1,1 | `price_screen.dart` |
| Tên app; loại tiền trong dropdown; SnackBar và `Retry` | 22; 16; 14 | theme |

Giá luôn một dòng: dài hơn chỗ có sẵn thì thu nhỏ cho vừa, không cắt.

## Khoảng cách

Đơn vị là px logic.

| Chỗ | Giá trị | Nguồn |
| --- | --- | --- |
| Quanh các thẻ, ngang; dọc; khe giữa hai thẻ | Rộng 20; 20; 16. Vừa và Nhỏ 12; 8; 8 | `price_screen.dart` |
| Trong thẻ, Rộng | bo góc 28; ngang 30, trên 32; tên tới giá 28, giá tới loại tiền 4 | `crypto_card.dart` |
| Trong thẻ, Vừa và Nhỏ | bo góc 22; ngang 18, dọc ít nhất 8; giữa hai dòng 2 | `crypto_card.dart` |
| Hình ký hiệu, Rộng | `V` = từ đáy dòng loại tiền tới đáy thẻ; canh giữa ngang; đáy nét của `₿` cách đáy thẻ 24, hoặc 15% `V` nếu nhỏ hơn; `V` dưới 35 thì không vẽ | `crypto_card.dart` |
| Hình ký hiệu, Vừa và Nhỏ; xếp dọc | `V` = chiều cao thẻ; nét của `₿` canh giữa dọc; tâm lệch trái 46 so với giữa thẻ; xếp dọc thì đúng giữa | `crypto_card.dart` |
| `AppBar` | 60 = thanh 56 + tiến trình 4 | theme; `price_screen.dart` |
| Dải chọn loại tiền | cao 150, đệm dưới 30, sát đáy | `price_screen.dart` |

Nét của hình ký hiệu luôn nằm trọn trong thẻ. Hộp chữ không phải nét: với khoảng dòng 1, nét của `₿` chạy từ 0,125 tới 1,016 lần cỡ chữ tính từ đỉnh hộp, tức lòi khỏi đáy hộp; `Ξ` và `Ł` từ 0,214 tới 0,914.

## Cửa sổ

Đơn vị là px logic.

| Mặt | Giá trị | Nguồn |
| --- | --- | --- |
| Cỡ mở app | 1280 × 720, tính cả khung cửa sổ | `windows/runner/main.cpp` |
| Cỡ tối thiểu | 350 × 470, chỉ vùng nội dung | `windows/runner/flutter_window.cpp` |
| Rộng: ba cột | từ 212 + 948 × cỡ chữ Windows (1160 ở 100%) | `price_screen.dart` |
| Vừa: ba hàng, giá 36 | giữa hai ngưỡng (540–1159 ở 100%) | `price_screen.dart` |
| Nhỏ: ba hàng, giá 26 | hẹp hơn 230 + 310 × cỡ chữ Windows (540 ở 100%) | `price_screen.dart` |
| Thẻ xếp dọc: tên và mã, giá, loại tiền | hẹp hơn 72 + 238 × cỡ chữ Windows; không gặp ở 100% | `price_screen.dart` |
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
