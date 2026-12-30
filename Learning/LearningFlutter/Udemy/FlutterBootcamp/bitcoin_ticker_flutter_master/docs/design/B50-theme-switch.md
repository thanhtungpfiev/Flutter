# B50 — F14: Công tắc giao diện, nhớ và theo hệ thống

Yêu cầu: F14 (dùng khung và cách thao tác của F16; giữ F8, F10, F11, F13, F18) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — thêm một Cubit nằm trên `MaterialApp`, một kiểu đăng ký DI mới, sửa `lib/core/ui/app_theme.dart`

## Quyết định đáng chú ý

> Sau khi cài đặt, ngày 2026-12-30, người dùng bỏ hẳn hiệu ứng chuyển màu 200 ms khỏi F14: cách đổi ngay của B50 là hành vi cuối cùng. Các câu dưới đây nói B51 sẽ bật lại hiệu ứng không còn đúng; B51 chỉ còn thanh tiêu đề Windows.

- **Lần đầu mở bản này, app theo Windows.** Máy đang để chế độ sáng thì thấy bản Sáng ngay, kể cả người nâng từ 1.3.0, vì F14 chọn mặc định `System`. Không thêm package, không đụng `windows/`.
- **Lựa chọn nằm ở một Cubit riêng, `ThemeCubit`**, đặt trên `MaterialApp`. Không gộp vào `SettingsCubit`: Cubit đó nghe tình trạng ghi log, nên tạo nó lúc mở app thì lần chạy nào cũng có thêm dòng log về bảng `Settings`. Đổi giao diện ghi một dòng `INFO` `State changed to ThemeChoice` theo luật chung của F15; mở app và Windows đổi chế độ thì không có dòng đổi state nào.
- **Đổi ngay trong một khung hình.** Tắt hiệu ứng 200 ms của `MaterialApp`, và cả hiệu ứng 200 ms riêng của các nút; thiếu vế sau thì chữ, hình và viền của nút đổi màu chậm hơn phần còn lại. Hệ quả: rê chuột vào `Retry`, `Open log folder` thì chữ đổi màu ngay, không mờ dần.
- **Tách phần ngăn chọn của `LogLevelPicker` thành `SegmentPicker` dùng chung**, để hai nhóm có cùng bàn phím, focus và trình đọc màn hình mà không chép code.
- Đã loại: thêm giao diện vào `SettingsCubit` (lý do trên); `ValueNotifier` trong `MyApp` (widget phải tự gọi use case, và việc đổi không có trong log); `ThemeCubit` tự đọc file sau khi mở (nháy màu ở khung hình đầu); chép `LogLevelPicker` thành bản thứ hai (hơn 100 dòng trùng).

## Giao diện

Thêm phần `Theme` vào bảng `Settings`, theo [mockup F16](mockups/F16-settings.html). Phần còn lại của bảng theo [B56](B56-settings-panel.md), màu theo [B49](B49-light-palette.md) và [B60](B60-dim-behind-panels.md). Thanh tiêu đề Windows và hiệu ứng chuyển màu thuộc B51. Đơn vị px logic; `S(x)` là `x` nhân cỡ chữ Windows. Số đo lấy từ bảng `Settings` thật của app, thêm phần `Theme` dựng thử đúng các số dưới đây, Segoe UI thật.

### Bố cục

Khối mới nằm ngay dưới dòng tiêu đề, trên `Log level`, cách hai khối bằng khe giữa khối sẵn có. Bảng `Console log level` và bảng chọn loại tiền không đổi.

```
350 × 470, không ghi được log          chữ 157% trở lên ở 350 px
+------------------------------+       +------------------------------+
| Settings                 (x) |       | Settings                 (x) |
| Theme                        |       | Theme                        |
| [#[]System#][* Light][(Dark] |       | [#[] System#] [  * Light   ] |
| Log level                    |       | [  ( Dark   ]                |
| [Dbg][#Inf#][Wrn][Err][Off]  |       | Log level                    |
| App start, price loads and...|       | [   Debug   ] [####Info####] |
| /!\ Cannot write to the log..|       | [  Warning  ] [    Error   ] |
| Version   1.4.0              |       | [    Off    ]                |
| ...                          |       | ...  (cuộn trong bảng)       |
+------------------------------+       +------------------------------+
```

| | Vừa, Rộng | Nhỏ |
| --- | --- | --- |
| Nhãn `Theme`, đậm 600, như nhãn `Log level`; cách hàng ngăn | 13; 6 | 13; 4 |
| Ba ngăn: chia đều, khe 4, cao ít nhất 44, bo góc 14; chữ đậm 600 | rộng 158 (155 ở cửa sổ 540); chữ 15 | rộng 96 (cửa sổ 350); chữ 13 |
| Trong ngăn, canh giữa: hình 18, khe 8, chữ | như trái | như trái |

- Hình, bộ `Icons` như các hình khác của app, cùng dáng với mockup: `System` `desktop_windows_outlined` (màn hình có chân), `Light` `light_mode_outlined` (mặt trời), `Dark` `dark_mode_outlined` (trăng khuyết).
- Không có câu mô tả dưới ba ngăn, và ngăn `System` không ghi Windows đang sáng hay tối, như mockup.

**Chiều cao bảng ở 100%**, như nhau với cả năm mức log; mức tối đa là cửa sổ trừ 24, tức 446 ở cửa sổ cao 470:

| | Trước → sau | Có `Cannot write to the log folder` | Còn trống ở cao 470 |
| --- | --- | --- | --- |
| Nhỏ (350–539 px) | 296 → 370 | 321 → **395** | 51 |
| Vừa, Rộng (từ 540 px) | 341 → 420 | 366 → **445** | **1** |

Phần thêm: nhãn 17 + khe nhãn + ngăn 44 + một khe khối, thành 74 (Nhỏ) hoặc 79. **Không phải bớt khoảng cách nào**, không cuộn; đúng ở mức phóng màn hình 100–300%. Ở Vừa chỉ dư 1 px, nên tăng bất kỳ đệm, khe hay cỡ chữ nào của bảng cũng làm nó cuộn ở 540 × 470.

### Trạng thái

| Trạng thái | Thấy gì | Bấm được gì |
| --- | --- | --- |
| Mở bảng | Ngăn của lựa chọn hiện tại có nền tím; chưa từng chọn, hoặc giá trị lưu hỏng, thì là `System` | Cả ba ngăn, ở mọi trạng thái giá và log, kể cả `Cannot write to the log folder` |
| Bấm ngăn khác | Nền tím chuyển sang ngăn đó và cả cửa sổ (thẻ, lớp phủ, bảng) đổi màu trong cùng một khung hình. Bảng vẫn mở, giữ chỗ và vị trí cuộn | Như trên |
| Bấm ngăn đang chọn; hoặc chọn mà màu ra như cũ (`System` lúc Windows tối sang `Dark`) | Không có gì đổi; hoặc chỉ nền tím chuyển ngăn | Như trên |
| Đang chọn `System`, Windows đổi chế độ | Màu đổi theo, ngăn vẫn là `System`. Bảng nào đang mở vẫn mở, focus và vị trí cuộn giữ nguyên | Như trên |
| Đang chọn `Light` hoặc `Dark`, Windows đổi chế độ | Không có gì đổi | Như trên |
| Đang tải, lỗi, chưa có dữ liệu, dữ liệu cũ | Phía sau như không có bảng; đổi giao diện không ẩn thông báo lỗi, không đổi giá, nhãn giờ hay tiến trình đang chạy | Như trên; không ngăn nào bị khoá |
| Lưu lựa chọn thất bại | Giao diện vẫn đổi; không báo gì | Như trên |
| Mở app | Đúng giao diện đã lưu từ khung hình đầu, không nháy | Bảng đóng |

### Chữ

Chuỗi mới: nhãn `Theme`; ngăn `System`, `Light`, `Dark`. Không có chú thích khi rê chuột.

### Màu

Không thêm màu nào; vai trò màu như các ngăn mức log, hình cùng màu với chữ trong ngăn. Nền xấu nhất của bảng: `#33343C` (bản Tối), `#CECBBE` (bản Sáng).

| Phần tử | Bản Tối | Bản Sáng |
| --- | --- | --- |
| Nhãn `Theme` | `#CECFCC` trên `#33343C`: 7,91:1 | `#595440` trên `#CECBBE`: 4,67:1 |
| Ngăn chưa chọn: chữ, hình | `#F8F8F2` trên `#43444B`: 9,09:1 | `#1F1F1F` trên `#C0BDB1`: 8,76:1 |
| Ngăn chưa chọn khi rê chuột | 8,03:1 | 8,20:1 |
| Ngăn đang chọn, cả khi rê chuột: chữ, hình | `#21222C` trên `#BD93F9`: 6,55:1 | `#FFFBEB` trên `#644AC9`: 6,02:1 |
| Nền ngăn đang chọn so với nền ngăn bên cạnh (mức 3:1) | 4,02:1 | 3,32:1 |
| Vòng focus trên kính (mức 3:1) | `#8BE9FD`: 8,94:1 | `#036A96`: 3,68:1 |

### Bàn phím và trình đọc màn hình

- Mở bảng thì focus vẫn vào ✕. Tab chạy vòng: ✕ → `Theme` → `Log level` → `Open log folder` (nếu không khoá); Shift+Tab ngược lại.
- `Theme` là **một** chặng Tab, vào ở ngăn đang chọn. Trái, Lên: ngăn trước; Phải, Xuống: ngăn sau, kể cả khi xếp hai hàng; dừng ở `System` và `Dark`, không nhảy sang `Log level`. Di chuyển chưa đổi giao diện; Enter (cả bàn phím số) hoặc Space mới chọn.
- Chọn xong focus ở lại ngăn đó. Vòng focus như các ngăn mức log, đổi màu cùng lúc với giao diện.
- Bảng cuộn thì ngăn được focus tự vào tầm nhìn. Không có phím tắt riêng.
- Trình đọc màn hình: nhóm tên `Theme`, mỗi ngăn là một lựa chọn trong nhóm (không phải nút bấm), tên `System`, `Light`, `Dark` kèm trạng thái đang chọn; bỏ qua hình, và không đọc nhãn `Theme` lần thứ hai. Đổi giao diện không đọc thêm câu nào.

### Cỡ chữ lớn (tới 225%)

- Chữ trong ngăn và nhãn đọc trọn, một dòng, không thu nhỏ; hình giữ 18.
- Quy tắc xếp hai ngăn một hàng của F16, tính cả hình: ngăn hẹp hơn `S(42,1) + 30` (Nhỏ) hoặc `S(48,6) + 30` (Vừa, Rộng), tức `System`, hình, khe và 2 mỗi bên. `Dark` khi đó chiếm nửa hàng dưới. Ở 350 px gặp từ 157%; cửa sổ từ 540 px không gặp tới 225%.
- `Theme` tính ngưỡng riêng, không theo `Log level` (104% ở 350 px): ba ngăn vẫn một hàng thì bảng đỡ phải cuộn thêm 48.
- Bảng cuộn khi quá cao, như trước. Ở 350 × 470 vẫn từ 104%. Ở 700 × 470 và 800 × 470, lúc có cảnh báo, giờ cuộn từ 103%. Đã đo 100–225% ở năm bề rộng 350–1264: không tràn.

### Ràng buộc cho `designer`

- Lựa chọn hiện tại phải tới được cả bảng `Settings` lẫn chỗ quyết theme ở trên `MaterialApp`; đổi nó không được dựng lại màn hình giá từ đầu (mất bảng đang mở, focus, vị trí cuộn, lần tải đang chạy).
- `MaterialApp` mặc định pha màu 200 ms khi đổi theme. B50 đổi ngay nên phải tắt; B51 bật lại cùng với việc theo Animation effects của Windows.
- `ui-designer` ghi nguồn của khối mới trong UI_GUIDELINES là "B50"; `implementer` thay bằng tên file thật.

### Người dùng quyết

Không có điểm nào chờ. Vị trí, ba ngăn, hình, chữ và focus vào ✕ theo mockup F16 người dùng chọn ngày 2026-12-28. Đã loại: `Theme` xếp hai hàng cùng lúc với `Log level` (bảng cao hơn mà không cần); bỏ hình khi chữ lớn (F14 đòi mỗi ngăn có hình và chữ).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| settings/cubit | `theme_cubit.dart` | thêm | `ThemeCubit`; state là chính `ThemeChoice`, không cần lớp state |
| settings/widgets | `segment_picker.dart` | thêm | `SegmentPicker`, `Segment`, `stacksInTwo`: nhãn, các ngăn, focus, mũi tên, semantics, dời nguyên từ `log_level_picker.dart` |
| settings/widgets | `theme_picker.dart` | thêm | `ThemePicker`: ba ngăn của `Theme` trên `SegmentPicker` |
| settings/widgets | `log_level_picker.dart` | sửa | Thành `StatelessWidget`: `SegmentPicker` và câu mô tả. Constructor giữ nguyên; `stacksSegments` đổi tên `stacksLogLevels` |
| settings/widgets | `settings_panel.dart` | sửa | `ThemePicker` là khối đầu, bọc trong `BlocBuilder<ThemeCubit, ThemeChoice>` |
| core/ui | `app_theme.dart` | sửa | `iconButtonTheme`, `textButtonTheme` với `ButtonStyle(animationDuration: Duration.zero)`; `ButtonStyle` của từng nút không phải sửa |
| — | `injection_container.dart` | sửa | `registerFactoryParam<ThemeCubit, ThemeChoice, void>` trong `_initSettings()` |
| — | `main.dart` | sửa | `createApp()` đọc thêm `GetThemeChoice`; `MyApp` bọc `MaterialApp` bằng `BlocProvider` và `BlocBuilder` của `ThemeCubit`, đổi `ThemeChoice` sang `ThemeMode`, `themeAnimationStyle: AnimationStyle.noAnimation`. `home` cùng hai provider bên trong giữ nguyên |

`domain`, `data`, `price_screen.dart`, `console_level_panel.dart` không đổi.

```dart
class ThemeCubit extends Cubit<ThemeChoice> {
  ThemeCubit(super.initialState,
      {required SaveThemeChoice saveThemeChoice, required AppLogger logger});
  void select(ThemeChoice choice); // trùng state thì thôi; tự emit, rồi lưu bằng unawaited
  @override void onChange(Change<ThemeChoice> change); // như SettingsCubit, forCaller: true
}

typedef Segment<T> = ({T value, String label, IconData? icon});
class SegmentPicker<T> extends StatefulWidget {
  const SegmentPicker({super.key, required String name, required bool showsLabel,
      required List<Segment<T>> segments, required T selected, required bool isStacked,
      required bool isSmall, required bool showsRing, required ValueChanged<T> onSelected});
}
/// Ngăn hẹp hơn S(textWidth) + iconWidth + 4 thì xếp hai ngăn một hàng.
bool stacksInTwo(BuildContext context, {required bool isSmall, required int count,
    required double textWidth, double iconWidth = 0});
bool stacksLogLevels(BuildContext context, {required bool isSmall}); // 5 ngăn; 50,1 / 57,8

class ThemePicker extends StatelessWidget { // 3 ngăn; 42,1 / 48,6; iconWidth 26
  const ThemePicker({super.key, required ThemeChoice selected, required bool isSmall,
      required bool showsRing, required ValueChanged<ThemeChoice> onSelected});
}
const MyApp({super.key, required String startCurrency, required bool hasConsole,
    required ThemeChoice startTheme}); // thay cho themeMode
```

Chữ trong ngăn nằm trong `Flexible` cạnh hình: để thẳng trong `Row` thì chữ rộng hơn ngăn làm tràn, trước đây nó xuống dòng.

## Luồng

1. **Mở app**: `createApp()` gọi `GetThemeChoice` trong cùng `Future.wait` và hạn 5 giây với hai thiết lập kia, giá trị khởi đầu `defaultThemeChoice`, rồi `MyApp(startTheme: …)`. Khung hình đầu đã đúng giao diện. Đọc lỗi, giá trị lạ hay quá 5 giây thì `System`, không ghi đè file.
2. **Chọn ngăn**: `ThemeCubit.select` → `emit` → `MaterialApp` dựng lại với `themeMode` mới → lưu, không đợi. `PriceScreen`, `CoinRatesCubit`, bảng, focus và chỗ cuộn là các đối tượng cũ.
3. **Lưu lỗi**: `LocalStore` ghi `WARNING` như mọi lần lưu, `Failure` bị bỏ qua, state giữ nguyên.
4. **Windows đổi chế độ**: `ThemeMode.system` của `MaterialApp` tự theo `platformBrightness`; `light`, `dark` thì bỏ qua. Cubit không biết việc này.

## Điểm chạm cho test

- **Dựng app**: `await init()`, thay `FileSystem` (bằng `MemoryFileSystem(style: FileSystemStyle.windows)`), `http.Client` và khi cần `Clock` trong `sl`, rồi `pumpWidget(await createApp())`. Mở lại app: giữ cùng đĩa giả, `sl.reset()`, `init()`, thay lại, `createApp()`.
- **Lựa chọn đã lưu**: trước `createApp()`, ghi file `<LOCALAPPDATA>\bitcoin_ticker\local_store.json` trên đĩa giả (`LOCALAPPDATA` đọc từ `Platform.environment`), JSON object, khoá `theme`, giá trị `"system"`, `"light"` hoặc `"dark"`. Đọc lại file này để biết đã lưu gì.
- **Chế độ của Windows**: `void setWindowsTheme(WidgetTester tester, Brightness brightness)` ở `test/helpers/windows_theme.dart` (mới): đặt chế độ, tự trả lại khi hết bài; gọi lại giữa bài rồi `pump()` là Windows đổi chế độ. Không gọi thì khung test là chế độ sáng.
- **Làm việc lưu thất bại**: đăng ký `FaultyFileSystem(đĩa giả, folder: <đường dẫn local_store.json>)` của `test/helpers/faulty_file_system.dart`, đặt `fault = DiskFault.writeFails`; `DiskFault.none` là hết hỏng.
- **Bảng và ngăn**, `test/helpers/settings_panel.dart`: có sẵn `openSettings`, `settingsPanel`, `settingsButton`, `levelSegment(name)`, `openFolderButton`, `tabTo`, `holdsFocus`, `pickLogLevel`, `pressConsoleShortcut`. Mới: `Finder themeSegment(String name)` (ngăn trong `ThemePicker`), `Future<void> pickTheme(WidgetTester tester, String name)` (bấm ngăn rồi `pump()` một khung hình).
- **Chuỗi**: nhãn `Theme`; ngăn `System`, `Light`, `Dark`. Hình theo thứ tự: `Icons.desktop_windows_outlined`, `Icons.light_mode_outlined`, `Icons.dark_mode_outlined`. Chú thích nút ✕: `Close`.
- **Widget** ở `lib/features/settings/presentation/widgets/`: `ThemePicker`, `LogLevelPicker`, `SettingsPanel`. Mỗi ngăn là một `InkWell` trong một `Material`; nền ngăn là `Material.color`, ngăn đang chọn `#BD93F9` ở bản Tối, `#644AC9` ở bản Sáng. Semantics: nhóm nhãn `Theme`; từng ngăn có cờ `isInMutuallyExclusiveGroup` và trạng thái `checked`.
- **App đang hiện bản nào**: `Theme.of(tester.element(find.byType(PriceScreen))).brightness`.
- Chữ ký: `MyApp({required String startCurrency, required bool hasConsole, required ThemeChoice startTheme})`; `ThemeCubit extends Cubit<ThemeChoice>` ở `lib/features/settings/presentation/cubit/theme_cubit.dart`, nằm trên `MaterialApp`; `enum ThemeChoice { system, light, dark }` ở `lib/core/utils/theme_choice.dart`.
- Đo bố cục: `loadSegoeUi()` của `test/helpers/segoe_ui.dart` trong `setUpAll`, và `variant: TargetPlatformVariant.only(TargetPlatform.windows)`.

## Test cần viết

| Test | Tiêu chí F14 |
| --- | --- |
| `theme_cubit_test` (mới): `starts with the given choice` · `emits the picked choice and saves it` · `keeps the choice when saving fails` · `does nothing when the choice is already selected` · `writes one line about the state, located at select` (`AppLogger` thật, `lineOf`) | Nhớ lựa chọn; F15, F17 |
| `theme_picker_test` (mới): `shows an icon and a name in each of three segments` · `fills only the selected one` (hai bộ màu) · `calls onSelected for a click, Enter, numpad Enter and Space, not for an arrow` · `stops at both ends` · `is a named group of choices, not buttons` · `puts two in a row from 157% at 350 px, never at 540 px up to 225%`, không tràn, chữ một dòng | Công tắc; Bàn phím và trình đọc màn hình |
| `settings_panel_test`: `shows Theme above Log level` · `Tab goes round close, theme, level, folder` · `scrolls the focused theme segment into view` · `fits 350 × 470 and 540 × 470 without scrolling, with and without the log warning` | Công tắc; F16 |
| `app_theme_test`: `gives no button a colour animation of its own`, hai bản | Bấm một ngăn là đổi ngay |
| `main_test`: `opens on the saved theme from the first frame` (ba lựa chọn × hai chế độ Windows; không có file; giá trị lạ) · `changes every pixel in one frame` (ảnh ngay sau `pump()` đầu trùng ảnh sau 1 giây; có bảng mở, có lỗi, bảng loại tiền mở) · `keeps the screen, its cubit, the open panel, the focus and the scroll position` · `follows Windows only on System` · `opening the app writes no line about the theme` | Nhớ; Công tắc; Theo hệ thống; Độc lập; F15 |

Integration (`tester`), nhóm `F14 theme switch`: chọn từng ngăn bằng chuột và bàn phím; bảng vẫn mở; nhớ qua lần mở lại; giá trị thiếu, lạ, file hỏng; lưu lỗi vẫn đổi, không thông báo, lần mở sau dùng giá trị cũ; Windows đổi lúc `System`, `Light`, `Dark`; đổi lúc đang tải, có lỗi, giá cũ, chưa có giá: không request, 60 giây không đếm lại, thông báo và nhãn giờ còn nguyên; loại tiền, giá, mức log đã lưu còn nguyên; bảng ở 350 × 470. End-to-end không thêm bài.

**Test cũ phải sửa** (đã chạy cả 1635 bài trên bản dựng thử trong scratchpad; ngoài danh sách này không bài nào đỏ). Khung test để Windows ở chế độ sáng, nên bài nào giả định app tối thì gọi `setWindowsTheme(tester, Brightness.dark)` trong hàm dựng app; không sửa `expect` về màu.

- Thêm chế độ tối: `dim_behind_panels`, `dracula_ui`, `currency_panel`, `glass_bottom_bar`, `price_time_label` (`_flow_test.dart`), và nửa "bản Tối" của `light_theme_look_flow_test.dart`.
- Ba file `light_theme_*_flow_test.dart`: `createLightApp()` thành `setWindowsTheme(tester, Brightness.light)` rồi `createApp()`. **Xoá `test/helpers/light_app.dart`** (người dùng đồng ý, 2026-12-30).
- Bỏ nhóm `F14 the app still opens dark` (`light_theme_look_flow_test.dart`) và bài `F14 opens dark when Windows is light…` (`main_test.dart`): hành vi hết đúng, các bài `main_test` ở trên thay chỗ.
- `price_load_log_flow_test.dart`: mở app đọc file thêm một lần, nên số dòng đọc lỗi 4 thành 5 (ba bài) và 3 thành 4 (hai bài, sửa cả tên `three failed reads`); `occurrences('probe locked')` 4 thành 5.
- `main_test.dart`: bài `rethrows` giả thêm `getThemeChoice`; bài treo 5 giây lưu thêm `"theme":"dark"` và đòi `startTheme` là `system`.
- `price_screen_test.dart`: `themeMode` thành `startTheme` (bài không truyền thì `dark`), đăng ký và cấp `ThemeCubit`; ca `a click on Retry` tăng chiều cao cửa sổ lên 900 vì bảng cao thêm 79 nên che nút đó ở 720. `settings_panel_test.dart`: cấp `ThemeCubit`; hai bài đếm phím Tab thêm chặng `Theme`.

## Tài liệu phải cập nhật

- **`requirements/appearance.md`**: F13, Cố ý không làm: bỏ dòng "Giao diện sáng hay chọn theme." Đó là dòng cuối chưa áp dụng của bảng "Đang ghi → Thành" ở F14, nên bỏ cả bảng cùng câu dẫn (quy tắc ở REQUIREMENTS mục 2).
- **MANUAL_TEST** (đã rà cả file):
  - ST-F14-04: `Chờ B50` thành `Áp dụng`, dời lên mục 6 sau ST-F18-02. Bốn ca F14 kia vẫn chờ B51.
  - ST-F13-01, ST-F18-01, ST-F18-02: điều kiện trước ghi "đang chọn `Dark` ở phần `Theme` của bảng `Settings`" (hai ca F18 đang ghi "giao diện tối").
  - ST-F16-01: thao tác 1, bảng có `Theme` với ba ngăn `System`, `Light`, `Dark` ở trên năm mức log; thao tác 5, "giao diện và mức log không đổi khi chỉ di chuyển".
  - ST-F1-01, F7-01, F2-01, F5-01, F7-02, F8-02, F12-02: "(cam nhạt)" thành "(cam nhạt; bản Sáng là nâu cam)".
- **USER_MANUAL**: mục 2, thay câu "chỉ có nền tối… không theo chế độ sáng của Windows" bằng hai bản Sáng, Tối, mặc định theo Windows; mục 3, thêm đoạn **Theme** (ba lựa chọn, đổi ngay, được nhớ, không đọc được thì `System`) trước **Log level**, "phím mũi tên đi giữa các mức" thành "các ngăn", màu nhãn giờ và màu câu mô tả ghi cho cả hai bản; mục 5, dữ liệu được lưu có thêm giao diện đã chọn, và ổ đĩa treo thì mở theo `System`. Không nói gì về thanh tiêu đề (B51).
- **CHANGELOG**, Chưa phát hành: Thêm, phần `Theme` trong bảng `Settings` (F14); Đổi, app mặc định theo chế độ của Windows, máy để chế độ sáng sẽ thấy nền sáng, muốn như cũ thì chọn `Dark` (F14).
- **UI_GUIDELINES**, chỉ nguồn: hai chỗ "B50" thành `theme_picker.dart` và `settings_panel.dart`; kiểu của ngăn và nhãn nhóm từ `log_level_picker.dart` sang `segment_picker.dart` (câu mô tả ở lại); thêm hai file mới vào đoạn Cột Nguồn.
- **ARCHITECTURE** (`architect`): mục 1 (lưu trữ, State management thành ba Cubit, Màu); mục 2 (sơ đồ, "chỉ gọi hai use case", cây thư mục); mục 3 (bước 1, sơ đồ mở app, "cả hai Cubit" ở bước 8, bước 9); mục 4 (`ThemeCubit`); mục 5 (số dòng đọc lỗi); mục 6 (`ThemeCubit`, hai use case giao diện đã có người gọi); mục 7 (dòng mới cho quyết định này; dòng `AppColors` hết ghi `ThemeMode.dark`); mục 8 (bỏ dòng B50, sửa dòng "Thêm một phần vào bảng"; dòng B51: hiệu ứng đang tắt bằng `noAnimation` nên B51 phải bật lại, việc (1) đã xong ở `app_theme.dart`); mục 9. **CONVENTIONS** mục 2: Cubit cần giá trị lúc mở app thì `registerFactoryParam`.
- **TESTING** mục 3: bỏ `MyApp(themeMode:)`, `createLightApp`; câu "chuyển dần trong 200 ms" sửa thành chỉ đúng với `MaterialApp` dựng trần trong widget test, `MyApp` thì đổi ngay; thêm `setWindowsTheme` và việc khung test mặc định là chế độ sáng. BACKLOG tick B50.

## Ngoài phạm vi

Thanh tiêu đề Windows, hiệu ứng 200 ms, đọc Animation effects (B51): tới lúc đó thanh tiêu đề vẫn theo Windows, có thể trái màu với app. `highContrastTheme`. Đổi `LogLevelPicker` về mặt nhìn hay hành vi.

## Rủi ro và câu hỏi mở

- **Đã kiểm trên bản dựng thử** (Flutter 3.50.1, `material_ui` 1.14.0): đổi bằng ngăn và bằng Windows, ở sáu cảnh, khung hình đầu trùng khung hình sau 1 giây từng điểm ảnh; lúc đang tải chỉ khác thanh tiến trình đang chạy. `PriceScreen` và `CoinRatesCubit` là đối tượng cũ, không có request nào. Không có hai dòng trong `app_theme.dart` thì các nút lệch.
- **Đọc mã nguồn**: engine Windows đọc `AppsUseLightTheme` ngay khi khởi động và gửi lại mỗi khi khoá registry này đổi, nên không cần code native cho "trong vòng 1 giây". Phần này test tự động không thấy; thử tay bằng cách đổi chế độ Windows, ca chính thức là ST-F14-02 và ST-F14-03 ở B51.
- **Người dùng quyết, 2026-12-30**: xoá `test/helpers/light_app.dart`; chữ của nút khi rê chuột và vòng focus của nút đổi ngay, không mờ dần 200 ms.
- **Kiến trúc: đạt** (`architect`, 2026-12-30), không phải sửa thiết kế. Đã đọc mã `material_ui` 1.14.0, `get_it` 9.3.0, `bloc` 9.2.3 và chạy bài thử riêng. Lý do đầy đủ ở ARCHITECTURE mục 7.
  - `ThemeCubit` riêng, trên `MaterialApp`, trong `features/settings`: đạt. Dòng `State changed to ThemeChoice` đúng luật F15 (chỉ tên state), vị trí là `ThemeCubit.select`.
  - `registerFactoryParam`: đáng thêm. Cách của `CoinRatesCubit` (tạo rồi gọi một hàm) là một lần `emit`, nên mỗi lần mở app có thêm một dòng đổi state. Chỉ dùng khi giá trị phải có trong state ban đầu (CONVENTIONS mục 2).
  - Tắt hiệu ứng: đạt, và không cản B51. B51 chỉ bỏ hoặc đổi `themeAnimationStyle`; phần trong `appTheme` phải giữ, nếu không các nút tới khoảng 400 ms mới xong.
  - `SegmentPicker` ở `settings/presentation/widgets/`: đúng mức, vì nơi thứ hai cần nó đã có thật và chỉ `settings` dùng.
  - `createApp()` đọc thêm một thiết lập trong cùng `Future.wait` và hạn 5 giây: đạt.
- Ba điều kèm theo cho `implementer`:
  - `animationDuration` còn làm vòng focus của mọi nút hiện ngay khi Tab tới, không lớn dần 200 ms (đã thử); vòng focus của các ngăn vốn đã vậy. Điểm này đi cùng câu hỏi về màu chữ khi rê chuột ở trên.
  - TESTING mục 3: đừng bỏ hẳn câu "chuyển dần trong 200 ms", mà sửa thành chỉ đúng với `MaterialApp` dựng trần trong widget test; `MyApp` thì đổi ngay.
  - `architect` đã sửa ARCHITECTURE mục 1 tới 9 và CONVENTIONS mục 2 theo trạng thái sau B50. Còn lại: số test ở ARCHITECTURE mục 1, và sửa các dòng F14 ở mục 9 nếu test cuối cùng khác danh sách trên.
