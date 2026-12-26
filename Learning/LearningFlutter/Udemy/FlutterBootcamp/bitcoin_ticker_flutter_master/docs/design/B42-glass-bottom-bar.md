# B42 — F13: Thanh đáy và thông báo lỗi bằng kính

Yêu cầu: F13 (đổi cách hiện F3, F4, F11, F12; giữ F2, F5–F10) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không — đối chiếu WORKFLOW mục 3.2: không thêm hay nâng package, không thêm thư mục con, không sửa `lib/core/`; Cubit, state, DI, đường đi của lỗi và dữ liệu lưu giữ nguyên

## Quyết định đáng chú ý

- Người dùng thấy: không còn thanh tiêu đề trong app. Nút loại tiền, nhãn giờ, Refresh và tiến trình nằm trên một thanh kính nổi ở đáy; lỗi hiện thành thanh kính ngay trên đó. Bấm nút loại tiền vẫn mở danh sách cũ, tới B43.
- Hai thanh kính đặt vào ô `bottomNavigationBar` của `Scaffold`, bật `extendBody`: `Scaffold` tự đo chiều cao thật và báo cho phần thẻ, nên phần chừa luôn đúng khi cỡ chữ đổi hay lỗi hiện. Đã loại: tự tính chiều cao bằng hằng số (sai khi chữ lớn), đo xong rồi dựng lại (chậm một khung hình), tự viết bộ xếp chỗ riêng.
- Ở ba cột, nền thẻ chui dưới thanh đáy nhưng chữ thì không: mỗi thẻ chừa 88 px ở đáy. Việc này cũng sửa lỗi loại tiền chạm mép thẻ ở cỡ chữ 150%.
- Thông báo lỗi vẽ thẳng từ state thay vì bật bằng lệnh như SnackBar. Nhờ đó nó tự mất khi một lần tải bắt đầu và không hiện khi lần tự làm mới bị lỗi, không cần code ẩn hiện.
- Trình đọc màn hình: bản Flutter đang ghim **bỏ qua** cờ `liveRegion` trên Windows (đọc mã nguồn engine 3.50.1), nên lỗi được đọc bằng lệnh thông báo riêng.
- Không thêm package. Đã dựng bản thử và đo ở 100–225%, rộng 350–2560, cao 470 và 681; kính và viền focus đã xem trên engine Windows thật.

## Giao diện

Theo phần "Giao diện" của [B41](B41-dracula-glass-ui.md#giao-diện): mọi ý `[B42]` và `[B41, B42]`. Không có phần riêng.

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `widgets/glass_panel.dart` | thêm | Một công thức kính, B43 dùng lại |
| presentation | `widgets/bottom_bar.dart` | thêm | Thanh đáy |
| presentation | `widgets/error_notice.dart` | thêm | Thông báo lỗi |
| presentation | `widgets/crypto_card.dart` | sửa | Hai tham số cho phần chừa của thẻ ba cột |
| presentation | `widgets/dracula_colors.dart` | sửa | Thêm `shadow` `#0F0F14` |
| presentation | `pages/price_screen.dart` | sửa | `StatefulWidget`; bỏ `AppBar`, dải dropdown, SnackBar, ngưỡng 420; phần chừa; giữ focus |
| app | `main.dart` | sửa | Bỏ `appBarTheme` và ba màu `inverse…` của SnackBar; rãnh tiến trình thành trong suốt |
| cubit | `coin_rates_cubit.dart`, `coin_rates_state.dart` | chỉ comment | Chữ "SnackBar", "dropdown" |

```dart
const GlassPanel({super.key, required double radius, required Widget child});
const BottomBar({super.key, required String currency, required String? priceTime, // null: no prices, no label
    required bool isFresh, required bool isLoading, required CryptoCardLayout layout,
    required FocusNode currencyFocus, required FocusNode refreshFocus,
    required ValueChanged<String> onCurrencyPicked, required VoidCallback onCurrencyListOpened,
    required VoidCallback onRefresh});
const ErrorNotice({super.key, required String message, required CryptoCardLayout layout,
    required FocusNode retryFocus, required VoidCallback onRetry});
const CryptoCard({..., double barOverlap = 0, double minSymbolHeight = 0}); // three columns only
final WidgetStateProperty<BorderSide?> focusRing; // glass_panel.dart, for ButtonStyle.side
class _PriceScreenState { // owns and disposes currencyFocus, refreshFocus, retryFocus
  FocusNode? _focusAfterLoad; void _onState(BuildContext context, CoinRatesState state); }
```

- **Kính**, từ ngoài vào: `DecoratedBox` (bóng) → `ClipRRect` → `BackdropFilter` → `DecoratedBox` (lớp phủ, viền) → `Material` trong suốt. Bộ lọc là `ImageFilter.compose(inner: blur 22, outer: ColorFilter.matrix)`, ma trận là `saturate(1.7)` của CSS: `1.5509 −0.5005 −0.0504 / −0.1491 1.1995 −0.0504 / −0.1491 −0.5005 1.6496`.
- **Màn hình**: `Scaffold(extendBody: true, bottomNavigationBar: …)`, trong đó là `Padding` (trái phải 12; đáy 44 ở Rộng, 12 ở cỡ khác) bọc `Column(min)` gồm `ErrorNotice` (khi `CoinRatesError(isSilent: false)`) và `BottomBar`, cách 12 hoặc 8. Thân nằm trong `Builder` để đọc `glass = MediaQuery.paddingOf(context).bottom + 8`.
- **Thân, Vừa và Nhỏ**: như B41, lề trên 12, lề dưới `glass`. Thẻ tự thấp lại khi có lỗi.
- **Thân, Rộng**: lề 20 cả bốn phía. `barOverlap` = 88 (44 + 64 − 20) là ô trống cố định ở đáy cột trong thẻ. `minSymbolHeight` = `glass − 108`, đặt bằng `ConstrainedBox(minHeight)` quanh hình trong `Expanded`: bình thường không đổi gì, nhưng buộc màn hình cuộn khi chữ sắp chạm thanh hoặc thông báo. `V` của hình tính tới mép trên thanh đáy, không trừ thông báo lỗi.
- **Rộng, khi phải cuộn**: sau `SliverFillRemaining` thêm một `SliverLayoutBuilder` trả `SliverToBoxAdapter` cao `glass − 20` nếu `precedingScrollExtent > viewportMainAxisExtent`, ngược lại cao 0. Nhờ vậy cuộn tới cuối thì cả thẻ nằm trên kính. Vẫn không dùng `LayoutBuilder` bên trong `SliverFillRemaining`.
- **Thanh đáy**: `Row`; cỡ xếp dọc mà có nhãn thì `Column` (nhãn trên, hai nút dưới, cách 8). Rộng và Vừa: `mainAxisSize.min`, khe 12, nhãn đệm ngang 8; Nhỏ: `max`, `spaceBetween`, khe 8. Nhãn nằm trong `Flexible`, khoảng dòng `kTextHeightNone`, tách hai dòng ở Nhỏ và xếp dọc (thay ngưỡng 420). Đệm ngang của nút loại tiền 20, Nhỏ 14. Tiến trình là `Positioned` sát đáy trong `Stack`, cao 3.
- **Nút loại tiền**: `DropdownButton` cũ, không gạch dưới, trong `Material(StadiumBorder)` tím; mũi tên `Icons.keyboard_arrow_up`. `selectedItemBuilder` cho chữ trên nút (khoảng dòng 1,2, nếu không nút cao quá 48 ở 225%) với `semanticsLabel: 'Currency USD'`; danh sách giữ màu cũ. `focusColor` trong suốt, vòng focus vẽ theo `currencyFocus`. Giữ `onTap: onCurrencyListOpened`.
- **Nút bị khoá**: `Opacity` 45% bọc ngoài, `onPressed` / `onChanged` là `null` như cũ.
- **Vòng focus**: `BorderSide(width: 2, strokeAlign: 3)` nằm đúng cách mép nút 2 px, không cần widget riêng. `Retry` và Refresh đặt `visualDensity: VisualDensity.standard`; mặc định trên Windows bóp `Retry` còn dưới 44. Cỡ và độ đậm chữ `Retry` đặt trên `Text`; đặt vào `ButtonStyle.textStyle` thì mất họ chữ của theme.
- **Thông báo lỗi**: chấm, chữ (`Flexible`), `Retry`; đệm trái 20, phải 6, dọc 6. Rê chuột lên `Retry` đổi nền và chữ như bảng màu của B41, `overlayColor` trong suốt.

## Luồng

1. **Bắt đầu tải** (mọi nguồn): state sang `CoinRatesLoading` → thông báo lỗi không còn được dựng, thẻ cao trở lại, hai nút mờ, tiến trình chạy. `_onState` ghi `_focusAfterLoad ??=` nút loại tiền nếu nó đang giữ focus; Refresh nếu Refresh hoặc `Retry` đang giữ; còn lại `null`. Dùng `??=` vì `CoinRatesLoading` có thể tới hai lần (giá đã lưu).
2. **Tải xong hoặc lỗi**: lấy `_focusAfterLoad` ra rồi xoá; sau khung hình đó, nếu `FocusScope.of(context).focusedChild` là `null` thì `requestFocus()`. Người dùng đã ở chỗ khác thì không giành lại. Dùng chuột thì không để lại focus nên không hiện vòng: `Retry` và Refresh không tự lấy focus khi bấm; `DropdownButton` thì có (trước khi gọi `onTap`), nên `onTap` bỏ focus đó đi khi danh sách được mở bằng con trỏ (`_NoFocusAfterPointer` trong `bottom_bar.dart`, B43 xoá cùng dropdown).
3. **Lỗi do người dùng**: như bước 2, thêm `SemanticsService.sendAnnouncement(View.of(context), message, TextDirection.ltr)`. Lỗi của lần tự làm mới (`isSilent`): không thông báo, không đọc, chỉ nhãn đổi màu và hình.
4. **Mở danh sách**: `onTap` gọi `restartAutoRefresh()` như cũ; đang tải thì không mở được.

## Test cần viết

| Tầng · test | Tiêu chí |
| --- | --- |
| Glass: `blurs and tints what lies behind it`; `keeps every text colour at its contrast over the lightest colour behind`: nền `#F8F8F2`, đọc điểm ảnh với `debugDisableShadows = false`, các màu ở bảng "chữ trên kính" từ 4,5:1 | Kính; Màu |
| Page: `makes only the bottom bar and the error notice of glass` (đếm `BackdropFilter`) | Kính |
| Page: `has no app bar and no app name in the window`; `shows the currency, the price time, Refresh and the progress bar on the bottom bar` | Thanh đáy; F3, F4 |
| Page, ba cỡ: `floats the bar above the bottom edge` (44 / 12 / 12; Nhỏ rộng hết trừ 12) | Thanh đáy |
| Bar: `marks old prices with a triangle, not only a colour`; `hides the clock from a screen reader and names the triangle and the currency button` | Thanh đáy; F12 |
| Page: `shows the error above the bar with Retry`; `retries the same currency from Retry`; `shows nothing for a failed auto refresh`; `hides the error as soon as a load starts from <nguồn>`; `keeps the error while no load starts` | Thông báo lỗi; F4, F5, F8, F10 |
| Page: `announces an error to a screen reader, and not a failed auto refresh` (bắt kênh `SystemChannels.accessibility`) | Thông báo lỗi |
| Page, font thật: `covers no price, currency or bar with the error` với câu dài nhất, ở 350, 540, 1160 × 470 và 1264 × 681: không cuộn; ở 350 thẻ cao 119 thành 98 | Thông báo lỗi |
| Page, font thật: `keeps the currency clear of the bar in three columns`, 1634 × 470 ở 150%, có và không có lỗi: cách kính ít nhất 8, không cuộn | Lỗi từ review B41 |
| Page, font thật: `scrolls until no card is behind the glass`: 2345 × 470 ở 225% có lỗi; 350 × 470 ở 150% và 225%, có và không có lỗi; 1280 × 250 | Bố cục (cuộn); Thanh đáy |
| Page, font thật: `fits the longest label and both buttons on the bar`: 350, 539, 540, 1160 ở 100%; hai phía ngưỡng xếp dọc và ngưỡng Vừa ở 125% và 225%; đúng số dòng, không cắt; thanh cao 144 ở 350 px, 225% | Thanh đáy; F11, F12 |
| Page: `tabs from Retry to the currency to Refresh`; `gives the focus back to <nút> when the load ends` (nút loại tiền, Refresh, `Retry` về Refresh; `CoinRatesLoading` tới hai lần); `leaves the focus alone when the user had none`; `presses with Enter and Space`; `draws the focus ring` | Bàn phím; F9 |

**Test cũ phải đổi vì đổi hành vi** (`DropdownButton` còn nguyên nên cách tìm `picker` giữ được):

| File | Phải sửa |
| --- | --- |
| `price_screen_test.dart` | Nhóm F12: màu thường so với `#F8F8F2`, không so với tên app. F9: nút xám kiểm bằng độ mờ 45%. `window size`: `picker` luôn thấy, bài cuộn thành "cuộn tới cuối không thẻ nào bị che"; bài ghim đáy thành cách đáy 44. F11: bỏ `seguiemj.ttf`, tên app và ngưỡng 419 / 420. Bài SnackBar của F4, F8, F10 thành `ErrorNotice`. `F13 colours`: bỏ bài `keeps the app bar colour…` và rãnh tiến trình; chữ trên kính tính với nền xấu nhất `#F8F8F2` sau lớp phủ. `F13 layout`: cỡ hình theo các dòng B42 của bảng số đo; bài không vẽ hình thành 2345 × 477 / 476 ở 225%; bài xếp dọc bỏ phần cuộn tới dropdown |
| `crypto_card_test.dart` | Thêm bài `keeps the space under the bar empty` cho `barOverlap` |
| `integration/`: `auto_refresh`, `cached_prices`, `price_flow`, `price_time_label`, `remember_currency`, `stale_error` | `SnackBar` thành `ErrorNotice`; `SnackBarAction` thành nút chữ `Retry`; nhãn tìm trong `BottomBar` thay `AppBar`. `price_time_label` còn: `titleColor`, tương phản tính với kính, nhóm cỡ tối thiểu bỏ tên app và font emoji |
| `integration/dracula_ui_flow_test.dart` | Bài cửa sổ cao 250: kéo ở vùng thẻ, không kéo trên thanh; khẳng định không thẻ nào bị che ở cuối. Bài lỗi kiểm được mọi chữ, không chỉ chữ ở trên cùng |
| `integration/min_window_size_flow_test.dart` | Cỡ tối thiểu kiểm cả `BottomBar`. 1280 và 1920: đáy thẻ cách đáy cửa sổ 20, thanh cách 44 |
| `integration_test/app_test.dart` | Nhận lỗi từ `ErrorNotice.message` thay `SnackBar` |

## Tài liệu phải cập nhật

- REQUIREMENTS, bảng "Đã có": **F3** "Thanh tiến trình trên thanh đáy; nút Refresh bị tắt trong lúc tải". **F4** "Nút Refresh trên thanh đáy; nút Retry trên thông báo lỗi". **F11** "ba thẻ giá và dropdown" thành "ba thẻ giá và thanh đáy"; "dropdown mở được" thành "danh sách loại tiền mở được"; bỏ vế "và cách hiển thị khi phóng to (F1)", giữ "Kích thước lúc mở app (1280 × 720) không đổi". **F12** "Nhãn nằm trên thanh đáy, cạnh nút Refresh"; tương phản tính "với nền kính, kể cả khi phía sau là chỗ sáng nhất"; câu cuối "Nhãn và nút Refresh không bị cắt…"; thêm "màu cảnh báo đi kèm hình tam giác".
- MANUAL_TEST: ST-F13-01, 02, 04 thành `Áp dụng`, dời lên mục 6. Sửa ST-NF-01 bước 2 (`Coin Ticker` không còn trong app; đáy có thanh nổi); ST-F1-01 bước 1, 3; ST-F2-01 bước 1; ST-F4-01 bước 1; ST-F5-01 bước 3, 5; ST-F9-01 bước 1 (nút mờ đi); ST-F12-01 bước 5 (bỏ tên app); ST-F12-02 bước 1, 2 (thêm hình tam giác, đồng hồ); ST-F1-03 bước 2, 3; ST-F11-01 bước 2, 5. "Vàng hổ phách" không còn ở file này từ B41. Chữ "dropdown" còn lại thuộc B43.
- USER_MANUAL: bảng mục 2 (bỏ thanh tiêu đề, thêm thanh đáy); hai dòng màu nhãn (thêm hình); "Đổi loại tiền", "Đổi kích thước cửa sổ", đoạn đầu mục 4; gạch đầu dòng cuối mục 6 bỏ câu tên ứng dụng bị rút gọn, thêm thanh đáy hai tầng. CHANGELOG "Chưa phát hành", Đổi: một dòng cho thanh đáy, một dòng cho thông báo lỗi. Các bản đã phát hành giữ nguyên.
- UI_GUIDELINES: bỏ `AppBar`, SnackBar, dải dropdown 150, ngưỡng 420; thêm công thức và bảng màu trên kính, số đo thanh đáy và thông báo, hai hình của nhãn, vòng focus; `V` của Rộng tới mép thanh đáy; lề trên 12; viết lại mục "Thông báo lỗi".
- ARCHITECTURE: mục 1; mục 2 (cây thư mục, sơ đồ); mục 3 bước 4, 7; mục 4 (nhãn giờ, lỗi, `BlocConsumer`, thân màn hình); mục 7: cửa sổ tối thiểu (cao cần 368 = 12 + 3 × 64 + 2 × 8 + 8 + 56 + 8 + 64 + 12, tính cả thông báo lỗi), dòng nhãn giờ, các dòng nhắc SnackBar; thêm hai dòng: ô `bottomNavigationBar` với `extendBody`, và `sendAnnouncement` thay `liveRegion`; mục 9.
- TESTING: bỏ gạch đầu dòng `seguiemj.ttf`; ngưỡng hai dòng của nhãn; mục 5 (SnackBar). LESSONS: engine Windows bỏ qua `liveRegion`. BACKLOG: tick. `design/README.md`: trạng thái.

## Ngoài phạm vi

- Bảng 21 mã, mũi tên chỉ xuống, chữ "dropdown" trong F2, F9 (B43). Không tạo sẵn gì cho B43 ngoài `GlassPanel` và `focusRing` mà mục này cũng dùng.
- Đóng danh sách cũ bằng Esc đúng lúc app đang tự tải thì focus mất. B43 thay danh sách và đã quyết "đóng bằng cách nào thì focus cũng về nút".
- Hiệu ứng chuyển động; cuộn khi lăn chuột ngay trên thanh kính (lăn ở chỗ khác, kể cả hai bên thanh, vẫn cuộn); `windows/`, `tool/`.

## Rủi ro và câu hỏi mở

- Người dùng chọn ngày 2026-12-26: ở cỡ Nhỏ, khi chưa có giá, thanh đáy vẫn rộng hết, hai nút ở hai đầu; chỉ Vừa và Rộng ngắn lại.
- REQUIREMENTS F8 và F10: chữ "SnackBar" đã thay bằng "thông báo lỗi", người dùng duyệt ngày 2026-12-26; hành vi không đổi. Đi cùng commit cài đặt.
- Ở 350 × 470 với cỡ chữ 225%, câu lỗi dài nhất làm kính chiếm gần hết cửa sổ, chỉ còn 84 px cho thẻ; vẫn cuộn đọc được cả ba giá. Ở 100% không gặp.
- Nhãn dài nhất vừa thanh một dòng nhưng sát: ở 540 px dư 10 px, ở 928 px và 225% dư 9 px. `Flexible` cho nó xuống dòng chứ không tràn.
- Giới hạn đã biết, để B43 xử lý: người dùng Tab tới một nút, chuyển sang cửa sổ khác, app tự làm mới, họ quay lại đúng lúc đang tải thì tải xong không nút nào có focus; quay lại sau khi tải xong thì đúng.
- Chưa thử: Narrator đọc thật câu lỗi (mới kiểm lệnh gửi đi và mã nguồn engine); nên nghe thử một lần khi chạy sanity.
