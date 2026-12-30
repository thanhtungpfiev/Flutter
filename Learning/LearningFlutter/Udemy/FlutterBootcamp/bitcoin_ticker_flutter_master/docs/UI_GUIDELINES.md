# Giao diện — bitcoin_ticker

File này ghi giao diện **đang có** của app; agent `ui-designer` làm chủ. Đổi một giá trị trong code thì sửa ở đây trong cùng commit.

Cột Nguồn: `price_screen.dart`, `crypto_card.dart`, `bottom_bar.dart`, `currency_panel.dart`, `error_notice.dart`, `coin_rate_remote_data_source.dart` nằm trong `lib/features/coin_rates/`; `settings_button.dart`, `settings_panel.dart`, `panel_frame.dart`, `log_level_picker.dart`, `segment_picker.dart`, `theme_picker.dart` nằm trong `lib/features/settings/presentation/widgets/`; `app_theme.dart`, `app_colors.dart`, `glass_panel.dart`, `dracula_colors.dart`, `alucard_colors.dart` nằm trong `lib/core/ui/`; `title_bar.dart` nằm trong `lib/core/platform/`. "theme" là giá trị mặc định của `ThemeData` dựng trong `app_theme.dart`, không viết trong code app; đo ngày 2026-12-25 với `material_ui` 1.14.0, nâng package thì đo lại. Số đầy đủ của nút bánh răng và hai bảng `Settings`, `Console log level` ở [bản thiết kế B56](design/B56-settings-panel.md); lớp phủ phía sau hai bảng và tương phản trong bảng ở [B60](design/B60-dim-behind-panels.md); màu câu mô tả mức log và cách tính tương phản ở [B61](design/B61-log-level-colors.md); phần `Theme` ở [B50](design/B50-theme-switch.md).

## Màu

Hai bộ màu, cùng bố cục, cỡ chữ và chất kính. Người dùng chọn `System`, `Light` hoặc `Dark` trong bảng `Settings`, mặc định `System` (theo Windows); đổi tức thì. Đổi màu ở một bộ thì xét luôn bộ kia.

### Bản Tối

Mọi màu lấy từ bảng Dracula hoặc pha từ bảng đó (F13). Mã màu chỉ nằm ở `dracula_colors.dart` (`DraculaColors`), bản Sáng ở `alucard_colors.dart` (`AlucardColors`); vai trò của từng màu ở `app_colors.dart` (`AppColors`), và file ở cột Nguồn lấy màu theo vai trò từ đó.

| Thành phần | Giá trị | Tương phản | Nguồn |
| --- | --- | --- | --- |
| Nền màn hình | `#191A21` | — | `app_theme.dart` |
| Thẻ: nền; tên coin, giá và `?`; mã loại tiền | `#282A36`; `#F8F8F2`; `#CECFCC` (`#F8F8F2` 80% trên nền thẻ) | 13,36:1; 9,10:1 | `crypto_card.dart` |
| Màu nhận diện, dùng cho mã coin: BTC; ETH; LTC | `#BD93F9`; `#FF79C6`; `#8BE9FD` | 5,90:1; 5,97:1; 10,29:1 | `crypto_card.dart` |
| Hình ký hiệu coin: ba cột; ba hàng và xếp dọc | màu nhận diện mờ 50%, không có chữ đè lên; mờ 25%, chỉ tên coin và giá được đè lên | tên và giá trên hình 25%, BTC; ETH; LTC: 8,40:1; 8,55:1; 6,85:1 | `crypto_card.dart` |
| Kính (chỉ thanh đáy, thông báo lỗi, bảng chọn loại tiền, bảng `Settings` và bảng `Console log level`): làm mờ phía sau; lớp phủ; viền; bóng | sigma 22, độ đậm màu 1,7 lần; `#21222C` 78%; 1 px `#F8F8F2` 20%; `#0F0F14` 45%, lệch xuống 18, nhoè 40 | — | `glass_panel.dart` |
| Trên kính: nhãn giờ và câu lỗi; nhãn giờ cảnh báo | `#F8F8F2`; `#FFB86C` | 7,41:1; 4,64:1 khi phía sau là `#F8F8F2` | `bottom_bar.dart`; `error_notice.dart` |
| Trên kính: `Retry` trên nền `#F8F8F2` 8%; khi rê chuột, nền 12% | `#8BE9FD`; `#F8F8F2` | 4,67:1; 5,45:1 | `error_notice.dart` |
| Nút loại tiền: nền đặc; chữ và mũi tên | `#BD93F9`; `#21222C` | 6,55:1 | `bottom_bar.dart` |
| Nút Refresh: hình; nền nút | `#F8F8F2`; `#F8F8F2` 8% | — | `bottom_bar.dart` |
| Nút bị khoá lúc đang tải | cả nút mờ 45% | không tính | `bottom_bar.dart` |
| Thanh tiến trình: phần chạy; không có rãnh | `#50FA7B` | — | `app_theme.dart` |
| Chấm của thông báo lỗi (trang trí; làm màu chữ trên kính thì `#FF5555` không đủ tương phản, xem dòng câu mô tả mức log) | `#FF5555` | — | `error_notice.dart` |
| Vòng focus của nút: 2 px, cách nút 2 px; trên nút loại tiền, nút bánh răng và mọi thứ trong hai bảng chỉ hiện khi thao tác cuối là bàn phím (Tab, Enter, Space, Esc, mũi tên, Page Up, Page Down) | `#8BE9FD` | trong hai bảng, so với kính: 8,94:1 | `glass_panel.dart` |
| Bảng chọn: mã trên kính; mã đang dùng trên nền đặc | `#F8F8F2`; `#21222C` trên `#BD93F9` | 7,41:1 khi phía sau là `#F8F8F2`; 6,55:1 | `currency_panel.dart` |
| Bảng chọn: vòng focus của ô, 2 px, vẽ trong mép ô | `#8BE9FD` | — | `currency_panel.dart` |
| Nút bánh răng: hình; nền đặc (`#F8F8F2` 8% trên nền màn hình) | `#F8F8F2`; `#2B2C32` | 13,10:1 | `settings_button.dart` |
| Lớp phủ phía sau bảng `Settings`, `Console log level`: kín cửa sổ, trên mọi thứ kể cả nút bánh răng, dưới bóng và kính của bảng; hiện, mất tức thì. Bảng chọn loại tiền không có | `#191A21` 60% | nền hai bảng thành `#33343C` khi phía sau là `#F8F8F2`; các dòng dưới về hai bảng tính trên nền này | `price_screen.dart` |
| Trong hai bảng: tiêu đề và giá trị; nhãn phụ (`Theme`, `Log level`, `Version`…) | `#F8F8F2`; `#CECFCC` | 11,61:1; 7,91:1 | `panel_frame.dart`, `settings_panel.dart`, `segment_picker.dart` |
| Câu mô tả mức log, cả câu, theo mức đang chọn, đổi tức thì: `Debug` và `Off`; `Info`; `Warning`; `Error` | `#CECFCC`; `#50FA7B`; `#FFB86C`; `#FE7674` (`#FF5555` 80% pha `#F8F8F2`) | 7,91:1; 9,02:1; 7,26:1; 4,75:1 | `log_level_picker.dart` |
| Ngăn chọn, chữ và hình: chưa chọn trên nền `#F8F8F2` 8%, ngăn đang rê chuột 12%; đang chọn trên nền đặc `#BD93F9`. Hình ✕ trên nền `#F8F8F2` 8% | `#F8F8F2`; `#21222C` | 9,09:1, 8,03:1; 6,55:1 | `segment_picker.dart`, `panel_frame.dart` |
| Dòng cảnh báo trong bảng; nút chữ trong bảng | như nhãn giờ cảnh báo; như `Retry` | 7,26:1; 7,00:1, rê chuột 8,03:1 | `settings_panel.dart` |
| Chú thích `Refresh`, `Settings`, `Close` khi rê chuột: nền; chữ | `#44475A`; `#F8F8F2` | 8,59:1 | `app_theme.dart` |

### Bản Sáng

Mọi màu lấy từ bảng Alucard Classic hoặc pha từ bảng đó (F14). Nguồn của từng thành phần như bản Tối. Cách pha, bảng đối chiếu từng vai trò và số đo trong app thật: [B49](design/B49-light-palette.md). Tương phản trên kính tính với chỗ tối nhất phía sau, `#1F1F1F`: nền kính thành `#CECBBE`, dùng chung cho thanh đáy, thông báo lỗi và cả ba bảng.

| Thành phần | Giá trị | Tương phản |
| --- | --- | --- |
| Nền màn hình | `#FFFBEB` | — |
| Thẻ: nền; tên coin, giá và `?`; mã loại tiền | `#EFEDDC`; `#1F1F1F`; `#595440` | 13,98:1; 6,44:1 |
| Mã coin: BTC; ETH; LTC | `#644AC9`; `#A3144D`; `#036A96` | 5,30:1; 6,44:1; 5,08:1 |
| Hình ký hiệu coin | màu nhận diện, độ mờ như bản Tối | tên và giá trên hình 25%: 9,77:1; 9,03:1; 9,76:1 |
| Kính: lớp phủ; viền; bóng. Làm mờ, độ đậm màu, cỡ bóng như bản Tối | `#FFFBEB` 78%; `#1F1F1F` 18%; `#1F1F1F` 16% | — |
| Trên kính: chữ chính; cảnh báo | `#1F1F1F`; `#7B3F17` | 10,13:1; 5,03:1 |
| `Retry`, `Open log folder` trên nền `#1F1F1F` 8%; khi rê chuột, nền 12% | `#0E4C66`; `#1F1F1F` | 4,97:1; 8,12:1 |
| Nền tím (nút loại tiền, mã đang dùng, ngăn đang chọn); chữ trên đó | `#644AC9`; `#FFFBEB` | 6,02:1 |
| Nút Refresh, ✕, ngăn chưa chọn: hình hoặc chữ; nền | `#1F1F1F`; `#1F1F1F` 8% | 8,76:1; ngăn rê chuột 8,20:1 |
| Nút bánh răng: hình; nền đặc (`#1F1F1F` 8% trên nền màn hình) | `#1F1F1F`; `#EDE9DB` | 13,56:1 |
| Vòng focus | `#036A96` | trên kính 3,68:1 |
| Thanh tiến trình; chấm của thông báo lỗi | `#14710A`; `#CB3A2A` | trên kính 3,80:1; 3,09:1 |
| Lớp phủ phía sau bảng `Settings`, `Console log level` | `#1F1F1F` 50% | — |
| Trong hai bảng: nhãn phụ | `#595440` | 4,67:1 |
| Câu mô tả mức log: `Debug` và `Off`; `Info`; `Warning`; `Error` | `#595440`; `#175D0F`; `#7B3F17`; `#992536` | 4,67:1; 4,95:1; 5,03:1; 4,83:1 |
| Chú thích khi rê chuột: nền; chữ | `#CFCFDE`; `#1F1F1F` | 10,70:1 |
| Nút bị khoá lúc đang tải | cả nút mờ 45% | không tính |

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
| Bảng `Settings`, khoảng dòng của font, giãn chữ 0: tiêu đề đậm 700; nhãn nhóm đậm 600; cảnh báo và nút chữ (đậm 700) | 20; 13; 14 | `panel_frame.dart`, `segment_picker.dart`, `settings_panel.dart` |
| Bảng `Settings`, Rộng và Vừa; Nhỏ: chữ trong ngăn, đậm 600; mô tả và dòng thông tin | 15; 13 và 14; 13 | `segment_picker.dart`, `log_level_picker.dart`, `settings_panel.dart` |

Giá luôn một dòng: dài hơn chỗ có sẵn thì thu nhỏ cho vừa, không cắt.

## Khoảng cách

Đơn vị là px logic.

| Chỗ | Giá trị | Nguồn |
| --- | --- | --- |
| Quanh các thẻ; khe giữa hai thẻ | Rộng 20, trên 76; 16. Vừa và Nhỏ: ngang 12, trên 64, dưới chừa đủ thanh đáy (và thông báo nếu có) cộng 8; 8 | `price_screen.dart` |
| Trong thẻ, Rộng | bo góc 28; ngang 30, trên 32; tên tới giá 28, giá tới loại tiền 4 | `crypto_card.dart` |
| Trong thẻ, Vừa và Nhỏ | bo góc 22; ngang 18, dọc ít nhất 8; giữa hai dòng 2 | `crypto_card.dart` |
| Hình ký hiệu, Rộng | `V` = từ đáy dòng loại tiền tới mép trên thanh đáy (cách đáy thẻ 88); canh giữa ngang; đáy nét của `₿` cách mép đó 24, hoặc 15% `V` nếu nhỏ hơn; `V` dưới 35 thì không vẽ | `crypto_card.dart` |
| Hình ký hiệu, Vừa và Nhỏ; xếp dọc | `V` = chiều cao thẻ; nét của `₿` canh giữa dọc; tâm lệch trái 46 so với giữa thẻ; xếp dọc thì đúng giữa | `crypto_card.dart` |
| Thanh đáy | cách đáy cửa sổ 44 (Rộng) hoặc 12; cao 64, bo góc 32, đệm 8; khe 12 (Nhỏ 8), nhãn đệm ngang 8 (Nhỏ 0); Rộng và Vừa canh giữa, rộng theo nội dung; Nhỏ rộng hết trừ lề 12, hai nút ở hai đầu kể cả khi chưa có nhãn | `price_screen.dart`; `bottom_bar.dart` |
| Thanh đáy hai tầng (thẻ xếp dọc và có nhãn) | nhãn trên, hai nút dưới, cách 8 | `bottom_bar.dart` |
| Nút loại tiền; Refresh | viên thuốc cao 48, đệm ngang 20 (Nhỏ 14), mũi tên 18 chỉ lên, chỉ xuống khi bảng mở; tròn 48, hình 22 | `bottom_bar.dart` |
| Nút bánh răng | tròn 44, hình 22; ghim góc trên phải, cách hai mép 20 (Rộng) hoặc 12; nội dung cuộn dưới nó | `settings_button.dart` |
| Bảng `Settings`, `Console log level` | giữa cửa sổ, được che mọi thứ; bo góc 28; rộng 524 hoặc bề rộng cửa sổ trừ 24; cao tối đa cửa sổ trừ 24, quá thì cuộn trong bảng. Đệm ngang, trên, dưới 21, 17, 21 (Nhỏ 15, 9, 13); khe giữa khối 12 (Nhỏ 9); ✕ tròn 40, hình 18 | `panel_frame.dart` |
| Ngăn chọn trong bảng | cao ít nhất 44, bo góc 14, khe 4, chia đều một hàng; ngăn hẹp hơn nội dung dài nhất cộng 4 thì hai ngăn một hàng, mỗi nhóm tính riêng. Nhóm `Log level` xếp hai thì nhãn thông tin cũng nằm trên giá trị | `segment_picker.dart` |
| Ngăn `Theme`: hình trước chữ | hình 18, khe 8, canh giữa; `System` `desktop_windows_outlined`, `Light` `light_mode_outlined`, `Dark` `dark_mode_outlined` | `theme_picker.dart` |
| Bảng `Settings`: chiều cao ở chữ 100%, lúc có cảnh báo | Nhỏ 395; Vừa và Rộng 445, chỉ thấp hơn mức tối đa của cửa sổ cao 470 là 1: đừng nới đệm, khe hay cỡ chữ | `settings_panel.dart` |
| Nút chữ trong bảng | cao ít nhất 44, bo góc 22, đệm ngang 18, hình 18, khe 8; bị khoá thì mờ 45% | `settings_panel.dart` |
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
| Thanh tiêu đề | thanh chuẩn của Windows, kiểu sáng hoặc tối theo bản màu app đang hiện, kể cả khi trái với Windows; màu cụ thể, chữ nhạt đi khi cửa sổ không ở phía trước và khoảng 0,3 giây chuyển màu là của Windows, app không đặt ([B51](design/B51-title-bar.md)) | `title_bar.dart`, `windows/runner/flutter_window.cpp` |
| Rộng: ba cột | từ 212 + 948 × cỡ chữ Windows (1160 ở 100%) | `price_screen.dart` |
| Vừa: ba hàng, giá 36 | giữa hai ngưỡng (540–1159 ở 100%) | `price_screen.dart` |
| Nhỏ: ba hàng, giá 26 | hẹp hơn 230 + 310 × cỡ chữ Windows (540 ở 100%) | `price_screen.dart` |
| Thẻ xếp dọc: tên và mã, giá, loại tiền | hẹp hơn 72 + 238 × cỡ chữ Windows; không gặp ở 100% | `price_screen.dart` |
| Nhãn giờ tách hai dòng | ở cỡ Nhỏ và xếp dọc | `price_screen.dart` |
| Nội dung cao hơn cửa sổ | cả màn hình cuộn, không tràn; nút bánh răng và thanh đáy đứng yên | `price_screen.dart` |

## Thông báo lỗi

Mẫu đang dùng (`error_notice.dart`):

- Thanh kính ngay trên thanh đáy, có chấm đỏ, `Failure.message` và nút `Retry`. Không che giá trên thẻ: ở ba hàng thẻ thấp lại, ở ba cột màn hình cuộn khi chữ sắp chạm.
- Mỗi lúc một thanh; không tự ẩn, mất khi một lần tải bắt đầu.
- Lần tự làm mới lỗi thì không hiện, chỉ nhãn giờ đổi màu và hình.
- Hiện ra thì được đọc cho trình đọc màn hình; không cướp focus.
- Câu ngắn, nói điều đã xảy ra hoặc việc nên làm, không dấu chấm cuối, không chi tiết kỹ thuật ([CONVENTIONS.md](CONVENTIONS.md) mục 3).

Không ghi được log không dùng mẫu này: chỉ có một dòng `Cannot write to the log folder` kèm hình tam giác trong bảng `Settings`.

Khi nào ra câu nào: [ARCHITECTURE.md](ARCHITECTURE.md) mục 5.

| Chuỗi | Nguồn |
| --- | --- |
| `No internet connection` | `coin_rate_remote_data_source.dart` |
| `Request timed out` | `coin_rate_remote_data_source.dart` |
| `Too many requests, try again in a minute` | `coin_rate_remote_data_source.dart` |
| `Failed to load coin rates` | `coin_rate_remote_data_source.dart` |
| `Unexpected response from CoinGecko` | `coin_rate_remote_data_source.dart` |
| `Unsupported coin: …` (chỉ khi cấu hình sai, có test chặn) | `coin_rate_remote_data_source.dart` |
