# B49 — F14: Bộ màu Sáng

Yêu cầu: F14 "Bản Sáng" và F18 "Bản Sáng" (giữ F11, F12, F13, F16) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — thêm ba file, sửa một file trong `lib/core/ui/`; đổi cách widget lấy màu; dời theme ra khỏi `main.dart`

## Quyết định đáng chú ý

- **Người dùng chưa thấy gì khác.** App vẫn luôn tối, dù Windows đang sáng hay giao diện đã lưu là gì. Không thêm package, không xoá hay đổi tên file nào.
- **Màu đi theo theme.** Một lớp `AppColors` liệt kê 24 vai trò, có đúng hai bộ, Tối và Sáng, gắn vào `ThemeData` bằng `ThemeExtension` có sẵn của Flutter. Widget hỏi `AppColors.of(context)`, không gọi thẳng tên màu Dracula nữa.
- **Mở sẵn đường cho B50 và B51.** B50 chỉ cần đổi `themeMode`. `MaterialApp` tự chuyển theme trong 200 ms và pha được cả màu trong `ThemeExtension`. B51 còn việc tắt hiệu ứng theo Windows và thanh tiêu đề.
- **Quên gắn bộ màu thì báo lỗi ngay**, không lặng lẽ dùng màu Tối. Vì vậy các widget test cũ phải dựng với theme của app; chỉ sửa phần dựng, không sửa `expect`.
- Đã loại: chọn bộ màu theo `Theme.of(context).brightness` (ít code nhất, nhưng độ sáng đổi đột ngột nên màu không chuyển dần được, cản B51); truyền màu qua constructor từng widget; dồn hết vào `ColorScheme` (tên vai trò của Material không khớp: ba màu coin, bốn màu mức log, kính).

## Giao diện

Chỉ đổi màu. Mọi mã và độ đậm của bản Tối giữ nguyên. Công tắc `Theme` (B50), thanh tiêu đề và chuyển màu dần (B51) không thuộc mục này; tới B50 người dùng chưa thấy bản Sáng.

Đo trên bản sao của app đổi sang đúng các màu dưới đây, Segoe UI thật, có vẽ bóng: sáu cỡ cửa sổ 350 × 470 tới 1920 × 1080, chữ 100% và 225%, giá `99,999,999.99`, cuộn từng 14 px. Chưa có dữ liệu chỉ đo ở 350 × 470, chữ 100%. Trong hai bảng chỉ đo `Settings`; `Console log level` cùng kính, cùng màu chữ nên theo cột "Xấu nhất (tính)".

### Bố cục

Không đổi, ở cả ba cỡ và cả hai bảng. Bản Sáng không thêm, bớt hay dời phần tử nào.

### Trạng thái

| Trạng thái | Thấy gì | Bấm được gì |
| --- | --- | --- |
| Bình thường | Nền kem, thẻ xám kem đậm hơn nền một chút, chữ gần đen; thanh đáy kính sáng | Như bản Tối |
| Đang tải | Vạch xanh lá đậm chạy ở mép dưới thanh đáy; nút khoá mờ 45% | Như bản Tối |
| Lỗi | Thanh kính sáng, chấm đỏ, `Retry` xanh dương đậm; nhãn giờ nâu cam kèm tam giác | Như bản Tối |
| Chưa có dữ liệu | `?` cùng màu với giá; không có nhãn giờ | Như bản Tối |
| Dữ liệu cũ | Nhãn giờ nâu cam kèm tam giác | Như bản Tối |
| Bảng chọn loại tiền mở | Bảng kính sáng, mã đang dùng nền tím chữ kem; nền sau không tối đi | Như bản Tối |
| `Settings` hoặc `Console log level` mở | Mọi thứ ngoài bảng tối đi, một lớp, tức thì; thanh tiến trình và thông báo lỗi nằm dưới lớp phủ | Như B60 |

### Chữ

Không đổi.

### Màu

`fg` = `#1F1F1F`. "Pha 70%" là 70% màu gốc và 30% `fg`, làm tròn từng kênh. Một màu Dracula có khi tách thành nhiều màu ở bản Sáng (xanh cyan thành ba, xanh lá thành hai), nên phải đặt màu theo vai trò, không đổi một-một theo tên màu.

| Vai trò | Bản Tối (không đổi) | Bản Sáng | Lấy từ Alucard |
| --- | --- | --- | --- |
| Nền cửa sổ | `#191A21` | `#FFFBEB` | gốc |
| Nền thẻ | `#282A36` | `#EFEDDC` | gốc |
| Chữ chính: tên coin, giá, `?`, nhãn giờ, câu lỗi, mã trong bảng chọn, tiêu đề, giá trị, ngăn chưa chọn; hình Refresh, bánh răng, ✕, đồng hồ | `#F8F8F2` | `#1F1F1F` | gốc |
| Chữ phụ: loại tiền trên thẻ, nhãn trong bảng, câu mô tả `Debug` và `Off` | `#CECFCC` | `#595440` | `#6C664B` pha 75% |
| Mã coin BTC; ETH; LTC | `#BD93F9`; `#FF79C6`; `#8BE9FD` | `#644AC9`; `#A3144D`; `#036A96` | gốc |
| Hình ký hiệu coin | màu coin 50% (ba cột), 25% (ba hàng, xếp dọc) | như bên trái | — |
| Nền tím: nút loại tiền, mã đang dùng, ngăn đang chọn | `#BD93F9` | `#644AC9` | gốc |
| Chữ và mũi tên trên nền tím | `#21222C` | `#FFFBEB` | gốc |
| Kính: lớp phủ | `#21222C` 78% | `#FFFBEB` 78% | gốc |
| Kính: viền 1 px | `#F8F8F2` 20% | `#1F1F1F` 18% | gốc |
| Kính: bóng (lệch 18, nhoè 40) | `#0F0F14` 45% | `#1F1F1F` 16% | gốc |
| Nền nút Refresh, `Retry`, `Open log folder`, ✕, ngăn chưa chọn; khi rê chuột ở `Retry`, `Open log folder` | `#F8F8F2` 8%; 12% | `#1F1F1F` 8%; 12% | gốc |
| Nền đặc của nút bánh răng | `#2B2C32` | `#EDE9DB` | `fg` 8% trên `#FFFBEB` |
| Chữ và hình `Retry`, `Open log folder`; khi rê chuột | `#8BE9FD`; `#F8F8F2` | `#0E4C66`; `#1F1F1F` | `#036A96` pha 60% |
| Vòng focus | `#8BE9FD` | `#036A96` | gốc |
| Cảnh báo: nhãn giờ cũ, dòng `Cannot write…`, câu mô tả `Warning` | `#FFB86C` | `#7B3F17` | `#A34D14` pha 70% |
| Câu mô tả `Info` | `#50FA7B` | `#175D0F` | `#14710A` pha 75% |
| Câu mô tả `Error` | `#FE7674` | `#992536` | `#CB3A2A` 40% + `#A3144D` 40% + `fg` 20% |
| Thanh tiến trình, không rãnh | `#50FA7B` | `#14710A` | gốc |
| Chấm đỏ của thông báo lỗi | `#FF5555` | `#CB3A2A` | gốc |
| Lớp phủ sau hai bảng | `#191A21` 60% | `#1F1F1F` 50% | gốc |
| Chú thích khi rê chuột: nền; chữ | `#44475A`; `#F8F8F2` | `#CFCFDE`; `#1F1F1F` | gốc (màu vùng chọn, cùng vai trò với `#44475A`) |
| Màu phủ của theme: rê chuột; nhấn, loang; khoá | `#F8F8F2` 4%; 12%; 38% | `#1F1F1F` 4%; 12%; 38% | gốc |
| Màu theme còn lại: `secondary`; `error` (chưa chỗ nào vẽ) | `#FF79C6`; `#FF5555` | `#A3144D`; `#CB3A2A` | gốc |
| Thanh cuộn của theme: thường; rê chuột; kéo | chữ chính 30%; 65%; 75% | chữ chính 10%; 50%; 60% | mặc định của `material_ui` 1.14.0 khi theme là loại sáng |

Phần kính còn lại (làm mờ sigma 22, tăng màu 1,7 lần) và nút khoá mờ 45% dùng chung.

**Kính xấu nhất.** Phía sau là `#1F1F1F` nguyên chất thì nền kính thành `#CECBBE`: `#FFFBEB` × 0,78 + `#1F1F1F` × 0,22. Đã thử đủ 16 màu Alucard, để nguyên và phủ thêm `fg` 18–60%: không màu nào cho nền tối hơn. Vẽ thật `GlassPanel` trên `#1F1F1F` cũng ra `#CECBBE`. Bóng và lớp phủ của bản Sáng cùng màu `#1F1F1F` nên không làm chỗ xấu nhất tệ hơn; vì vậy hai bảng dùng chung nền xấu nhất này với thanh đáy (bản Tối thì khác, xem [B60](B60-dim-behind-panels.md)). Bóng của Flutter vẽ cả dưới kính nên ở bản Sáng phải tính nó vào.

| Chữ, hình | Nền xấu nhất | Xấu nhất (tính) | App thật, thấp nhất |
| --- | --- | --- | --- |
| Trên thẻ: tên, giá, `?`; loại tiền | `#EFEDDC` | 13,98:1; 6,44:1 | loại tiền 5,24:1, cạnh kính |
| Mã BTC; ETH; LTC | `#EFEDDC` | 5,30; 6,44; 5,08:1 | 5,00; 6,09; 4,80:1, cạnh kính |
| Tên và giá trên hình 25%, BTC; ETH; LTC | `#CCC4D7`; `#DCB7B8`; `#B4CCCB` | 9,77; 9,03; 9,76:1 | 8,17:1 |
| Nhãn giờ, câu lỗi, mã trong bảng chọn, tiêu đề, giá trị | `#CECBBE` | 10,13:1 | khoảng 11,2:1 |
| Mã trong bảng chọn: rê chuột; nhấn giữ | `#CECBBE` + 4%; + 4%, 12%, 12% | 9,43; 6,21:1 | — |
| Nhãn trong bảng; câu mô tả `Debug`, `Off` | `#CECBBE` | **4,67:1** | 5,19:1 |
| Câu mô tả `Error` | `#CECBBE` | 4,83:1 | 5,50:1 |
| Câu mô tả `Info` | `#CECBBE` | 4,95:1 | 5,48:1 |
| Cảnh báo, ở thanh đáy và trong bảng | `#CECBBE` | 5,03:1 | 6,42; 5,57:1 |
| `Retry`, `Open log folder`: thường; rê chuột | `#C0BDB1`; `#B9B6AB` | 4,97; 8,12:1 | 5,59:1 |
| Ngăn chưa chọn, hình ✕ và Refresh: thường; ngăn rê chuột; ngăn nhấn giữ | `#C0BDB1` | 8,76; 8,20; 5,48:1 | 10,03:1 |
| Chữ trên nền tím; bánh răng; chú thích | `#644AC9`; `#EDE9DB`; `#CFCFDE` | 6,02; 13,56; 10,70:1 | — |

Câu `Info` và cảnh báo trong bảng đo lúc lớp phủ còn thử ở 60%; với 50% nền sáng hơn nên cao hơn.

Không phải chữ, mức 3:1: vòng focus 3,68:1 trên kính, 4,93:1 cạnh nút bánh răng, 5,78:1 trên nền cửa sổ; tiến trình 3,80:1; chấm đỏ 3,09:1; nút tím trên kính 3,84:1. Trang trí, không áp mức: hình coin 50% từ 2,12:1; viền kính 1,40:1; nền thẻ so với nền cửa sổ 1,14:1 (bản Tối 1,22:1).

**Vì sao:**

- **Bóng 16%** thay vì 18% của mockup: chỗ bóng đậm nhất ngoài kính là khoảng 12%, mã `LTC` nằm đó còn 4,55:1. Để 18% thì có chỗ xuống 4,48:1.
- **Lớp phủ 50%**, chọn trong 40%, 50%, 60%. Nền cửa sổ thành `#8F8D85`, thẻ `#87867E`, giá còn 4,51:1 so với thẻ (đang 13,98). Ở 40% giá còn 5,89:1, vẫn rối ở mép bảng; ở 60% nền thành `#797771`, gần như chuyển sang giao diện tối. Lớp phủ không tính tương phản theo F18; chữ trong bảng đạt ở cả ba mức.
- **Đỏ của `Error` pha thêm hồng**: chỉ pha `#CB3A2A` với `fg` cho đủ tương phản thì ra nâu đỏ `#973227`, độ lệch CIEDE2000 so với nâu cam của `Warning` chỉ 12,0. `#992536` lệch 18,9, nhìn rõ là đỏ. `Info` lệch 40,4 so với `Warning`, 19,9 so với `Debug`.

### Bàn phím và trình đọc màn hình

Không đổi. Vòng focus vẫn 2 px, cách nút 2 px; ô trong bảng chọn vẽ trong mép ô, cách nền tím bằng khe kính.

### Cỡ chữ lớn (tới 225%)

Không đổi; các số "App thật" đã gồm 225%.

### Ràng buộc cho `designer`

- Theme của bản Sáng phải là loại sáng (`Brightness.light`): thanh cuộn mặc định đổi độ đậm theo nó.
- Hình ký hiệu, nền tím và thanh tiến trình giữ màu gốc; chỉ chữ trên kính dùng bản pha đậm. Đừng gộp `#036A96` với `#0E4C66`, hay `#14710A` với `#175D0F`.

### Người dùng quyết

Không có điểm nào chờ. Khác mockup F14, đều dưới mức người dùng thấy khác rõ:

- Bóng giữ lệch 18, nhoè 40 như bản Tối (mockup 12, 32) vì F14 đòi chất kính như bản Tối; độ đậm 16% như trên.
- Chữ phụ, cảnh báo, chữ nút: `#595440`, `#7B3F17`, `#0E4C66` thay `#5B563F`, `#7D380C`, `#02496B`, vì ba mã của mockup không phải pha đúng từ bảng Alucard.
- Viền kính sẫm như mockup, dù F13 ghi "viền sáng": viền sáng không thấy được trên nền kem.

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core/ui | `alucard_colors.dart` | thêm | `AlucardColors`: chỉ các màu Alucard được dùng, và sáu màu pha ở bảng Màu, mỗi màu pha có comment tỉ lệ |
| core/ui | `app_colors.dart` | thêm | `AppColors`. Sau mục này là file duy nhất import `DraculaColors`, `AlucardColors` |
| core/ui | `app_theme.dart` | thêm | `appTheme`, dời từ `_draculaTheme()` của `main.dart`, giữ comment "dựng lại mỗi lần gọi". Một biểu thức cho cả hai bộ; nền rê chuột, nhấn, khoá tính từ `text` |
| core/ui | `glass_panel.dart` | sửa | Ba màu kính lấy từ `AppColors`; vòng focus thành hàm. Số 78% cũng đúng cho bản Sáng, sửa comment |
| — | `main.dart` | sửa | `MyApp` có `themeMode`; `MaterialApp(theme: appTheme(Brightness.light), darkTheme: appTheme(Brightness.dark), themeMode: themeMode)`. `createApp()` không đổi |
| coin_rates | `price_screen.dart`, `bottom_bar.dart`, `crypto_card.dart`, `currency_panel.dart`, `error_notice.dart` | sửa | Thay `DraculaColors` bằng vai trò. Cột màu của `_coins` thành `Color Function(AppColors)`: tên, ký hiệu, màu của một coin vẫn ở một chỗ |
| settings | `log_level_picker.dart`, `panel_frame.dart`, `settings_button.dart`, `settings_panel.dart` | sửa | Như trên |

```dart
// app_colors.dart
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors._({ /* required, đủ 24 trường */ });
  static final AppColors dark;   // final, không const: độ đậm viết bằng withValues như hiện nay
  static final AppColors light;
  static AppColors of(BuildContext context); // theme không có AppColors thì lỗi

  final Color window, card, text, mutedText, coinBtc, coinEth, coinLtc,
      accent, onAccent, glassTint, glassEdge, glassShadow,
      controlFill, controlFillHovered, // nền nút 8%, 12%
      gearFill, action /* chữ Retry, Open log folder */, focusRing, warning,
      levelInfo, levelError, progress, errorDot, scrim, tooltipFill;

  AppColors copyWith(); // trả chính nó: app không đổi lẻ màu nào
  AppColors lerp(AppColors? other, double t); // đủ 24 trường
}
ThemeData appTheme(Brightness brightness);                         // app_theme.dart
BorderSide focusRingSide(AppColors colors);                        // glass_panel.dart
WidgetStateProperty<BorderSide?> focusRing(AppColors colors);      // glass_panel.dart
const MyApp({super.key, required String startCurrency, required bool hasConsole,
    ThemeMode themeMode = ThemeMode.dark});                        // main.dart
```

- Giá trị từng trường: bảng Màu ở trên; độ đậm (78%, 20%, 45%…) nằm luôn trong màu, viết `0.78` chứ không `0xC7`, để bản Tối bằng đúng giá trị cũ. `ColorScheme.secondary` là `coinEth`, `error` là `errorDot`; câu mô tả `Warning` dùng `warning`, `Debug` và `Off` dùng `mutedText`.
- `appTheme` dùng `ColorScheme(brightness: …)`. So với `ColorScheme.dark` cũ chỉ khác hai trường `background`, `onBackground` đã bỏ; `material_ui` 1.14.0 chỉ đọc chúng ở rãnh tiến trình (app đặt trong suốt), `SnackBar`, `Stepper` (app không dùng).

## Luồng

1. **App**: `createApp()` → `MyApp` với `ThemeMode.dark` → `darkTheme` → mọi widget nhận `AppColors.dark`.
2. **Test bản Sáng**: `MyApp(themeMode: ThemeMode.light)` hoặc `MaterialApp(theme: appTheme(Brightness.light))`; mở ra là sáng ngay, không có hiệu ứng.
3. **Soát bản Tối, làm một lần, không commit**: trước khi sửa `lib/`, bài thử `test/claude_temp_dark_probe_test.dart` chụp điểm ảnh ở 1280 × 720, 700 × 600, 350 × 470 với năm trạng thái, bảng chọn mở và hai bảng mở, có bóng thật, lưu ra scratchpad. Sửa xong chụp lại: phải giống từng byte.

## Điểm chạm cho test

- **Dựng app ở bản Sáng**: `await init(console: (_) {})`, thay biên ngoài trong `sl` như các integration test có sẵn, rồi `pumpWidget(await createLightApp())` thay cho `createApp()`. Helper mới `Future<MyApp> createLightApp()` ở `test/helpers/light_app.dart`: gọi `createApp()` rồi trả `MyApp` y hệt với bản Sáng. Truyền `console` thì `Ctrl + Shift + L` mới mở được bảng `Console log level`. `createApp()` vẫn cho bản Tối.
- Chữ ký: `MyApp({required String startCurrency, required bool hasConsole, ThemeMode themeMode = ThemeMode.dark})` ở `lib/main.dart`; `ThemeData appTheme(Brightness brightness)` ở `lib/core/ui/app_theme.dart`. Đọc loại theme: `Theme.of(tester.element(find.byType(PriceScreen))).brightness`.
- Widget: `PriceScreen`, `CryptoCard`, `BottomBar`, `CurrencyPanel`, `ErrorNotice` (`lib/features/coin_rates/presentation/`), `SettingsButton`, `SettingsPanel`, `ConsoleLevelPanel`, `LogLevelPicker` (`lib/features/settings/presentation/widgets/`), `GlassPanel` (`lib/core/ui/glass_panel.dart`): tấm kính là `BackdropFilter`, màu phủ và viền ở `DecoratedBox` ngay trong nó. Lớp phủ sau hai bảng là một `ColoredBox`. Không có `Key`, tooltip hay chuỗi mới.
- Helper có sẵn: `test/helpers/` `currency_panel.dart` (`currencyButton`, `currencyTile`, `pickCurrency`), `settings_panel.dart` (`openSettings`, `pickLogLevel`, `pressConsoleShortcut`, `levelSegment`, `openFolderButton`), `price_card.dart`, `segoe_ui.dart` (`loadSegoeUi`), `faulty_file_system.dart`.
- **Mã màu bản Sáng không có trong REQUIREMENTS** (pha từ Alucard). Chữ phụ (loại tiền trên thẻ, nhãn trong hai bảng, câu mô tả `Debug`, `Off`): `#595440`. Cảnh báo (nhãn giờ cũ, dòng `Cannot write…`, câu mô tả `Warning`): `#7B3F17`. Câu mô tả `Info`: `#175D0F`; `Error`: `#992536`. Chữ `Retry`, `Open log folder`: `#0E4C66`. Nền nút bánh răng: `#EDE9DB`. `#992536` pha từ ba màu, năm mã kia từ hai: hàm kiểm "pha từ hai màu của bảng" phải cho phép riêng nó.
- Vai trò của các mã có trong REQUIREMENTS: BTC `#644AC9`, ETH `#A3144D`, LTC `#036A96`; chữ chính `#1F1F1F`; nền tím `#644AC9`, chữ trên đó `#FFFBEB`; thanh tiến trình `#14710A`.
- Độ đậm: kính phủ `#FFFBEB` 78%, viền `#1F1F1F` 18%, bóng `#1F1F1F` 16% (lệch xuống 18, nhoè 40); lớp phủ sau hai bảng `#1F1F1F` 50%; nền nút trên kính `#1F1F1F` 8%, rê chuột 12%. So bằng `==` thì viết `const Color(0xFF1F1F1F).withValues(alpha: 0.5)`, không viết `0x801F1F1F`.
- Chỗ tối nhất có thể ở sau kính: `#1F1F1F` nguyên chất.
- **Đo bằng điểm ảnh**: đặt `debugDisableShadows = false` trước lần `pump` đầu, trả về `true` trong `finally` của chính thân test. Để mặc định thì khung test vẽ bóng thành mảng đặc, đậm hơn app thật.

## Test cần viết

**Đo tương phản trên kính, ba lớp bổ sung nhau.** (a) `glass_panel_test` vẽ `GlassPanel` thật, có bóng nhoè, trên nền một màu rồi đọc điểm ảnh ở giữa: chứng minh nền xấu nhất. (b) Widget test đi từ mỗi chữ lên cây widget, chồng các lớp nền tới `GlassPanel` rồi đặt màu xấu nhất của bộ đang thử (Tối `#F8F8F2`, Sáng `#1F1F1F`) phía sau: phủ mọi trạng thái, không phụ thuộc thứ tình cờ nằm sau kính. (c) Integration đọc điểm ảnh của app thật. Mức chung 4,5:1, bỏ phần đang khoá và hình ký hiệu.

| Test | Tiêu chí |
| --- | --- |
| `app_colors_test` (mới): `keeps every dark colour of 1.3.0` · `has the light colour of every role`; mã viết thẳng trong test, đủ 24 trường kể cả độ đậm. `fades every role from one theme to the other` (0, 0,5, 1; mỗi trường) | Bản Tối không đổi; bản Sáng; quên một trường trong `lerp` thì đỏ |
| `app_theme_test` (mới): `keeps the dark theme of 1.3.0` · `is a light theme with the Alucard colours` (loại theme, 8 màu `ColorScheme`, tiến trình không rãnh, chú thích, bốn màu phủ) | Bản Tối không đổi; bản Sáng |
| `glass_panel_test`, chạy cho cả hai bộ: các bài có sẵn. Thêm `is darkest over #1F1F1F among all Alucard colours` (16 màu; kính ra `#CECBBE`, lệch tối đa 4) và chữ phụ, ba màu mức log, `Open log folder` vào bảng chữ bản Sáng | Chỗ tối nhất phía sau |
| `price_screen_test`, nhóm `F13 colours` thành bảng hai bộ màu (bộ Tối giữ nguyên mọi `expect`), tên nhóm bản Sáng `F14 light colours`: chỉ vẽ màu Alucard; mọi chữ từ 4,5:1; ở 1280, 700, 350 × bình thường, đang tải, lỗi, chưa có dữ liệu, dữ liệu cũ, bảng chọn mở, rê chuột vào `Retry` và Refresh | Mọi trạng thái, ba cỡ |
| cùng file: `the window is lighter than the cards` · `the light theme moves and resizes no text` (vị trí, cỡ chữ của mọi chữ và `filter` của kính so với bản Tối, ba cỡ) · `dims the window once behind <bảng> in the light theme` (`#1F1F1F` 50%, ngay khung hình đầu; bảng chọn loại tiền không có) | Bản Sáng của F14 và F18 |
| `crypto_card_test`: ba màu nhận diện và hình ký hiệu 50%, 25% ở bản Sáng | Ba màu nhận diện |
| `settings_panel_test`, `console_level_panel_test`, cho cả hai bộ: màu câu mô tả của năm mức; ngăn, nhãn, giá trị giữ màu khi đổi mức; mọi chữ từ 4,5:1, kể cả dòng cảnh báo và rê chuột ở `Open log folder` | F18, cả hai bảng |
| `main_test`: `opens dark when Windows is light and the saved theme is light` | App vẫn Tối tới B50 |

- Các bài đang dựng `MaterialApp` không theme hoặc `ThemeData()` đổi sang `appTheme(Brightness.dark)`, gọi trong thân test; `glass_panel_test` bọc thêm `Theme`. Integration test cũ không sửa dòng nào: chúng là bằng chứng bản Tối giữ nguyên.
- Integration (`tester`), nhóm `F14 light theme` và `F18 light theme`, ba cỡ bố cục: chỉ màu Alucard; nền sáng hơn thẻ; ba màu coin; mọi chữ từ 4,5:1 theo điểm ảnh và với `#1F1F1F` phía sau kính, ở năm trạng thái và bảng chọn mở; hai bảng có một lớp phủ, câu mô tả đúng màu cả năm mức. End-to-end không thêm bài.

## Tài liệu phải cập nhật

- **F12**: "Cả hai màu có độ tương phản với nền kính từ 4,5:1 trở lên, kể cả khi phía sau là chỗ sáng nhất ở bản Tối, chỗ tối nhất ở bản Sáng (F14)."
- **F13, Màu**: tiêu đề nhóm thành "**Màu** (bản Tối; bản Sáng theo F14)". **F14, Bản Sáng**: thêm dòng "Nền phía sau bảng `Settings` và `Console log level` cũng tối đi, theo F18." **F13, Kính**: theo câu trả lời ở mục cuối.
- UI_GUIDELINES: chỉ cột Nguồn và đoạn mở đầu. Ba dòng nền màn hình, tiến trình, chú thích đổi `main.dart` thành `app_theme.dart`; thêm ba file mới vào danh sách; mã màu nằm ở `dracula_colors.dart`, `alucard_colors.dart`, vai trò ở `app_colors.dart`.
- ARCHITECTURE: mục 2 (cây thư mục, câu về `core/`); đoạn Nhãn giờ (hai chỗ ghi `DraculaColors`); mục 7 (dòng kính và bảng màu, dòng mới cho `AppColors`); mục 8 (Thêm coin: thêm một trường màu; Áp dụng giao diện: `MyApp.themeMode`, và đổi `themeMode` là đã có hiệu ứng 200 ms); mục 9. CONVENTIONS mục 1, dòng `ui/`: widget lấy màu qua `AppColors.of(context)`; việc này của `architect`.
- TESTING mục 3: danh sách file dùng `loadSegoeUi`, `createLightApp`, bật bóng khi đo điểm ảnh. BACKLOG tick B49. Không đổi MANUAL_TEST, USER_MANUAL, CHANGELOG: người dùng chưa thấy gì.

## Ngoài phạm vi

- Công tắc, đọc giao diện đã lưu, theo hệ thống, dòng "Cố ý không làm" của F13 (B50); thanh tiêu đề, chuyển màu dần, tắt hiệu ứng (B51). Không thêm theme High Contrast.

## Rủi ro và câu hỏi mở

- **Người dùng chọn A, 2026-12-30**: F13 (Kính) ghi "có viền: sáng ở bản Tối, sẫm ở bản Sáng", đúng mockup F14. Thiết kế không đổi; câu đã sửa trong REQUIREMENTS.
- Tương phản sát mức nhất là nhãn trong hai bảng, 4,67:1, và mã `LTC` cạnh kính, 4,80:1 trong app thật: đổi độ đậm kính hay bóng thì phải đo lại.
- **Kiến trúc: đạt** (`architect`, 2026-12-29). Đã đọc mã `material_ui` 1.14.0, engine 3.50.1 và chạy bài thử riêng: `ThemeMode.dark` thắng khi Windows đang sáng và cả khi bật High Contrast; theme pha `ThemeExtension` trong 200 ms; thiếu extension thì ném lỗi; mọi chỗ dùng màu trong `lib/` đều có vai trò tương ứng. Ba điều kèm theo, không phải sửa thiết kế:
  - **Đính chính** ở "Thay đổi theo lớp": bỏ `ColorScheme.dark` không chỉ đổi `background`, `onBackground` mà cả ba màu suy ra từ chúng, `outline`, `outlineVariant` và `dividerColor` (`#FFFFFF` thành `#F8F8F2`). Không widget nào của app đọc năm màu này nên bản Tối vẫn y như cũ.
  - `MaterialApp` không tự lo hết 200 ms: chữ, hình và vòng focus của `TextButton`, `IconButton` tới khoảng 400 ms mới xong. B49 không đổi giao diện lúc chạy nên không vướng; cách xử lý cho B51 đã ghi ở ARCHITECTURE mục 8.
  - `architect` đã sửa ARCHITECTURE mục 1, 2, 4, 7, 8 và CONVENTIONS mục 1, 2. `implementer` chỉ còn: số test ở ARCHITECTURE mục 1, bảng test ở mục 9, TESTING, REQUIREMENTS, cột Nguồn của UI_GUIDELINES.
