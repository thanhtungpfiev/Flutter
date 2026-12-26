# Giao diện — bitcoin_ticker

File này ghi giao diện **đang có** của app; agent `ui-designer` làm chủ. Đổi một giá trị trong code thì sửa ở đây trong cùng commit.

Cột Nguồn: `main.dart` là `lib/main.dart`; `price_screen.dart`, `crypto_card.dart`, `bottom_bar.dart`, `currency_panel.dart`, `error_notice.dart`, `glass_panel.dart`, `coin_rate_remote_data_source.dart` nằm trong `lib/features/coin_rates/`. "theme" là giá trị mặc định của `ThemeData` dựng trong `main.dart`, không viết trong code app; đo ngày 2026-12-25 với `material_ui` 1.14.0, nâng package thì đo lại.

## Màu

Mọi màu lấy từ bảng Dracula hoặc pha từ bảng đó (F13). Mã màu chỉ nằm ở `dracula_colors.dart` (`DraculaColors`); file ở cột Nguồn dùng tên lấy từ đó.

| Thành phần | Giá trị | Tương phản | Nguồn |
| --- | --- | --- | --- |
| Nền màn hình | `#191A21` | — | `main.dart` |
| Thẻ: nền; tên coin, giá và `?`; mã loại tiền | `#282A36`; `#F8F8F2`; `#CECFCC` (`#F8F8F2` 80% trên nền thẻ) | 13,36:1; 9,10:1 | `crypto_card.dart` |
| Màu nhận diện, dùng cho mã coin: BTC; ETH; LTC | `#BD93F9`; `#FF79C6`; `#8BE9FD` | 5,90:1; 5,97:1; 10,29:1 | `crypto_card.dart` |
| Hình ký hiệu coin: ba cột; ba hàng và xếp dọc | màu nhận diện mờ 50%, không có chữ đè lên; mờ 25%, chỉ tên coin và giá được đè lên | tên và giá trên hình 25%, BTC; ETH; LTC: 8,40:1; 8,55:1; 6,85:1 | `crypto_card.dart` |
| Kính (chỉ thanh đáy, thông báo lỗi và bảng chọn loại tiền): làm mờ phía sau; lớp phủ; viền; bóng | sigma 22, độ đậm màu 1,7 lần; `#21222C` 78%; 1 px `#F8F8F2` 20%; `#0F0F14` 45%, lệch xuống 18, nhoè 40 | — | `glass_panel.dart` |
| Trên kính: nhãn giờ và câu lỗi; nhãn giờ cảnh báo | `#F8F8F2`; `#FFB86C` | 7,41:1; 4,64:1 khi phía sau là `#F8F8F2` | `bottom_bar.dart`; `error_notice.dart` |
| Trên kính: `Retry` trên nền `#F8F8F2` 8%; khi rê chuột, nền 12% | `#8BE9FD`; `#F8F8F2` | 4,67:1; 5,45:1 | `error_notice.dart` |
| Nút loại tiền: nền đặc; chữ và mũi tên | `#BD93F9`; `#21222C` | 6,55:1 | `bottom_bar.dart` |
| Nút Refresh: hình; nền nút | `#F8F8F2`; `#F8F8F2` 8% | — | `bottom_bar.dart` |
| Nút bị khoá lúc đang tải | cả nút mờ 45% | không tính | `bottom_bar.dart` |
| Thanh tiến trình: phần chạy; không có rãnh | `#50FA7B` | — | `main.dart` |
| Chấm của thông báo lỗi (trang trí) | `#FF5555` | — | `error_notice.dart` |
| Vòng focus của nút: 2 px, cách nút 2 px; trên nút loại tiền chỉ hiện khi thao tác cuối là bàn phím (Tab, Enter, Space, Esc, mũi tên) | `#8BE9FD` | — | `glass_panel.dart` |
| Bảng chọn: mã trên kính; mã đang dùng trên nền đặc | `#F8F8F2`; `#21222C` trên `#BD93F9` | 7,41:1 khi phía sau là `#F8F8F2`; 6,55:1 | `currency_panel.dart` |
| Bảng chọn: vòng focus của ô, 2 px, vẽ trong mép ô | `#8BE9FD` | — | `currency_panel.dart` |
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
| Nhãn giờ, khoảng dòng của font, giãn chữ 0; Rộng và Vừa một dòng; Nhỏ hai dòng | 15; 15; 12 | `bottom_bar.dart` |
| Mã trên nút loại tiền, đậm 700, khoảng dòng 1,2: Rộng và Vừa; Nhỏ | 17; 15 | `bottom_bar.dart` |
| Mã trong bảng chọn, đậm 600, khoảng dòng 1,2, giãn chữ 0; lớn theo cỡ chữ Windows tới khi đầy ô thì dừng | 15 | `currency_panel.dart` |
| Câu lỗi và `Retry` (đậm 700): Rộng và Vừa; Nhỏ. Câu lỗi được xuống dòng | 16; 14 | `error_notice.dart` |

Giá luôn một dòng: dài hơn chỗ có sẵn thì thu nhỏ cho vừa, không cắt.

## Khoảng cách

Đơn vị là px logic.

| Chỗ | Giá trị | Nguồn |
| --- | --- | --- |
| Quanh các thẻ; khe giữa hai thẻ | Rộng 20 cả bốn phía; 16. Vừa và Nhỏ: ngang 12, trên 12, dưới chừa đủ thanh đáy (và thông báo nếu có) cộng 8; 8 | `price_screen.dart` |
| Trong thẻ, Rộng | bo góc 28; ngang 30, trên 32; tên tới giá 28, giá tới loại tiền 4 | `crypto_card.dart` |
| Trong thẻ, Vừa và Nhỏ | bo góc 22; ngang 18, dọc ít nhất 8; giữa hai dòng 2 | `crypto_card.dart` |
| Hình ký hiệu, Rộng | `V` = từ đáy dòng loại tiền tới mép trên thanh đáy (cách đáy thẻ 88); canh giữa ngang; đáy nét của `₿` cách mép đó 24, hoặc 15% `V` nếu nhỏ hơn; `V` dưới 35 thì không vẽ | `crypto_card.dart` |
| Hình ký hiệu, Vừa và Nhỏ; xếp dọc | `V` = chiều cao thẻ; nét của `₿` canh giữa dọc; tâm lệch trái 46 so với giữa thẻ; xếp dọc thì đúng giữa | `crypto_card.dart` |
| Thanh đáy | cách đáy cửa sổ 44 (Rộng) hoặc 12; cao 64, bo góc 32, đệm 8; khe 12 (Nhỏ 8), nhãn đệm ngang 8 (Nhỏ 0); Rộng và Vừa canh giữa, rộng theo nội dung; Nhỏ rộng hết trừ lề 12, hai nút ở hai đầu kể cả khi chưa có nhãn | `price_screen.dart`; `bottom_bar.dart` |
| Thanh đáy hai tầng (thẻ xếp dọc và có nhãn) | nhãn trên, hai nút dưới, cách 8 | `bottom_bar.dart` |
| Nút loại tiền; Refresh | viên thuốc cao 48, đệm ngang 20 (Nhỏ 14), mũi tên 18 chỉ lên, chỉ xuống khi bảng mở; tròn 48, hình 22 | `bottom_bar.dart` |
| Bảng chọn: chỗ đặt | canh giữa, trên thanh đáy 12 (Rộng) hoặc 8; chiếm chỗ của thông báo lỗi, được che thẻ, không che thanh đáy; bóng không đè lên thanh | `price_screen.dart` |
| Bảng chọn: lưới | bo góc 28, đệm 12, khe 4. Vừa và Rộng: 7 cột × 3 hàng, ô 68 × 48, cả bảng 524 × 176. Nhỏ và xếp dọc: 5 cột × 5 hàng (`ZAR` một mình), ô cao 44, rộng chia đều (57,2 ở 350), bảng rộng hết trừ lề 12, tối đa 524, cao 260 | `currency_panel.dart` |
| Bảng chọn: ô | bo góc 16; mã đang dùng có nền tím lùi vào 4, bo góc 12; đang tải thì cả lưới mờ 45%, không chọn được, mũi tên và Esc vẫn chạy | `currency_panel.dart` |
| Nhãn giờ | hình 16 trước chữ, cách 8: đồng hồ, hoặc tam giác khi cảnh báo | `bottom_bar.dart` |
| Tiến trình | cao 3, sát mép dưới trong thanh, không đổi chiều cao thanh | `bottom_bar.dart` |
| Thông báo lỗi | trên thanh đáy 12 (Rộng) hoặc 8; cao ít nhất 56, bo góc 28; đệm trái 20, phải 6, dọc 6; chấm 10, khe 16; `Retry` cao 44; rộng theo quy tắc thanh đáy | `price_screen.dart`; `error_notice.dart` |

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
| Nhãn giờ tách hai dòng | ở cỡ Nhỏ và xếp dọc | `price_screen.dart` |
| Nội dung cao hơn cửa sổ | cả màn hình cuộn, không tràn | `price_screen.dart` |

## Thông báo lỗi

Mẫu đang dùng (`error_notice.dart`):

- Thanh kính ngay trên thanh đáy, có chấm đỏ, `Failure.message` và nút `Retry`. Không che giá trên thẻ: ở ba hàng thẻ thấp lại, ở ba cột màn hình cuộn khi chữ sắp chạm.
- Mỗi lúc một thanh; không tự ẩn, mất khi một lần tải bắt đầu.
- Lần tự làm mới lỗi thì không hiện, chỉ nhãn giờ đổi màu và hình.
- Hiện ra thì được đọc cho trình đọc màn hình; không cướp focus.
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
