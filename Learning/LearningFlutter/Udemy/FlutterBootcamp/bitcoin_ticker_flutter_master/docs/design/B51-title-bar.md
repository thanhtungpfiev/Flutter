# B51 — F14: Thanh tiêu đề Windows

Yêu cầu: F14 (ý "Thanh tiêu đề Windows"; giữ "Theo hệ thống", "Nhớ lựa chọn", "Chuyển màu") trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — kênh Dart sang cửa sổ Windows đầu tiên của app, thêm file ở `lib/core/platform/`, sửa `windows/runner/`

## Quyết định đáng chú ý

- **Thanh tiêu đề đi theo màu app đang hiện.** Mỗi khi bản màu đổi, app gửi cho cửa sổ một tin "tối" hoặc "sáng". Chọn `System`, `Light`, `Dark` hay Windows đổi chế độ đều đi chung một đường này.
- **Chỉ sửa một file trong `windows/`: `windows/runner/flutter_window.cpp`** (cần người dùng đồng ý). Thêm chỗ nhận tin, và bỏ qua thông báo của Windows vốn làm thanh tiêu đề quay về chế độ của Windows. Không thêm package, không xoá file nào.
- **Không nháy lúc mở app.** Tin đầu tiên gửi trong lúc dựng khung hình đầu, còn cửa sổ chỉ hiện sau khi khung hình đó vẽ xong. Đã thử trên bản dựng thử: 28/28 lần mở đều đúng thứ tự.
- **Windows không nhận thì im lặng**: không báo lỗi trên màn hình, không ghi log. F15 liệt kê những gì được ghi và không có việc này; thanh sai màu thì người dùng cũng thấy ngay.
- Đã loại:
  - Gọi thẳng `dwmapi.dll` từ Dart (`dart:ffi`), không sửa runner: runner vẫn đặt lại màu mỗi khi Windows đổi màu nhấn hay hình nền, nên vẫn phải sửa `windows/`; lại phải tự tìm cửa sổ.
  - Package `window_manager` 0.7.2 (bản mới nhất, 2026-12-01): kéo theo cả thư viện native `nativeapi` để dùng đúng một hàm.
  - Sửa `UpdateTheme` trong `win32_window.cpp`: đụng thêm file gốc của Flutter mà không được gì hơn.
  - Tính màu trong `createApp()` rồi gửi trước `runApp`: thêm nơi thứ hai quyết sáng hay tối, dễ lệch với màu thật.

## Giao diện

Thanh tiêu đề vẫn là thanh chuẩn của Windows. App chỉ báo cho Windows dùng kiểu **sáng** hay **tối**, theo bản màu app **đang hiện**, không theo ngăn đang chọn. Mockup F14 ghi rõ thanh tiêu đề trong đó là giả, nên không lấy màu hay hình từ mockup.

- **Bố cục**: không đổi. Tên `Coin Ticker`, biểu tượng, ba nút cửa sổ và chiều cao giữ nguyên.
- **Trạng thái**: thanh tiêu đề không phụ thuộc việc tải giá, lỗi, dữ liệu cũ hay bảng đang mở; các nút của nó bấm được như trước. Lớp phủ của F18 không phủ lên nó.

  | Trạng thái | Thanh tiêu đề |
  | --- | --- |
  | Mở app | Đúng kiểu ngay từ lúc cửa sổ hiện ra, cùng bản màu với nội dung, kể cả khi lựa chọn đã lưu trái với Windows; không hiện kiểu kia rồi mới đổi |
  | Bấm `Light`, `Dark` hoặc `System` | Đổi theo bản màu mới trong 1 giây. Lựa chọn khác nhưng bản màu như cũ (`System` lúc Windows tối sang `Dark`) thì không đổi, không nháy |
  | Đang chọn `System`, Windows đổi chế độ | Đổi cùng app trong 1 giây |
  | Đang chọn `Light` hoặc `Dark`, Windows đổi chế độ, màu nhấn hoặc hình nền | Giữ kiểu sáng, tối của app, không nháy qua kiểu kia |
  | Cửa sổ không ở phía trước | Vẫn đúng kiểu, và vẫn đổi trong 1 giây mà không cần bấm vào cửa sổ. Windows tự làm nhạt chữ và nút |
  | Đang phóng to, thu nhỏ rồi mở lại | Như trên |
  | Windows không nhận yêu cầu đổi kiểu | Giữ thanh Windows đang vẽ; app vẫn đổi màu, không báo lỗi trên màn hình |

- **Chữ**: không đổi, không có chuỗi mới.
- **Màu**: không thêm mã màu nào vào app. Bảng dưới chỉ để biết và đối chiếu khi thử tay, không đưa vào code hay test. Đo ngày 2026-12-30 trên một cửa sổ Win32 dựng thử, Windows 11 bản dựng 26200, máy không bật màu nhấn cho thanh tiêu đề:

  | Kiểu | Đang ở phía trước: nền, chữ | Không ở phía trước: nền, chữ |
  | --- | --- | --- |
  | Tối | khoảng `#231F1D`, `#FFFFFF`: 16,34:1 | `#202020`, `#797979`: 3,74:1 |
  | Sáng | khoảng `#F9F1ED`, `#000000`: 18,83:1 | `#F3F3F3`, `#919191`: 2,84:1 |

  Nền lúc ở phía trước ngả theo hình nền máy nên khác nhau giữa các máy. Chữ lúc không ở phía trước dưới 4,5:1 là màu chuẩn của Windows mà F14 đã chọn, như mọi cửa sổ khác; app không sửa.
- **Bàn phím**: không đổi. Đổi kiểu không lấy focus khỏi ngăn đang đứng, không đưa cửa sổ ra phía trước.
- **Cỡ chữ lớn**: không đổi, Windows lo.

### Việc của Windows, app không can thiệp

- **Windows tự chuyển dần màu thanh tiêu đề trong khoảng 250–300 ms** (đo cả lúc cửa sổ ở phía trước lẫn không), trong khi nội dung đổi ngay trong một khung hình. Vẫn trong mức 1 giây của F14; câu "đổi ngay, không chuyển dần" của F14 nói về màu trong cửa sổ. Không tìm cách tắt.
- Người dùng bật màu nhấn cho thanh tiêu đề (Settings > Personalization > Colors > Show accent color on title bars and windows borders) thì thanh của cửa sổ phía trước mang màu nhấn, không phải sáng hay tối chuẩn. App không đè lên, vì muốn đè thì phải tự chọn màu, điều F14 loại. Chưa đo: phải đổi thiết lập của máy.
- Viền, bóng, màu các nút khi rê chuột, menu khi bấm chuột phải vào thanh tiêu đề, và High Contrast.

### Ràng buộc cho `designer`

- Kiểu lúc mở app phải đặt xong **trước khi cửa sổ hiện**. Đo thử: đặt trước thì mẫu đầu tiên thấy được cửa sổ (khoảng 70 ms sau khi gọi hiện) đã đúng kiểu; đặt sau thì người dùng có thể thấy đoạn chuyển màu 250–300 ms ở trên.
- `Win32Window::UpdateTheme` hiện đặt lại kiểu theo Windows mỗi khi nhận `WM_DWMCOLORIZATIONCOLORCHANGED`. Để nguyên thì nó đè lên lựa chọn `Light`, `Dark`.
- Cần một đường từ Dart sang cửa sổ Windows, hiện app chưa có. Cách làm do `designer` và `architect` chọn.

### Người dùng quyết

Không có điểm nào chờ: F14 đã chốt kiểu nào, màu nào và trong bao lâu.

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core/platform | `lib/core/platform/title_bar.dart` | thêm | `TitleBarSync`: không vẽ gì, trả nguyên `child`; giữ kênh `MethodChannel` |
| — | `lib/main.dart` | sửa | `home` của `MaterialApp` bọc trong `TitleBarSync`; phần bên trong giữ nguyên |
| runner | `windows/runner/flutter_window.cpp` | sửa | (1) `#include` `dwmapi.h`, `flutter/method_channel.h`, `flutter/standard_method_codec.h`, và khối `#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE` như ở `win32_window.cpp`. (2) `OnCreate()`: ngay sau `RegisterPlugins`, đăng ký hàm nhận của kênh. (3) `MessageHandler()`: thêm `case WM_DWMCOLORIZATIONCOLORCHANGED: return 0;` |

Các file khác trong `windows/` không đổi; `dwmapi.lib` đã được link sẵn. Không đăng ký gì thêm trong DI; `domain`, `data`, `ThemeCubit` không đổi. Repo không phải xoá file nào.

```dart
/// Keeps the title bar of Windows as dark or as light as the theme around it (F14).
class TitleBarSync extends StatefulWidget {
  const TitleBarSync({super.key, required Widget child});
}
// Trong state: static const _channel = MethodChannel('bitcoin_ticker/title_bar');
// phương thức 'setDark', tham số bool: true là tối, false là sáng.
```

- **Dart**: gửi trong `didChangeDependencies`, theo `Theme.of(context).brightness`, chỉ khi khác giá trị đã gửi lần trước. Kết thúc lời gọi bằng `.ignore()`, không phải `unawaited`: `unawaited` để lỗi rơi vào nhánh "lỗi không ai bắt" của log. Comment nói vì sao bỏ qua.
- **Runner**: `flutter::MethodChannel<>` là biến cục bộ trong `OnCreate()`; hàm nhận do messenger của engine giữ nên không cần sửa file `.h`. Đúng `setDark` và tham số `bool` thì gọi `DwmSetWindowAttribute(GetHandle(), DWMWA_USE_IMMERSIVE_DARK_MODE, …)`, bỏ qua `HRESULT`, trả `Success()`; còn lại trả `NotImplemented()`. Comment ở `case` mới: lớp cha sẽ đặt lại theo chế độ của Windows, đè lên lựa chọn của app. Không đụng hai dòng `kMinClientWidth`, `kMinClientHeight`.

## Luồng

1. **Mở app**: lớp cha đặt kiểu theo Windows lúc cửa sổ còn ẩn → `runApp` dựng khung hình đầu, `TitleBarSync` gửi `setDark` → cửa sổ đổi kiểu khi còn ẩn → khung hình vẽ xong → `Show()`.
2. **Chọn ngăn, hoặc Windows đổi chế độ lúc đang `System`**: theme đổi → `TitleBarSync` gửi một tin. Bản màu không đổi thì không gửi.
3. **Đang `Light` hoặc `Dark`, Windows đổi chế độ, màu nhấn, hình nền**: runner bỏ qua thông báo, thanh giữ nguyên.
4. **Đang thu nhỏ**: Flutter ngừng dựng hình, nên cả màu trong cửa sổ lẫn thanh tiêu đề đổi ngay khi cửa sổ mở lại.
5. **Lỗi** (Windows từ chối, kênh không có người nhận): bỏ qua, app vẫn đổi màu; lần đổi sau vẫn gửi.

## Điểm chạm cho test

- **Dựng app**: `await init()`, thay `FileSystem` (`MemoryFileSystem(style: FileSystemStyle.windows)`) và `http.Client` trong `sl`, rồi `pumpWidget(await createApp())`. Mở lại app: giữ cùng đĩa giả, `sl.reset()`, `init()`, thay lại, `createApp()`.
- **Tin gửi tới cửa sổ**: `MethodChannel('bitcoin_ticker/title_bar')` (codec mặc định), phương thức `setDark`, tham số `bool`: `true` là kiểu tối, `false` là kiểu sáng.
- **Helper mới** `test/helpers/title_bar.dart`: `List<bool> recordTitleBar(WidgetTester tester, {bool refuses = false})`. Gọi trước `pumpWidget`; trả danh sách tham số của các lần `setDark`, dài thêm ngay lúc app gửi. `refuses: true` thì mọi lần gửi vẫn được ghi lại nhưng nhận `PlatformException`. Tự gỡ khi hết bài; gọi lại trong cùng bài (mở lại app) thì bắt đầu một danh sách mới. Không gọi helper: cửa sổ không có người nhận tin.
- **Lựa chọn đã lưu**: trước `createApp()`, ghi `<LOCALAPPDATA>\bitcoin_ticker\local_store.json` trên đĩa giả (`LOCALAPPDATA` đọc từ `Platform.environment`), JSON object, khoá `theme`, giá trị `"system"`, `"light"` hoặc `"dark"`.
- **Chế độ của Windows**: `setWindowsTheme(tester, Brightness.dark)` ở `test/helpers/windows_theme.dart`; gọi lại giữa bài rồi `pump()` là Windows đổi chế độ. Không gọi thì là chế độ sáng.
- **Chọn ngăn**: `openSettings(tester)` rồi `pickTheme(tester, 'System' | 'Light' | 'Dark')` ở `test/helpers/settings_panel.dart`.
- **App đang hiện bản nào**: `Theme.of(tester.element(find.byType(PriceScreen))).brightness`.
- **File log** trên đĩa giả: `<LOCALAPPDATA>\bitcoin_ticker\logs\*.log`; `settle(tester)` ở `test/helpers/log_disk.dart` đợi ghi xong.
- **Ngoài tầm test tự động**: cửa sổ Windows thật (màu của thanh, lúc cửa sổ hiện ra, thông báo màu của Windows). Không viết bài cho phần này.

## Test cần viết

| Test | Tiêu chí F14 |
| --- | --- |
| `test/core/platform/title_bar_test.dart` (mới): `asks for the brightness of the theme while the first frame is built` (hai bản; widget con thấy tin đã gửi trong lần `build` đầu) | Đúng ngay lúc cửa sổ hiện ra |
| — `asks once when the theme changes, not when it stays the same` | Đổi theo app; không nháy |
| — `ignores a window that refuses or does not listen` (không exception; lần đổi sau vẫn gửi) | Lỗi thì app vẫn đổi màu |
| `main_test.dart`: `opens with the title bar of the theme on screen` (ba lựa chọn × hai chế độ Windows) · `keeps the title bar when Windows changes under Light or Dark, follows it on System` | Kể cả khi trái với Windows |
| `windows_runner_test.dart`: `listens to the title bar channel of the app` (`flutter_window.cpp` có đúng `"bitcoin_ticker/title_bar"` và `"setDark"`) · `keeps the title bar when Windows changes its colours` (có `case WM_DWMCOLORIZATIONCOLORCHANGED:` theo sau là `return 0;`) | Gõ lệch tên thì app im lặng, nên phải có test bắt |
| Integration (`tester`), nhóm `F14 title bar`: từng ngăn, mở lại app, Windows đổi chế độ, lúc đang tải và đang lỗi, cửa sổ từ chối thì màu vẫn đổi, không có thông báo và không có dòng log lỗi | Cả ý "Thanh tiêu đề Windows" |
| **Chỉ kiểm bằng tay**: ST-F14-01 (đổi trong 1 giây), ST-F14-02 (đúng lúc hiện ra, trái với Windows), ST-F14-03 (theo Windows; `Light` thì giữ) | Phần nằm trong runner |

Test cũ không bài nào phải sửa: đã chạy cả 1617 bài với `TitleBarSync` trong `MyApp`, đều xanh.

## Tài liệu phải cập nhật

- **MANUAL_TEST**: ST-F14-01, 02, 03 từ `Chờ B51` thành `Áp dụng`, dời từ mục 7 lên mục 6 ngay sau ST-F18-02, trước ST-F14-04. Mục 7 hết ca: thay câu dẫn bằng "Hiện không có ca nào chờ."
- **USER_MANUAL**: mục 3, cuối đoạn **Theme**, thêm: thanh tiêu đề Windows cũng sáng, tối theo ứng dụng; nếu Windows đang bật "Show accent color on title bars and windows borders" thì thanh của cửa sổ đang dùng mang màu nhấn của Windows.
- **CHANGELOG**, Chưa phát hành, Thêm: dòng `Theme` thêm "thanh tiêu đề Windows sáng, tối theo ứng dụng".
- **UI_GUIDELINES**, chỉ nguồn: "B51" ở dòng Thanh tiêu đề thành `title_bar.dart`, `windows/runner/flutter_window.cpp`; đoạn Cột Nguồn thêm `title_bar.dart` nằm trong `lib/core/platform/`.
- **ARCHITECTURE** (`architect`): mục 2 (`core/platform/` giờ còn nói chuyện với cửa sổ; cây thư mục), mục 3 (bước 1, bước 10), mục 5 (lỗi bị bỏ qua, không log), mục 7 (quyết định này), mục 8 (bỏ dòng B51), mục 9 (test mới). **CONVENTIONS** mục 1, dòng `platform/`.
- **TESTING**: mục 4 thêm `recordTitleBar`. BACKLOG tick B51. LESSONS không có gì mới.

## Ngoài phạm vi

Tự chọn màu cho thanh tiêu đề (`DWMWA_CAPTION_COLOR`), đè lên màu nhấn, tắt đoạn chuyển màu 250–300 ms của Windows, High Contrast. Xoá hay viết lại `UpdateTheme`.

## Rủi ro và câu hỏi mở

- **Vì sao tin luôn tới trước khi cửa sổ hiện** (mã nguồn engine 3.50.1): Dart chạy ngay trên luồng của cửa sổ (`flutter_windows_engine.cc`, `ui_task_runner = platform_task_runner`). Tin được xếp vào hàng đợi của luồng đó lúc đang dựng khung hình (`platform_view_embedder.cc`). `Show()` xếp vào **cùng** hàng đợi, nhưng chỉ sau khi luồng vẽ đã vẽ xong khung hình ấy (`rasterizer.cc`, `SetNextFrameCallback`). Hàng đợi chạy theo thời điểm rồi theo thứ tự xếp (`task_runner.cc`). Nâng Flutter thì ST-F14-02 kiểm lại.
- **Đã thử trên bản dựng thử**, Windows 11, máy ở chế độ tối: 28 lần mở (bản release và debug; đã lưu `light`, `dark`, `system`), lần nào kiểu cũng đặt xong 0,3 tới 1,2 giây trước `Show()`. Gửi thẳng `WM_DWMCOLORIZATIONCOLORCHANGED` lúc app đang sáng: giữ kiểu sáng. Đổi giao diện lúc đang thu nhỏ: kiểu mới tới 18 ms sau khi cửa sổ mở lại. Đang phóng to: đổi được.
- **Chưa thử**: đổi chế độ, màu nhấn, hình nền thật của Windows (phải đổi thiết lập máy; ST-F14-02, ST-F14-03 sẽ kiểm chế độ); Windows 10 (Microsoft chỉ công bố thuộc tính này từ Windows 11 bản dựng 22000; bản không nhận thì thanh giữ như Windows vẽ).
- **Cần người dùng đồng ý**: sửa `windows/runner/flutter_window.cpp`. Không có điểm nào REQUIREMENTS bỏ ngỏ.
- **Kiến trúc: đạt** (`architect`, 2026-12-30), không phải sửa thiết kế. Đã đọc mã engine 3.50.1 cho thứ tự tin và `Show()` (kể cả `ForceRedraw`), vòng đời của hàm nhận, và việc chặn thông báo màu; lý do ở ARCHITECTURE mục 7. Hai điều kèm theo:
  - Giá trị đưa cho `DwmSetWindowAttribute` phải là `BOOL` (4 byte), không phải `bool`. Sai cỡ thì Windows từ chối trong im lặng, vì `HRESULT` bị bỏ qua và không test nào thấy.
  - Các lần thử ở trên đều chạy khi Windows đang tối, nên cảnh app Tối trên Windows sáng chưa có số liệu. Tài liệu Microsoft lại ghi thuộc tính này cho vẽ màu tối "when the dark mode system setting is enabled". ST-F14-02 thao tác 1 kiểm đúng cảnh này. Không đạt thì dừng và hỏi người dùng, vì cách còn lại là tự chọn màu, điều F14 đã loại.
