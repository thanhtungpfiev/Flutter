# B56 — F16: Nút cài đặt, bảng Settings và bảng mức log của console

Yêu cầu: F16 (đổi F11, F13; giữ F8, F10) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có (thư mục `core/ui/`, `core/platform/`, sửa `core/logging/`, mở File Explorer, Cubit mới)

## Quyết định đáng chú ý

- **Không thêm package, không sửa `windows/`.** `Open log folder` chạy thẳng `explorer.exe` của Windows kèm đường dẫn thư mục. Đã chạy thử với đường dẫn có dấu cách và chữ tiếng Việt. Loại `url_launcher` (6.3.3): kéo theo plugin native `url_launcher_windows`, làm đổi file sinh ra trong `windows/`.
- **Bảng console và `Ctrl + Shift + L` chỉ có khi app được dựng kèm console**, đúng thứ bản release không có từ B55. Nhờ vậy test dựng được cả hai bản; `main.dart` không đổi chỗ phân biệt debug và release.
- **Log báo tình trạng của nó cho bảng**: tên file đang ghi, lần ghi gần nhất có hỏng không. Bảng nghe và tự đổi. Dung lượng chỉ tính lúc mở bảng, hoặc lúc hết hỏng; quá 5 giây thì là `Unknown`.
- **Chọn mức**: đổi ngay trong log rồi mới lưu, không đợi. Lưu hỏng thì không báo gì.
- **Bảng `Settings` cũng ghi dòng đổi state** (`State changed to SettingsState`), người dùng chọn ngày 2026-12-29. Mỗi lần mở `Settings` thêm hai dòng, mỗi lần chọn mức thêm một dòng; không mở bảng nào thì file log y như trước. Dòng đổi mức vẫn là dòng cuối trước khi sang `Off`. Ghi các dòng này không tự sinh thêm dòng mới, kể cả khi đĩa hỏng (Luồng bước 9).
- **Dời hai file dùng chung** `glass_panel.dart` và `dracula_colors.dart` (và test của kính) ra `lib/core/ui/`, vì feature `settings` cũng vẽ kính. Đường dẫn cũ mất đi, người dùng đã đồng ý. Loại: để nguyên chỗ, vì khi đó hai feature phụ thuộc vòng vào nhau.
- **Thẻ giá thấp đi** khoảng 17 px ở cửa sổ nhỏ (350 × 470: 119 còn 102) để nhường chỗ cho nút, nên khoảng 50 test đo kích thước hoặc thứ tự Tab trong `price_screen_test.dart` phải sửa theo. Ba cột, có lỗi, cao 470: màn hình bắt đầu cuộn từ cỡ chữ khoảng 135%.

## Giao diện

Theo [mockup F16](mockups/F16-settings.html), trừ phần `Theme` (F14 làm sau). Đơn vị px logic; `S(x)` là `x` nhân cỡ chữ Windows. Ba cỡ Rộng, Vừa, Nhỏ như UI_GUIDELINES; xếp dọc theo Nhỏ. Số đo lấy từ bản dựng thử (màn hình giá và kính thật của app, bảng dựng theo số dưới đây, Segoe UI thật), rộng 350–1920, chữ 100–225%, có và không có lỗi: không chỗ nào tràn. Bản thử không có phần bàn phím và trình đọc màn hình.

### Bố cục

**Nút bánh răng**: tròn 44, hình 22 (`Icons.settings_outlined`), cách mép trên và mép phải 20 (Rộng) hoặc 12. Thẻ đầu tiên bắt đầu ở 76 (Rộng) hoặc 64, tức dưới nút 12 hoặc 8; các lề khác của thẻ giữ nguyên.

- Nút **ghim** ở góc cửa sổ, nền đặc. Nội dung cao hơn cửa sổ (chỉ gặp khi chữ lớn) thì cuộn dưới nút, khoảng 76 hoặc 64 phía trên cuộn theo thẻ. Không giữ thành dải cố định: ở 350 × 470, chữ 225%, có lỗi, dải đó chỉ chừa 5 px để đọc thẻ; ghim nổi thì còn 69.
- 350 × 470, chữ 100%: nút 12–56, thẻ cao 102 (có lỗi: 80,7), thẻ cuối cách thông báo lỗi hoặc thanh đáy 8, không cuộn. 540 × 470 và 1160 × 470 có lỗi cũng không cuộn. Cỡ mở app: hình ký hiệu còn 253 (trước là 297).

**Bảng `Settings`**: kính (`GlassPanel`), bo góc 28, đúng giữa cửa sổ, đè lên mọi thứ kể cả thanh đáy và nút bánh răng. Phần còn lại của cửa sổ không tối đi (đổi ngày 2026-12-29, xem [B60](B60-dim-behind-panels.md)). Rộng 524, hoặc bề rộng cửa sổ trừ 24 nếu nhỏ hơn; cao theo nội dung, tối đa bằng cửa sổ trừ 24, quá thì cả bảng cuộn, kể cả dòng tiêu đề. Kéo cửa sổ thì bảng vẫn mở, vẫn ở giữa, giữ focus.

```
350 × 470, lỗi tải giá, không ghi được log     chữ lớn: hai ngăn một hàng,
+----------------------------------+           nhãn nằm trên giá trị
|                              (*) |           +------------------------------+
| +------------------------------+ |           | Settings                 (x) |
| | Settings                 (x) | |           | Log level                    |
| | Log level                    | |           | [   Debug   ] [####Info####] |
| | [Dbg][#Inf#][Wrn][Err][Off]  | |           | [  Warning  ] [    Error   ] |
| | App start, price loads and...| |           | [    Off    ]                |
| | /!\ Cannot write to the log..| |           | App start, price loads and   |
| | Version   1.4.0              | |           | all problems                 |
| | Log file  None               | |           | Version                      |
| | Folder    %LOCALAPPDATA%\... | |           | 1.4.0                        |
| | Size      Unknown            | |           | Log file                     |
| | (Open log folder)  <- mờ     | |           | 2026-12-28_140532.log        |
| +------------------------------+ |           | ...                          |
| ([RUB ^] /!\ Prices from..  (R)) |           +------------------------------+
+----------------------------------+
```

| | Vừa, Rộng | Nhỏ |
| --- | --- | --- |
| Đệm trong bảng (tính cả viền): ngang; trên; dưới | 21; 17; 21 | 15; 9; 13 |
| Khe giữa các khối (tiêu đề, `Log level`, thông tin, nút) | 12 | 9 |
| Tiêu đề, đậm 700; nút ✕ tròn, hình `Icons.close` | 20; 40, 18 | như trái |
| Nhãn `Log level`, đậm 600; cách hàng ngăn | 13; 6 | 13; 4 |
| Ngăn: cao ít nhất 44, bo góc 14, khe 4, chia đều; chữ đậm 600 | 15 | 13 |
| Câu mô tả, dưới hàng ngăn | 14; cách 6 | 13; cách 4 |
| Dòng thông tin: chữ; khe dòng; khe từ cột nhãn (rộng theo nhãn dài nhất) tới giá trị | 14; 5; 14 | 13; 3; 8 |
| Dòng cảnh báo, trên `Version`: hình 16 (`Icons.warning_amber_rounded`), khe 8, chữ; cách `Version` | 14; 6 | 14; 6 |
| `Open log folder`, sát trái: viên thuốc cao ít nhất 44, đệm ngang 18, hình `Icons.folder_open` 18, khe 8, chữ đậm 700 | 14 | 14 |

Mọi chữ trong bảng: khoảng dòng của font, giãn chữ 0. Cao đo được ở 100%: Nhỏ 296, có cảnh báo 321; Vừa và Rộng 341, có cảnh báo 366. Phần `Theme` của F14 (nhãn và một hàng ngăn, nằm giữa tiêu đề và `Log level`) thêm 74 hoặc 79, thành 395 và 445, vẫn dưới mức 446 của cửa sổ cao 470; đừng nới đệm hay khe.

**Bảng `Console log level`**: cùng khung, chỗ đặt, cỡ và cách đóng; chỉ có tiêu đề, ✕, hàng ngăn (không có nhãn phía trên) và câu mô tả. Cao 136 (Nhỏ) hoặc 159.

### Trạng thái

| Trạng thái | Thấy gì | Bấm được gì |
| --- | --- | --- |
| Mọi trạng thái giá, bảng đóng | Nút bánh răng luôn như nhau; không báo gì về log | Nút bánh răng, kể cả đang tải và đang lỗi |
| Bảng mở, bình thường | Ngăn đang chọn nền tím, câu mô tả của nó, bốn dòng thông tin | Mọi thứ trong bảng; bấm ra ngoài (chuột trái, phải, giữa; kể cả lên bánh răng, Refresh, Retry) chỉ đóng bảng |
| Bảng mở mà đang tải, tải xong, lỗi, tự làm mới | Bảng, ngăn và focus không đổi; phía sau tiến trình vẫn chạy, giá, nhãn, thông báo lỗi hiện và ẩn như không có bảng. Thông báo lỗi giữ nguyên chỗ, bảng đè lên | Như trên; không thứ gì trong bảng bị khoá vì đang tải |
| Vừa chọn một ngăn | Nền tím và câu mô tả đổi ngay, bảng vẫn mở | Như trên; bấm ngăn đang chọn thì không có gì xảy ra |
| `Off` | `Log file` thành `None` ngay; `Size` vẫn là số | Như trên, kể cả `Open log folder` |
| Vừa chọn lại mức khác từ `Off` | `Log file` là `None` tới khi có file, rồi tự thành tên file | Như trên |
| Không ghi được log | Dòng cảnh báo; `Log file` `None`, `Size` `Unknown`; ngăn vẫn theo mức đang chọn | Trừ `Open log folder`: mờ 45%, không nhận focus |
| Hỏng hoặc hết hỏng trong lúc bảng mở | Bốn chỗ trên tự đổi; hết hỏng thì tính lại `Size` | Theo trạng thái mới |
| Đang tính `Size` | Để trống giá trị, giữ chỗ dòng. Không đọc được, hoặc quá 5 giây, thì `Unknown` mà không có cảnh báo | Như bình thường |
| Bấm `Open log folder` mà không tạo được thư mục | Thành trạng thái "Không ghi được log" | |

- `Size` tính một lần lúc mở bảng, không tự chạy theo.
- Mỗi lúc một bảng. `Ctrl + Shift + L` lúc bảng loại tiền hay `Settings` đang mở: bảng đó đóng, bảng console mở. Giữ phím không làm bảng nhấp nháy.
- Không thêm hiệu ứng mở, đóng.

### Chữ

- Tiêu đề `Settings`, `Console log level`; nhãn `Log level`; chú thích khi rê chuột `Settings` (bánh răng), `Close` (✕); nút `Open log folder`; cảnh báo `Cannot write to the log folder`.
- Ngăn và câu mô tả, dùng chung cho hai bảng, trừ dòng cuối:

| Ngăn | Câu mô tả |
| --- | --- |
| `Debug` | `Everything, including requests and file access` |
| `Info` | `App start, price loads and all problems` |
| `Warning` | `Problems the app recovered from, and errors` |
| `Error` | `Only failures` |
| `Off` | `Nothing is written to the log`; bảng console: `Nothing is printed to the console` |

- `Version`: như mockup, không kèm số build: `1.4.0`, không phải `1.4.0+5`. Bản dựng không có thông tin phiên bản: `Unknown`.
- `Log file`: tên file, hoặc `None`. `Folder`: luôn là `%LOCALAPPDATA%\bitcoin_ticker\logs`.
- `Size`: `3.2 MB of 50 MB`; 1 MB = 1024 × 1024 byte, làm tròn tới một chữ số thập phân gần nhất, dấu chấm; có file mà dưới 0,1 thì ghi `0.1 MB`, không có file nào thì `0.0 MB`.

### Màu

Chỉ dùng màu đã có. "Xấu nhất" là khi phía sau kính là `#F8F8F2` nguyên chất, nền kính thành `#505158`.

| Phần tử | Màu trên nền | Tương phản |
| --- | --- | --- |
| Bánh răng | `#F8F8F2` trên `#2B2C32` đặc (`#F8F8F2` 8% trên nền màn hình) | 13,10:1 |
| Tiêu đề, câu mô tả (màu và tương phản đổi ngày 2026-12-29, xem [B60](B60-dim-behind-panels.md)), giá trị; hình ✕ trên nền `#F8F8F2` 8% | `#F8F8F2` | xấu nhất 7,41:1; 6,02:1 |
| Nhãn `Log level`, `Version`, `Log file`, `Folder`, `Size` | `#CECFCC` | xấu nhất 5,04:1 |
| Ngăn chưa chọn, nền `#F8F8F2` 8%; rê chuột 12% | `#F8F8F2` | xấu nhất 6,02:1; 5,45:1 |
| Ngăn đang chọn, nền đặc `#BD93F9`, cả lúc rê chuột | `#21222C` | 6,55:1 |
| Cảnh báo: chữ và hình | `#FFB86C` | xấu nhất 4,64:1 |
| `Open log folder`, nền 8%; rê chuột: chữ `#F8F8F2`, nền 12% (như `Retry`) | `#8BE9FD` | xấu nhất 4,67:1; 5,45:1 |

Bánh răng và ✕ khi rê chuột: như Refresh. Không dùng `#8BE9FD` trên nền 12% (4,19:1).

### Bàn phím và trình đọc màn hình

- Tab ngoài bảng: bánh răng → `Retry` (nếu có) → nút loại tiền → Refresh. Không có gì được focus sẵn lúc mở app, như hiện nay.
- Mở bảng nào thì focus cũng vào ✕, như mockup. Tab chạy vòng: ✕ → nhóm ngăn → `Open log folder` (nếu không khoá); Shift+Tab ngược lại.
- Nhóm ngăn là **một** chặng Tab, vào ở ngăn đang chọn. Trái, Lên: ngăn trước; Phải, Xuống: ngăn sau, kể cả khi hai ngăn một hàng; dừng ở `Debug` và `Off`. Di chuyển không đổi mức; Enter (cả bàn phím số) hoặc Space mới chọn, focus ở lại ngăn đó.
- Giữ Enter hay Space lúc mở không được đóng bảng ngay. Esc đóng được dù focus ở đâu, kể cả khi vừa có nút bị khoá.
- Đóng cách nào, cả hai bảng, thì focus về bánh răng. Trường hợp `Ctrl + Shift + L` đóng một bảng để mở bảng console thì focus vào ✕ của bảng console. Tải giá xong lúc bảng mở không kéo focus ra khỏi bảng.
- `Open log folder` đang có focus mà bị khoá thì focus về ✕.
- Vòng focus chung của app (`#8BE9FD` 2 px, cách 2 px; vừa đúng khe 4 giữa hai ngăn) cho bánh răng, ✕, ngăn và `Open log folder`. Chỉ hiện khi thao tác cuối là bàn phím, kể cả `Ctrl + Shift + L`, như nút loại tiền.
- Bảng cuộn thì phần tử được focus tự cuộn vào tầm nhìn; Page Up, Page Down cuộn bảng.
- Trình đọc màn hình: bánh răng là nút `Settings`; bảng là hộp thoại mang tên tiêu đề; ✕ là nút `Close`; nhóm ngăn mang tên `Log level` hoặc `Console log level`, mỗi ngăn là lựa chọn trong nhóm, có tên và trạng thái đang chọn; mỗi dòng thông tin đọc một lượt, `Log file, None`; hình cảnh báo và hình thư mục bỏ qua; `Open log folder` bị khoá thì đọc là không dùng được. Câu cảnh báo hiện ra lúc bảng đang mở thì được đọc ngay. Bảng mở thì không đi tới được phần phía sau; thông báo lỗi mới của giá vẫn được đọc.

### Cỡ chữ lớn (tới 225%)

- Mọi chữ trong bảng đọc trọn, được xuống dòng, không rút gọn, không thu nhỏ; hình giữ cỡ. Bảng cuộn khi cao hơn cửa sổ trừ 24.
- Một ngăn hẹp hơn `S(50,1) + 4` (Nhỏ) hoặc `S(57,8) + 4` (Vừa, Rộng), tức chữ `Warning` thêm 2 mỗi bên: ngăn xếp **hai một hàng**, đều nhau, ngăn cuối lẻ thì chiếm nửa hàng; cùng lúc đó nhãn thông tin nằm trên giá trị, các dòng cách nhau 6. Gặp từ 104% ở 350 px, 155% ở cỡ mở app; không gặp ở 100% (ngăn 56 ở 350 px).
- Bánh răng giữ 44. Khi cuộn, nó đè lên góc phải trên của phần đang thấy; cuộn thêm thì đọc được phần bị đè. Riêng 350 × 470, 225%, có lỗi: thông báo lỗi chỉ chừa 69 px như trước nay, nên một hai chữ số cuối của giá dài nhất có thể nằm dưới nút tới khi kéo rộng cửa sổ hoặc hết lỗi.

### Ràng buộc cho `designer`

- Không cần package cho phần nhìn. Cần biết từ log: tên file đang ghi, lần ghi gần nhất có lỗi không (lần ghi bị bỏ vì treo cũng tính là lỗi), tổng dung lượng; bảng phải đổi theo khi hai thứ đầu đổi. Cần mở File Explorer.
- `appVersion` đang gồm số build; bảng không hiện phần đó.
- Bánh răng không được là dải chiếm chỗ ngoài vùng cuộn, xem Bố cục.
- UI_GUIDELINES ghi nguồn của phần mới là "B56"; `implementer` thay bằng tên file thật.

### Người dùng quyết

Không có điểm nào chờ. Người dùng đã chọn mockup ngày 2026-12-28 (bảng: hướng B; chỗ đặt nút: hướng D). Khác mockup, đều nhỏ hoặc do số đo:

- khe giữa các khối ở Vừa và Rộng là 12 thay vì 14: với 14, thêm `Theme` thì bảng cao 453, phải cuộn ở 540 × 470;
- bỏ câu `File Explorer opens` cạnh nút: nó chỉ thay cho cửa sổ File Explorer mà mockup không mở được;
- nhóm ngăn là một chặng Tab thay vì năm, và chọn bằng Enter hay Space như REQUIREMENTS;
- hình bánh răng, ✕, thư mục lấy từ bộ `Icons` như các hình khác của app.

Đã loại: ngăn thu nhỏ chữ cho vừa khi chữ Windows lớn (người cần chữ lớn lại không được chữ lớn); năm ngăn thành năm hàng (thêm 192 px, phải cuộn sớm); bánh răng cuộn theo thẻ (trái "luôn thấy").

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `core/logging/log_file_writer.dart`, `app_logger.dart` | sửa | Tình trạng ghi, đo dung lượng, tạo thư mục (chữ ký dưới) |
| core | `core/platform/folder_opener.dart` | thêm | `FolderOpener`, `openFolderInExplorer` |
| core | `core/ui/glass_panel.dart`, `core/ui/dracula_colors.dart` | dời | Từ `coin_rates/presentation/widgets/`, bằng `git mv`; `DraculaColors` thêm `raised` `#2B2C32` cho nền bánh răng |
| presentation | `settings/presentation/cubit/settings_cubit.dart`, `settings_state.dart` | thêm | |
| presentation | `settings/presentation/widgets/settings_button.dart` | thêm | `SettingsButton` |
| | `settings_panel.dart`, `console_level_panel.dart` | thêm | `SettingsPanel`, `ConsoleLevelPanel` |
| | `panel_frame.dart` | thêm | Khung chung: kính, tiêu đề, ✕, cuộn, vòng Tab, Esc |
| | `log_level_picker.dart` | thêm | Năm ngăn và câu mô tả, chung cho hai bảng |
| | `settings/presentation/formatters/settings_formatter.dart` | thêm | `formatLogSize`, `formatVersion` |
| presentation | `coin_rates/presentation/pages/price_screen.dart` | sửa | Nút, hai bảng, phím tắt, lề trên của thẻ |
| — | `injection_container.dart`, `main.dart` | sửa | Đăng ký `FolderOpener` (lazy singleton, cạnh `Clock`; truyền `windowsFolder: Platform.environment['SystemRoot'] ?? r'C:\Windows'`), `SettingsCubit` (factory, `version: appVersion`); `MyApp` dùng `MultiBlocProvider`, `SettingsCubit` để lazy như mặc định |

```dart
// core/logging/log_file_writer.dart, export lại từ app_logger.dart
typedef LogFileStatus = ({String? fileName, bool cannotWrite});

// LogFileWriter và AppLogger cùng có; AppLogger không có writer thì fileStatus luôn là (null, true)
LogFileStatus get fileStatus;                  // ban đầu (fileName: null, cannotWrite: false)
Stream<LogFileStatus> get fileStatusChanges;   // broadcast, chỉ phát khi khác giá trị trước
Future<int?> measureFiles();                   // tổng số byte; null: không đọc được hoặc quá 5 giây; chưa có thư mục: 0
Future<String?> prepareFolder();               // đường dẫn thật; null: không tạo được, và cannotWrite thành true
static const maxTotalBytes = 50 * 1024 * 1024; // thay _maxTotalBytes
// chỉ AppLogger
LogThreshold get fileLevel;
LogThreshold get consoleLevel;
bool get hasConsole;

// core/platform/folder_opener.dart
typedef FolderOpener = Future<void> Function(String path);
// chạy <windowsFolder>\explorer.exe, ProcessStartMode.detached; ném ProcessException khi không chạy được
Future<void> openFolderInExplorer(String path, {required String windowsFolder});

// settings/presentation/cubit
class SettingsState extends Equatable {
  const SettingsState({required this.fileLevel, required this.consoleLevel, required this.fileStatus,
      this.size, this.isReadingSize = false});
  final LogThreshold fileLevel;
  final LogThreshold consoleLevel;
  final LogFileStatus fileStatus;
  final int? size;          // byte; null: chưa đo, đang đo hoặc không đọc được
  final bool isReadingSize;
  bool get cannotWrite;
  String? get logFileName;  // null khi Off hoặc cannotWrite
}
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({required AppLogger logger, required SaveFileLogLevel saveFileLogLevel,
      required SaveConsoleLogLevel saveConsoleLogLevel, required FolderOpener openFolder, required this.version});
  final String version;      // nguyên appVersion; SettingsPanel gọi formatVersion lúc vẽ
  void selectFileLevel(LogThreshold level);
  void selectConsoleLevel(LogThreshold level);
  Future<void> readLogSize();
  Future<void> openLogFolder();
  @override
  void onChange(Change<SettingsState> change);  // ghi tên state, forCaller: true
  void _onFileStatus(LogFileStatus status);     // nghe fileStatusChanges, truyền thẳng tên hàm
}

// widgets; isSmall là cỡ Nhỏ hoặc xếp dọc
const SettingsButton({required FocusNode focusNode, required bool showsRing, required VoidCallback onPressed});
const SettingsPanel({required bool isSmall, required bool showsRing, required VoidCallback onClosed});
const ConsoleLevelPanel({required bool isSmall, required bool showsRing, required VoidCallback onClosed});
const PanelFrame({required String title, required bool isSmall, required bool showsRing, required VoidCallback onClosed, required List<Widget> children});
const LogLevelPicker({required String name, required bool showsLabel, required String offDescription,
    required LogThreshold selected, required bool isSmall, required bool showsRing, required ValueChanged<LogThreshold> onSelected});
String formatLogSize(int bytes);             // '3.2 MB of 50 MB'
String formatVersion(String appVersion);     // '1.4.0+5' -> '1.4.0', 'unknown' -> 'Unknown'
```

## Luồng

1. **Tình trạng ghi**: cập nhật ở cuối mỗi lượt **ghi**: xong thì (tên file, `false`), hỏng hoặc bị bỏ vì treo thì (`null`, `true`). Lượt chỉ dọn file cũ khi mở app ở `Off` không đổi gì.
2. **Mở `Settings`**: đóng bảng khác nếu có, gọi `readLogSize()` trước khi dựng bảng để không loé số cũ, focus vào ✕. Không gọi `restartAutoRefresh`. Đang `cannotWrite` thì không đo. Kết quả đo về muộn, khi đã có lần đo mới hơn, thì bỏ. Lần đo trước còn treo thì dùng lại nó, không mở thêm lượt đọc đĩa.
3. **Chọn mức**: trùng mức cũ thì thôi; khác thì **đúng thứ tự** đổi `AppLogger`, `emit`, rồi lưu không đợi. `AppLogger` là nguồn duy nhất của mức đang dùng.
4. **`cannotWrite` đổi lúc bảng mở**: Cubit nghe stream và `emit`; từ hỏng thành hết hỏng thì đo lại `Size`. Bảng đọc câu cảnh báo bằng `SemanticsService.sendAnnouncement`, như lỗi tải giá.
5. **`Open log folder`**: `prepareFolder()` rồi `FolderOpener`; đang chạy thì lần bấm sau bỏ qua. Không tạo được thư mục: thành trạng thái hỏng. Explorer không chạy được: bắt lỗi, ghi một dòng `WARNING` `Could not open the log folder` kèm lỗi gốc, bảng không đổi. Không xét mã thoát: `explorer.exe` trả 1 cả khi mở được.
6. **`Ctrl + Shift + L`**: xử lý trong handler `HardwareKeyboard` sẵn có của `PriceScreen`, bỏ lần lặp khi giữ phím, tính là thao tác bàn phím. `PriceScreen.hasConsole` là `false` thì không làm gì; `createApp()` đọc `AppLogger.hasConsole` và `MyApp` truyền vào, không đọc qua `SettingsCubit` để phím này không tạo Cubit ở bản release. Đang mở bảng console thì đóng; bảng khác thì đóng nó rồi mở.
7. **Dựng bảng**: `Stack` bọc ngoài `Scaffold`: `Scaffold`, bánh răng, `ModalBarrier(onDismiss)`, bảng. Một biến enum giữ bảng nào đang mở; bảng loại tiền vẫn dùng `_panel`; mở một bảng thì đóng bảng loại tiền. Không dùng `OverlayPortal` (LESSONS, `ModalBarrier`) hay `showDialog` (route riêng, phải tự đồng bộ focus và phím tắt).
8. **Bẫy đã gặp khi dựng thử**:
   - Phím Enter, Space **lặp** phải bị nuốt quanh nút và bảng, không thì giữ phím là đóng bảng ngay.
   - Đổi `skipTraversal` của ngăn trong `build`, không trong listener của `FocusNode` (`ConcurrentModificationError`).
   - Tab quay vòng không tự cuộn ✕ vào tầm nhìn: cần `requestFocusCallback` cuộn theo cả hai chiều.
   - Ngăn dùng `InkWell` với `Semantics(inMutuallyExclusiveGroup, checked)`, không dùng `TextButton`: có cờ nút thì Windows đọc là nút chứ không phải lựa chọn.
   - Bánh răng và ✕ cần cả `tooltip` lẫn `semanticLabel` của `Icon`.
   - Focus chỉ trả về bánh răng khi bảng đóng; `_onState` lúc tải xong không được kéo focus khỏi bảng.
9. **Dòng đổi state của `SettingsCubit`**: `onChange` gọi `super` rồi ghi `INFO` `State changed to <runtimeType>`, `forCaller: true`, như `CoinRatesCubit`. Số dòng, thứ tự và vị trí dưới đây đã chạy đúng trên bản dựng thử với `AppLogger` thật và đĩa giả: đổi mức, từ `Off`, sang ngày mới, ghi lỗi, ghi treo.
   - **Lúc nào có**: `BlocProvider` để lazy, và `PriceScreen` chỉ đọc Cubit khi mở bảng hoặc nhấn phím tắt; dựng Cubit không phải là đổi state. Nên lúc khởi động, và cả lần chạy không mở bảng, không có dòng nào của nó. Mở `Settings`: hai dòng (bắt đầu đo, đo xong), không dòng nào khi `cannotWrite`. Mở bảng console: không dòng nào. Chọn mức: một dòng. Đã dựng thì Cubit sống tới khi đóng app, nên về sau sang file mới, hỏng, hết hỏng đều có dòng dù bảng đã đóng.
   - **Không lặp vô hạn**: `fileStatusChanges` chỉ phát khi giá trị khác lần trước. Vòng dài nhất là tình trạng đổi → `emit` → một dòng → ghi dòng đó → tình trạng vẫn thế → dừng. Sang file mới: dòng nằm trong chính file mới, tên không đổi nữa. Đĩa hỏng hoặc treo: dòng đó cũng hỏng, vẫn là (`null`, `true`). Hết hỏng: thêm một dòng cho tình trạng và hai dòng đo lại `Size`, rồi dừng. Hỏng rồi thì lần thử sau vẫn bắt đầu từ đúng sự kiện cũ, nên trên một đĩa không đổi tình trạng không tự nhảy qua lại. Điều kiện để đúng: `LogFileWriter` không phát theo từng dòng hay theo dung lượng, và `size` không tự đo lại sau mỗi lần ghi.
   - **Thứ tự với dòng đổi mức**: `setFileLevel` ghi dòng đổi mức theo mức cũ rồi mới đổi, `emit` đến sau. Sang `Off`: dòng đổi state bị lọc khỏi file, nên dòng đổi mức là dòng cuối; tình trạng đổi sau đó cũng không vào file. Từ `Off` chọn `Debug` hay `Info`: dòng đổi mức, rồi dòng đổi state; file vừa tạo làm tình trạng đổi thì thêm một dòng đổi state. Sang `Warning` hay `Error`: chỉ có dòng đổi mức. Ở `Off`, mở bảng không tạo file.
   - **Vị trí (F17)**: mỗi hàm tự gọi `emit`, không gom vào hàm phụ, để dòng log trỏ vào `selectFileLevel`, `selectConsoleLevel`, `readLogSize` hoặc `_onFileStatus`. Nghe stream bằng `listen(_onFileStatus)`: viết closure trong constructor thì vị trí thành `SettingsCubit.new`, đúng luật nhưng không nói gì.

## Điểm chạm cho test

- Dựng app: `await init()` là bản release; `await init(console: lines.add)` là bản chạy từ mã nguồn (`void Function(String event)? console`). Rồi gỡ và đăng ký lại trong `sl` (`lib/injection_container.dart`) trước `await createApp()` (`lib/main.dart`), đều bằng `registerLazySingleton`: `http.Client`, `FileSystem`, `Clock` (`DateTime Function()`), và mới có `FolderOpener` (`typedef FolderOpener = Future<void> Function(String path)`, `lib/core/platform/folder_opener.dart`). **Luôn** thay `FolderOpener` bằng hàm giả, nếu không test mở File Explorer thật. `tearDown` gọi `sl.reset()`. Mở lại app: giữ cùng `MemoryFileSystem(style: FileSystemStyle.windows)` rồi dựng lại.
- Kiểu widget: `SettingsButton`, `SettingsPanel`, `ConsoleLevelPanel` ở `lib/features/settings/presentation/widgets/` (`settings_button.dart`, `settings_panel.dart`, `console_level_panel.dart`); kính `GlassPanel` ở `lib/core/ui/glass_panel.dart`; `DraculaColors` ở `lib/core/ui/dracula_colors.dart`. Không có `Key` mới.
- Helper mới `test/helpers/settings_panel.dart`: `Finder settingsButton`, `settingsPanel`, `consoleLevelPanel`; `Finder levelSegment(String name)` (ngăn trong bảng đang mở, ví dụ `'Debug'`); `Finder openFolderButton`; `Future<void> openSettings(WidgetTester tester)` (bấm bánh răng, pump); `Future<void> pickLogLevel(WidgetTester tester, String name)` (bấm ngăn, pump; bảng phải đang mở); `Future<void> pressConsoleShortcut(WidgetTester tester)` (nhấn và nhả `Ctrl + Shift + L`, pump); `Future<void> tabTo(WidgetTester tester, Finder target)` (nhấn Tab tới khi `target` giữ focus, báo lỗi sau 10 lần; với ngăn thì chỉ dùng cho ngăn đang chọn).
- Tooltip: `Settings` (bánh răng), `Close` (✕). `find.byType(IconButton)` thấy cả bánh răng; tìm Refresh bằng `find.widgetWithIcon(IconButton, Icons.refresh)`.
- Semantics: bảng có `SemanticsRole.dialog` và nhãn là tiêu đề; nhóm ngăn có nhãn `Log level` hoặc `Console log level`; mỗi ngăn có nhãn là tên mức, cờ `isInMutuallyExclusiveGroup` và `isChecked`; dòng thông tin là một nút semantics `<nhãn>, <giá trị>`. Câu đọc ngay: `tester.takeAnnouncements()`.
- Tiêu đề `Settings`, `Console log level`; nhãn `Log level`, `Version`, `Log file`, `Folder`, `Size`; nút `Open log folder`; cảnh báo `Cannot write to the log folder`; giá trị thiếu `None` (file), `Unknown` (dung lượng, phiên bản). `Version` không kèm số build: `1.4.0`; hằng `appVersion` (`lib/injection_container.dart`) thì có, và khi chạy test bằng `version` của `pubspec.yaml`.
- Câu mô tả: Debug `Everything, including requests and file access` · Info `App start, price loads and all problems` · Warning `Problems the app recovered from, and errors` · Error `Only failures` · Off `Nothing is written to the log`, ở bảng console `Nothing is printed to the console`.
- `Size`: `3.2 MB of 50 MB`; 1 MB = 1024 × 1024 byte, một chữ số thập phân; có file mà dưới 0,1 thì `0.1 MB`, không có file thì `0.0 MB`; đang tính thì để trống.
- Thư mục log thật: `<Platform.environment['LOCALAPPDATA']>\bitcoin_ticker\logs`, file `YYYY-MM-DD_HHmmss.log`; file lưu `bitcoin_ticker\local_store.json`, khoá `log_level`, `console_log_level`, giá trị `debug`, `info`, `warning`, `error`, `off`.
- Chuỗi log mới: `State changed to SettingsState` (Cubit `SettingsCubit`, file `settings_cubit.dart`) · `Could not open the log folder`, theo sau là `: <kiểu lỗi>: <nội dung>`. Chuỗi có sẵn: `State changed to CoinRatesLoaded` · `Log level changed from Info to Debug` · `App <appVersion> started`. Dạng dòng: `YYYY-MM-DD HH:mm:ss.SSS ±HH:mm <MỨC> [<file>:<dòng> <Lớp.hàm>] <nội dung>`.
- Đĩa hỏng: `FaultyFileSystem(FileSystem delegate, {required String folder})` ở `test/helpers/faulty_file_system.dart`, `fault = DiskFault.writeFails` hoặc `hangs`, `releaseHung()`. Lần ghi treo bị bỏ sau 30 giây, việc đo `Size` bị bỏ sau 5 giây: `pump` quá các mốc đó. Chờ log bình thường: `pump(const Duration(milliseconds: 10))` vài lần.
- Đo bố cục: `await loadSegoeUi()` (`test/helpers/segoe_ui.dart`) trong `setUpAll`. Helper sẵn có: `currencyButton`, `pickCurrency(tester, 'SGD')` ở `test/helpers/currency_panel.dart`; `ErrorNotice` ở `lib/features/coin_rates/presentation/widgets/error_notice.dart`.

## Test cần viết

Ba cỡ: 350 × 470, 540 × 470 và 1280 × 720, mỗi cỡ có và không có thông báo lỗi.

**Unit** — `log_file_writer_test.dart`, `app_logger_test.dart`, `settings_cubit_test.dart`, `settings_formatter_test.dart`, `folder_opener_test.dart` (ở `test/core/platform/`), `injection_container_test.dart`

- Tình trạng có tên file sau lần ghi được; thành hỏng khi ghi lỗi, khi treo quá 30 giây, khi không tạo được thư mục, khi thiếu `LOCALAPPDATA`; hết hỏng sau lần ghi được; chỉ phát khi đổi (Không ghi được log).
- Dọn file lúc mở app ở `Off` không đổi tình trạng (Dòng đổi mức, Off).
- Tình trạng không phát lại khi ghi thêm vào cùng file, hay khi lần ghi sau lại hỏng (F15, Cubit đổi state).
- Đo chỉ tính file đúng tên log; chưa có thư mục ra 0; đọc lỗi hoặc quá 5 giây ra `null`; gọi lại lúc còn treo không mở lượt đọc mới (Thông tin, Size).
- `prepareFolder` tạo thư mục chưa có và trả đường dẫn thật; không tạo được thì `null` và thành hỏng (Open log folder).
- Cubit: chọn mức đổi logger rồi lưu; mức cũ thì không làm gì; lưu hỏng thì mức vẫn đổi, không báo (Chọn mức, Nhớ mức). Mức console không chạm mức file và không ghi dòng đổi mức (Bảng console).
- Cubit: `Off` hoặc hỏng thì tên file là `null`; hết hỏng thì đo lại; kết quả đo cũ bị bỏ; `close()` ngừng nghe (Thông tin, Không ghi được log).
- Cubit: mở thư mục gọi opener đúng một lần dù bấm liền; opener ném lỗi thì ghi một `WARNING`, state không đổi (Open log folder).
- Cubit với `AppLogger` thật trên đĩa giả: mỗi lần đổi state có đúng một dòng `INFO` chỉ có tên state; dựng Cubit thì không có dòng nào (F15).
- Cũng bộ dựng đó: dòng đổi state trỏ vào `selectFileLevel`, `selectConsoleLevel`, `readLogSize`, `_onFileStatus`, không bao giờ `onChange` hay `SettingsCubit.new` (F17).
- Cũng bộ dựng đó, đợi tới khi yên: sang ngày mới thêm đúng một dòng đổi state; đĩa hỏng, đĩa treo rồi hết hỏng thì số dòng đúng như Luồng bước 9 và không tăng nữa (F15).
- `Info` sang `Debug`: dòng đổi mức rồi dòng đổi state; sang `Off`: dòng đổi mức là dòng cuối; `Off` sang `Info`: dòng đổi mức đứng trước mọi dòng đổi state; `Off` sang `Error`: chỉ dòng đổi mức (Dòng đổi mức).
- `formatLogSize` ở 0 byte, 1 byte, 0,1 MB, 3,2 MB, 50 MB; `formatVersion` có và không có số build, `unknown` (Thông tin).
- `openFolderInExplorer` ném `ProcessException` khi `windowsFolder` là thư mục tạm không có `explorer.exe`; viết bằng `test()` (Open log folder). Nhánh mở được là cửa sổ thật, do ST-F16-01 bước 2 phủ.
- `init()` có `hasConsole` là `false`, `init(console: …)` là `true` (Bảng console).

**Widget** — `settings_panel_test.dart`, `console_level_panel_test.dart`, `price_screen_test.dart`; `glass_panel_test.dart` dời theo file

- Bánh răng, ba thẻ, thanh đáy và thông báo lỗi nằm trọn, không chồng nhau, không cuộn, ở ba cỡ (Nút cài đặt; F11).
- Bánh răng bấm được lúc đang tải, lỗi, chưa có dữ liệu, và khi nội dung đã cuộn (Nút cài đặt).
- Cả hai bảng nằm trọn, ở giữa, không cuộn ở ba cỡ, kể cả khi có cảnh báo; ở 150% và 225% không tràn và cuộn tới được dòng cuối (Bảng Settings).
- ✕, Esc, bấm ngoài bằng trái, phải, giữa đều chỉ đóng, kể cả bấm lên Refresh, Retry, bánh răng (Bảng Settings).
- Ngăn đang chọn tô nền kèm đúng câu mô tả, cả năm mức, hai bảng (Chọn mức log). Hai ngăn một hàng khi chữ lớn, chữ không bị cắt.
- Bốn dòng thông tin đúng ở bình thường, `Off`, hỏng, đang tính; không chỗ nào có đường dẫn thật (Thông tin).
- Hỏng rồi hết hỏng lúc bảng mở: cảnh báo, `Log file`, `Size`, nút tự đổi; nút bị khoá đang focus thì focus về ✕; cảnh báo được đọc (Không ghi được log).
- Tab chạy vòng trong bảng; mũi tên không đổi mức, dừng ở hai đầu; Enter, Enter bàn phím số, Space chọn; giữ Enter lúc mở không đóng; đóng cách nào focus cũng về bánh răng; vòng focus hiện sau phím và ẩn sau chuột (Bàn phím).
- Nhãn, vai trò, ngăn đang chọn đúng cho trình đọc màn hình; phía sau bảng không tới được (Bàn phím và trình đọc màn hình).
- Mọi chữ trên kính trắng nhất đạt tương phản ở bảng Màu; cả hai bảng là `GlassPanel` (F13, Kính).
- Sửa test cũ, không nới điều đang kiểm: finder Refresh theo hình; cao thẻ và hình ký hiệu theo lề mới; Tab đầu tiên là bánh răng; ba cột, 150%, có lỗi, cao 470: kiểm "cuộn thì đọc được".

**Integration** — `test/integration/settings_panel_flow_test.dart` (`tester`, từ REQUIREMENTS), qua `init()` thật

- Mỗi mức ghi đúng các dòng của nó ngay sau khi bấm; dòng đổi mức là dòng cuối trước `Off`; chọn lại từ `Off` thì ghi tiếp (Mỗi mức ghi gì, Dòng đổi mức).
- Mở lại app giữ mức của file và của console, loại tiền và giá còn nguyên; lưu hỏng thì về mức cũ sau khi mở lại (Nhớ mức).
- `Ctrl + Shift + L` mở, đóng, thay bảng `Settings` và bảng loại tiền, chạy được lúc đang tải và đang lỗi; `init()` không console thì không làm gì; đổi mức console không ghi dòng đổi mức vào file, dòng đổi state thì có (Bảng console).
- `Open log folder` tạo thư mục khi chưa có rồi mở đúng thư mục; `FolderOpener` ném lỗi thì màn hình không đổi và log có đúng một `WARNING` (Open log folder).
- Dòng đổi state của `Settings` có trong file, mức `INFO`, chỉ tên state; mở app mà không mở bảng thì không có; ở `Off`, mở bảng không tạo file và không thêm dòng (F15).
- Mở, đóng, đổi mức: không request mới, tự làm mới vẫn đúng giây thứ 60, lỗi, giá, nhãn giờ như cũ; tự làm mới lúc bảng mở thì bảng vẫn mở (Độc lập với việc tải giá).

Test cũ về nội dung log không phải sửa vì dòng đổi state mới: `log_location_flow_test.dart`, `price_load_log_flow_test.dart`, `log_level_flow_test.dart`, `log_file_app_flow_test.dart`, `main_test.dart` và `coin_rates_cubit_test.dart` đều không mở bảng, mà Cubit là lazy. Một trong số đó đỏ thì Cubit đang bị dựng sớm: sửa code, không sửa test.

**End-to-end** — `integration_test/app_test.dart`: máy đang lưu mức `Off` thì báo rõ lý do thay vì chờ hết giờ. Không bấm `Open log folder`.

## Tài liệu phải cập nhật

- REQUIREMENTS: dòng F11 thành "Nút cài đặt, ba thẻ giá và thanh đáy…"; dòng Kính của F13 thêm bảng `Settings` và bảng `Console log level`. Giữ nguyên bảng "Đang ghi / Thành" của F16, như F15 và F17. Ba dòng đã sửa sẵn theo câu trả lời của người dùng (F15 "mỗi lần Cubit đổi state"; F16 bảng console và nút `Open log folder`) đi cùng commit cài đặt.
- MANUAL_TEST: ST-F16-01 tới 05 thành `Áp dụng`, dời lên mục 6 sau ST-F17-02; câu mở đầu mục 7 chỉ còn F14. Sửa ST-F11-01, ST-F13-01, ST-F13-02, ST-F13-04, ST-F1-03 (thêm nút cài đặt) và ST-F15-01 bước 1 (đang ghi "không có nút hay thông báo nào về log"). Dòng đổi state mới không làm ca nào lệch: ST-F17-01 bước 1 không mở bảng, ST-F16-02 bước 3 vẫn thấy dòng đổi mức ở cuối file.
- UI_GUIDELINES: cột Nguồn "B56" thành tên file thật; đường dẫn mới của hai file dời.
- ARCHITECTURE, CONVENTIONS: `architect` đã viết và sẽ sửa theo dòng đổi state; `implementer` chỉ đối chiếu với code, sửa số test ở ARCHITECTURE mục 1 và bảng test ở mục 9.
- TESTING: mục 1 và 4 thêm `FolderOpener` là biên ngoài, bài nào bấm `Open log folder` thì phải thay; thêm helper mới và lưu ý `Off` của end-to-end.
- AUDIT_CHECKLIST mục 5.1 (đang đòi "state sealed"): thêm ngoại lệ, Cubit chỉ giữ vài giá trị đổi độc lập (`SettingsCubit`) thì state là một lớp, theo CONVENTIONS mục 2.
- USER_MANUAL: nút bánh răng ở mục 2; mục 4: bật `Debug`, làm lại lỗi, bấm `Open log folder`, gửi file ở dòng `Log file`, chọn lại `Info`; câu "không ghi được log… không báo gì" thêm "trừ trong bảng Settings"; mục 5: mức log được nhớ. Không nhắc `Ctrl + Shift + L`. CHANGELOG: phần chưa phát hành.
- LESSONS: các bẫy ở Luồng bước 8, chỉ những cái chưa có. BACKLOG: tick B56. `design/README.md`: `đã cài đặt`.

## Ngoài phạm vi

- Phần `Theme` (B48–B51). Nó sẽ là một khối con của `SettingsPanel`, giữa tiêu đề và `Log level`; không dựng sẵn chỗ trống hay tham số cho nó.
- Phím tắt mở `Settings`, xem hay xoá log trong app, tính `Size` liên tục, hiệu ứng mở và đóng.
- Nút Refresh chỉ có tooltip, không có nhãn riêng cho trình đọc màn hình: có từ trước, không sửa ở đây.

## Rủi ro và câu hỏi mở

- Chưa thử với Narrator thật; vai trò và nhãn suy ra từ cây semantics và mã nguồn engine 3.50.1. ST-F16 không có ca này.
- Không tạo được thư mục lúc bấm `Open log folder`: cảnh báo còn đó tới lần ghi được kế tiếp. Ở `Info`, `Debug` thì tới ngay, nhờ dòng đổi state; ở `Warning`, `Error` là sự kiện kế tiếp của mức đó; ở `Off` là khi chọn mức khác.
- Dòng đổi state sau một lần ghi bị treo dùng thêm một trong ba lượt treo mà `LogFileWriter` cho phép. Không đổi giới hạn: đủ ba lượt thì ngừng thử tới khi có lượt trả về, như từ B53.
- Dòng đổi state có thể tự nuôi trong một cảnh: chính lần ghi của app làm lần ghi kế tiếp hỏng, rồi lần sau nữa lại được, ví dụ một chương trình khoá file ngay sau mỗi lần ghi. Mỗi lần đổi tình trạng khi đó sinh một dòng, tức một lần ghi nữa, tới khi hết cảnh đó; log cũ có thể bị đẩy ra khỏi 50 MB. `architect` chấp nhận (2026-12-29): chưa từng gặp, và chương trình chỉ đọc thì không chặn ghi (đo ở B10 với `local_store.json`; chưa đo riêng với file log). Đĩa hỏng hẳn hay treo thì vòng dừng như Luồng bước 9.
- `measureFiles()` chỉ trả số byte. Thư mục chỉ có file log rỗng thì bảng ghi `0.0 MB`, còn phần "Giao diện" ghi có file thì ít nhất `0.1 MB`. Chỉ gặp khi lần chạy trước tạo được file mà không ghi được gì, và lần này mở app ở `Off`; không đáng giữ thêm một kiểu dữ liệu.
- **Người dùng đã chọn, 2026-12-29**: (1) dời ba file: đồng ý; (2) dòng "Cubit đổi state" của F15 **có** gồm `SettingsCubit`, khác đề xuất của bản này; (3) Explorer không chạy được thì chỉ ghi một `WARNING`; (4) nới quy tắc giữa hai feature, chỉ cho `pages/`: đồng ý. Không còn câu nào chờ.
- **Kiến trúc: đạt** (`architect`, 2026-12-29), gồm cả Luồng bước 9 về dòng đổi state: thứ tự, vị trí và cách chống lặp đều đúng, trừ cảnh hiếm ở gạch đầu dòng trên. `fileStatusChanges` phải là broadcast stream bất đồng bộ, không `sync`. Bốn điểm phải sửa đã sửa: `folder_opener.dart` ở `core/platform/` với `windowsFolder` truyền từ DI; formatter ở `formatters/`; `SettingsCubit.version` giữ nguyên `appVersion`; danh sách tài liệu. Gợi ý `measureFiles()` trả `Future<int?>` cũng đã làm. Lý do ở ARCHITECTURE mục 7.
- Kết luận từng câu của `architect`: chạy `explorer.exe` bằng đường dẫn tuyệt đối, đạt (tên trần thì Windows chạy file trùng tên nằm cạnh app, đã thử); `core/ui/`, đạt; `price_screen.dart` dùng widget và Cubit của `settings/presentation`, đạt, chỉ `pages/` được làm vậy; Cubit nhận `AppLogger` và `FolderOpener`, đạt; `catch` chung ở chỗ gọi `FolderOpener`, đạt; `SettingsState` một lớp, đạt; `Stream` trong `core/logging`, đạt; `SettingsCubit` cấp ở `MyApp`, đạt; bảng console theo `hasConsole`, đạt. Không mâu thuẫn với B08, B55, B58; riêng quy tắc "chỉ qua `domain`" của B55 được nới cho màn hình.
