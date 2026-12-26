# B43 — F13: Bảng chọn loại tiền

Yêu cầu: F13 (đổi cách hiện F2, F9; giữ F6, F8, F10) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không — đối chiếu WORKFLOW mục 3.2: không thêm hay nâng package, không thêm thư mục con, không sửa `lib/core/`; Cubit, state, DI, đường đi của lỗi và dữ liệu lưu giữ nguyên; không có loại hạ tầng mới

## Quyết định đáng chú ý

- Người dùng thấy: bấm nút loại tiền thì một bảng kính mở ngay trên thanh đáy, đủ 21 mã. Bấm ra ngoài, kể cả lên Refresh hay lên chính nút đó, chỉ đóng bảng. Dropdown cũ bị bỏ hẳn.
- Bảng là một lớp nổi gắn vào thanh đáy (`OverlayPortal` có sẵn của Flutter), không nằm trong cột của thanh đáy, nên thẻ không đổi chiều cao. Dưới bảng là một lớp trong suốt phủ cả cửa sổ, nhận mọi cú bấm ra ngoài; vì vậy bấm lại nút không thể thành "đóng rồi mở lại".
- App tự tải lúc bảng đang mở: các mã mờ đi, chọn không được, nhưng phím mũi tên và Esc vẫn chạy. Tải xong thì chọn tiếp ngay từ chỗ đang đứng. Lựa chọn không còn bị bỏ mà không báo như dropdown cũ.
- Đóng cách nào thì focus cũng về nút loại tiền. Viền focus của nút chỉ hiện khi thao tác cuối là bàn phím; dùng chuột thì không thấy viền, đúng như bản B42 đang chạy và như mockup đã chọn (`:focus-visible`).
- Sửa luôn lỗi mất focus khi quay lại cửa sổ đúng lúc app đang tự tải.
- Không thêm package. Đã dựng bản thử với font thật, rộng 300–1920, cỡ chữ 100–225%, và thử cả bốn cách đóng, tự tải khi bảng mở, rời và quay lại cửa sổ. Đã loại: đặt bảng trong cột của thanh đáy (thẻ đổi chiều cao); mở bằng một route như dropdown (bảng không đi theo thanh đáy khi kéo cửa sổ, phải truyền Cubit sang); `MenuAnchor` (cách đóng và cách đi phím riêng, phải ghi đè gần hết).

## Giao diện

Theo phần "Giao diện" của [B41](B41-dracula-glass-ui.md#giao-diện): mọi ý `[B43]` và `[B42, B43]`. Không có phần riêng.

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `widgets/currency_panel.dart` | thêm | Bảng 21 mã, đi phím, chọn, khoá |
| presentation | `widgets/bottom_bar.dart` | sửa | `TextButton` thay `DropdownButton`; xoá `_NoFocusAfterPointer` |
| presentation | `pages/price_screen.dart` | sửa | Mở, đóng, đặt chỗ bảng; giữ chỗ thông báo lỗi; giữ focus; biết thao tác cuối là phím hay chuột |
| cubit, `main.dart`, domain, data | — | không đổi | |

```dart
const CurrencyPanel({super.key, required String currency, required bool isLocked, required CryptoCardLayout layout,
    required ValueChanged<String> onPicked, required VoidCallback onDismissed}); // StatefulWidget, owns 21 FocusNodes
const BottomBar({..., required bool isPanelOpen, required bool showsCurrencyRing,
    required VoidCallback onCurrencyPressed}); // replace onCurrencyPicked, onCurrencyListOpened
class _PriceScreenState {
  final OverlayPortalController _panel; bool _lastInputWasKey;
  void _openPanel(); void _closePanel(); void _pick(String code);
  bool _onKey(KeyEvent event); void _onPointer(PointerEvent event); }
class _AroundBar extends CustomClipper<Path> { const _AroundBar(Rect bar); } // price_screen.dart
```

- **Chỗ đặt**: `OverlayPortal.overlayChildLayoutBuilder` bọc `BottomBar`, `controller: _panel`. Lớp nổi là `Stack`: `GestureDetector` trong suốt gọi `_closePanel` (bản đầu dùng `ModalBarrier`, đổi ngày 2026-12-26, xem [debug log](../bugs/2026-12-26-panel-missing-from-screen-readers.md)), trên nó là `Positioned.fill` > `ClipPath(_AroundBar)` > `Stack` > `Positioned(left: 0, right: 0, bottom: …)` > `Center(heightFactor: 1)` > `CurrencyPanel`. `bottom` = chiều cao overlay − đỉnh thanh đáy (lấy từ `childPaintTransform`) + 12 (Rộng) hoặc 8. Bảng đi theo thanh khi kéo cửa sổ hay khi thanh thành hai tầng.
- **`_AroundBar`** cắt bỏ hình thanh đáy (bo góc 32, `PathFillType.evenOdd`): bảng vẽ sau thanh, không cắt thì bóng của nó phủ tối nửa trên nút loại tiền.
- **Thông báo lỗi** khi bảng mở: bọc `Visibility.maintain(visible: !_panel.isShowing)`. Nó giữ nguyên chỗ nên thẻ không đổi chiều cao, không vẽ, không bấm được.
- **`_panel.isShowing` là nguồn duy nhất** cho "bảng đang mở"; gọi `show`, `hide` trong `setState` để mũi tên và thông báo lỗi vẽ lại.
- **Bảng**: `SizedBox` rộng 524, hoặc `min(524, W − 24)` ở Nhỏ và xếp dọc > `CallbackShortcuts` > `FocusScope` > `GlassPanel(28)` > `Padding(12)` > `Opacity` (45% khi khoá) > `Column` / `Row` khe 4, ô `Expanded`, hàng cuối thiếu thì chèn ô rỗng. Không `Wrap`, không vùng cuộn.
- **Ô**: `Semantics(button, selected, enabled)` > `Focus(focusNode)` > `InkWell(canRequestFocus: false, onTap: null khi khoá, bo góc 16)`. Focus nằm ở `Focus` bọc ngoài vì `InkWell` bị khoá thì tự bỏ focus, và Esc sẽ chết theo. Vòng cyan 2 px vẽ bên trong mép ô, theo `focusNode.hasFocus` (không phụ thuộc chuột hay phím). Mã đang dùng: nền tím luôn lùi vào 4 px, bo góc 12. Chữ 15 trong `FittedBox(scaleDown)`, khoảng dòng 1,2, giãn chữ 0.
- **Phím** trong `CallbackShortcuts`: bốn mũi tên theo quy tắc của B41; Esc gọi `onDismissed`; Enter, Enter bàn phím số, Space gọi `onPicked` với mã đang có focus, `includeRepeats: false` để giữ Enter lúc mở không chọn luôn. `initState` của bảng `requestFocus` vào mã đang dùng. Tab chạy vòng trong bảng nhờ `FocusScope`, không phải viết gì.
- **Nút loại tiền**: `TextButton`, nền tím và chữ `#21222C` ở mọi trạng thái, cao tối thiểu 48, đệm ngang như cũ, `side: showsCurrencyRing ? focusRing : null`, `VisualDensity.standard`, `shrinkWrap`. Con là `Text` (cỡ, đậm, `semanticsLabel` như cũ) rồi `Icon` 18, chỉ xuống khi `isPanelOpen`. Khoá: `onPressed: null`, độ mờ 45% như cũ.
- **Thao tác cuối**: `initState` đăng ký `_onKey` vào `HardwareKeyboard.instance.addHandler` (luôn trả `false`) và `_onPointer` vào `GestureBinding.instance.pointerRouter.addGlobalRoute`; `dispose` gỡ cả hai. Chỉ Tab, Enter (cả bàn phím số), Space, Esc và bốn mũi tên đặt cờ thành phím, để Alt+Tab không làm viền hiện ra; bấm chuột xoá cờ. Không dùng `FocusManager.highlightMode`: trên Windows nó không đổi sau cú bấm chuột.

## Luồng

1. **Mở** (chuột, Enter, Space): `restartAutoRefresh()` (F8) rồi `show()`. Đang tải thì nút bị khoá nên không mở được (F9).
2. **Chọn**: `_pick` thoát ngay nếu Cubit đang ở `CoinRatesLoading` (bảng ở lại); nếu không thì `_closePanel()` rồi `_fetch(code)`. Chọn lại mã đang dùng cũng đi đường này nên vẫn tải lại.
3. **Đóng** (chọn, bấm ngoài, bấm lại nút, Esc): `_closePanel()` là đường duy nhất: `hide()` rồi `_currencyFocus.requestFocus()`. Ba cách sau không gọi `fetchRates`. Đóng khi đang có lỗi thì thông báo hiện lại.
4. **Bắt đầu tải**: `_onState` đọc `FocusScope.of(this.context).focusedChild` thay cho `hasFocus`. `_focusAfterLoad ??=` nút loại tiền nếu bảng đang mở **hoặc** nút đó là `focusedChild`; Refresh nếu là Refresh hoặc `Retry`; còn lại `null`. Khi cửa sổ không ở phía trước, `hasFocus` là `false` ở mọi nút còn `focusedChild` vẫn nhớ đúng nút: đó là chỗ B42 làm mất focus. Khi bảng không mở mà nút loại tiền, Refresh hoặc `Retry` đang là `focusedChild` thì `_onState` gọi `unfocus()` trên nút đó ngay: Flutter trao focus của nút bị khoá cho nút có focus trước đó, trông như người dùng đã chuyển đi. Cửa sổ ở phía sau thì `unfocus()` không có tác dụng.
5. **Tải xong hoặc lỗi**: giữ nguyên code B42, kể cả điều kiện `focusedChild == null`. Điều kiện này lo ba việc:
   - bảng còn mở: focus ở lại trong bảng, không bị kéo về nút;
   - bảng đã đóng trong lúc tải: nút bị khoá nên `requestFocus` ở bước 3 không có tác dụng, giờ focus mới về nút;
   - cửa sổ vẫn ở phía sau: không xin focus; quay lại thì Flutter tự trả.
6. **Bảng mở mà app tự tải**: `isLocked` là `true`, bảng, vị trí focus và mũi tên giữ nguyên; Esc và bấm ngoài đóng được; tải xong chọn lại được.

## Test cần viết

| Tầng · test | Tiêu chí |
| --- | --- |
| Panel (`currency_panel_test.dart`): `shows all 21 currencies at once and nothing scrolls` (7 × 3 ô 68 × 48; 5 × 5 ô cao 44, rộng 57,2 ở 350), font thật; `fills the current currency with purple, inside the ring`; `grows the codes with the Windows text size until the tile is full` (160%, 225%) | Bảng; 21 mã; Màu |
| Panel: `moves through the list with left and right and stops at AUD and ZAR`; `moves by column with up and down, and down to ZAR from a full row`; `keeps Tab inside the panel`; `picks with Enter, Space and a click`; `does not pick while Enter is still held from opening` | Bàn phím |
| Panel: `keeps the arrows and Esc but picks nothing while locked`, gồm cả mờ 45%; `tells a screen reader which currency is selected and when they are locked` | F9 |
| Bar: `points the arrow down while the panel is open` | Bảng |
| Page, font thật, ở 350, 540, 1264 và 350 ở 225%, có và không có lỗi: `opens the panel above the bar without moving a card` (cách thanh 12 hoặc 8, trọn trong cửa sổ, không đụng thanh); `takes the place of the error and gives it back`; `follows the bar when the window is resized`, focus giữ nguyên | Bảng; Thông báo lỗi; F11 |
| Page: `closes on <cách>, loads nothing and focuses the currency button`: bấm nền, bấm Refresh, bấm nhãn giờ, bấm lại nút, Esc; `stays open on a click between two currencies`; `closes and loads the picked currency`, kể cả mã đang dùng | Đóng; F2 |
| Page: `counts the 60 seconds again when the panel opens`; `does not open while loading` | F8, F9 |
| Page: `keeps the panel and its focus when an auto refresh starts and ends` (**đỏ khi bỏ `focusedChild == null`**, đã thử); `gives the focus to the currency button after the panel is closed during a load` | F8, F9; review B42 (2) |
| Page: `gives the focus back when the user returns to the window during a load`, nút loại tiền và Refresh; `does not take the focus while the window is in the background` (**cũng đỏ khi bỏ điều kiện**) | Review B42 (1), (2) |
| Page: `draws the ring on the currency button after the keyboard, not after the mouse`, gồm cả sau một lần tự tải và mở bằng chuột rồi Esc | Bàn phím |
| Page: `makes only the bar, the error and the panel of glass`; màu Dracula và 4,5:1 khi bảng mở; `keeps the shadow of the panel off the bar`: điểm ảnh của thanh không đổi khi mở bảng, `debugDisableShadows = false` | Kính; Màu |

Giả lập rời và quay lại cửa sổ: gọi cả `tester.binding.handleViewFocusChanged(ViewFocusEvent(...))` và `handleAppLifecycleStateChanged(inactive / resumed)`, vì engine Windows gửi cả hai.

**Test cũ phải đổi**

| File | Phải sửa |
| --- | --- |
| `test/helpers/reveal_currency.dart` | Xoá; thay bằng `currency_panel.dart`: finder nút loại tiền (`TextButton` trong `BottomBar`) và `pickCurrency(tester, code)` |
| `price_screen_test.dart` | Mọi `DropdownButton`, `ListView`, `_DropdownMenuPainter`; bỏ tham số `dragOff` của helper `click`; `focused()` phân biệt `Retry` với nút loại tiền theo `ErrorNotice` / `BottomBar`. Bài `leaves no focus or ring after…` thành "focus về nút, không có viền". Bài `keeps the ring after Esc following…` và `takes the arrows and Enter in a list opened with the mouse` viết lại trên bảng |
| `bottom_bar_test.dart` | Tham số mới của `BottomBar` |
| `test/integration/`: chín file dùng `DropdownButton` và `price_flow_test.dart` | Finder và helper mới; "bị khoá" là `TextButton.onPressed == null`; "bảng mở" là có `CurrencyPanel` thay cho đếm `DropdownMenuItem`. `glass_bottom_bar_flow_test.dart` dòng 362: đếm `TextButton`. Bỏ các chờ hiệu ứng menu |
| `integration_test/app_test.dart` | Trong bài hiện có, sau khi thấy giá: mở bảng, chọn một mã khác mã đang dùng, đợi nhãn và giá mới theo mã đó, rồi chọn lại mã ban đầu và đợi xong, vì bài dùng chung file lưu với app thật. Thêm hai request, cùng hạn 45 giây mỗi lần |

## Tài liệu phải cập nhật

- REQUIREMENTS: **F2** "Chọn trong dropdown" thành "Chọn trong bảng chọn loại tiền". **F9** "dropdown loại tiền bị tắt giống nút Refresh: hiện xám" thành "nút loại tiền bị tắt giống nút Refresh: mờ đi"; "không mở danh sách" thành "không mở bảng chọn"; "dropdown bật lại" thành "nút bật lại". F6, F8, F11: đã sửa câu chữ, người dùng duyệt ngày 2026-12-26; đi cùng commit cài đặt.
- MANUAL_TEST: ST-F13-03 thành `Áp dụng`, dời lên mục 6 sau ST-F13-02; mục 7 còn trống. Sửa ST-F2-01 bước 1, 2 (đủ 21 mã, không cuộn); tên và bước của ST-F9-01, ST-F9-02 (cả bảng mục 5); ST-F10-01 bước 4; câu "Sau ca này" của ST-F9-02 và ST-F10-01; ST-F1-03 bước 2 (bỏ "có thanh cuộn riêng"); ST-F11-01 bước 3; ST-F6-01 bước 2 ("Nút loại tiền hiện `GBP`").
- UI_GUIDELINES: bỏ hai dòng "danh sách loại tiền"; kính gồm cả bảng; thêm lưới, cỡ ô, chữ 15, mã đang dùng, vòng trong ô, trạng thái khoá; mũi tên hai chiều; khi nào vòng của nút hiện.
- ARCHITECTURE: mục 1; mục 2 (cây thư mục, sơ đồ); mục 3 bước 4, 7; mục 4 (câu nhắc dropdown, đoạn `BlocConsumer` về focus); mục 7: sửa dòng "Tự làm mới cũng ẩn thông báo lỗi…" (mã chọn lúc đang tải không còn bị bỏ âm thầm), thêm dòng `OverlayPortal`; mục 9 và số test.
- USER_MANUAL: bảng mục 2; "Đổi loại tiền" (bỏ câu cuộn danh sách, thêm bốn cách đóng và bàn phím); "Cập nhật giá"; mục 6 bỏ giới hạn "Để danh sách loại tiền mở quá 60 giây…". CHANGELOG "Chưa phát hành", Đổi: một dòng cho bảng chọn, một dòng cho mã mờ khi tự tải. Bản đã phát hành giữ nguyên.
- TESTING: mục 3 (bỏ `revealCurrency`), mục 5 (bài end-to-end đổi loại tiền). LESSONS: `hasFocus` là `false` khi cửa sổ ở phía sau, dùng `focusedChild`; widget bị khoá thì bỏ focus; sửa câu "chờ menu chạy xong animation". README gốc dòng 3. BACKLOG: tick. `design/README.md`: thêm dòng B43.

## Ngoài phạm vi

- Hiệu ứng mở, đóng; gõ chữ để nhảy tới mã; `Semantics(expanded)` cho nút; `windows/`, `tool/`.
- Áp quy tắc "viền chỉ khi dùng phím" cho Refresh và `Retry`: bấm chuột không đưa focus vào hai nút này nên không cần.

## Rủi ro và câu hỏi mở

- Người dùng duyệt ngày 2026-12-26: F6 đổi "dropdown" thành "nút loại tiền", F8 và F11 đổi "danh sách loại tiền" thành "bảng chọn loại tiền". Hành vi không đổi.
- Nút loại tiền nay rộng theo mã đang chọn (dropdown cũ luôn rộng bằng mã rộng nhất), nên ở Vừa và Rộng thanh đáy rộng hẹp vài px khi đổi loại tiền. Đúng quy tắc "rộng theo nội dung" của B41.
- Mã đang dùng ở 350 px dừng lớn ở khoảng 140% cỡ chữ thay vì 160%, vì phần tím hẹp hơn ô 8 px; các mã khác đúng 160%.
- Có sẵn từ B42: rời cửa sổ đúng lúc đang tải mà nút vừa mất focus, tải xong app xin lại focus khi còn ở phía sau. Hiếm, và chưa thử trên Windows thật xem có gì thấy được không; nên thử khi chạy sanity. Nay điều này xảy ra cả khi nút được tới bằng Shift+Tab.
- Giới hạn đã biết: `Retry` đang giữ focus (tới bằng Shift+Tab từ nút loại tiền), người dùng rời cửa sổ và lần tự tải xong trước khi quay lại, thì focus về nút loại tiền thay vì Refresh. Quay lại giữa lúc tải, hoặc tới `Retry` bằng Tab, thì đúng. Đã chạy thử trong widget test; chấp nhận không sửa vì B41 chỉ đòi focus về Refresh khi người dùng bấm `Retry`.
- Bản thử chạy trong widget test, chưa chạy trên cửa sổ Windows thật: sanity nên có ST-F13-03 và một lần Alt+Tab khi bảng đang mở.
