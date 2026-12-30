# Kiểm thử — bitcoin_ticker

Mô tả các tầng test, mỗi tầng kiểm cái gì và thay thế cái gì, và quy tắc viết test. Bảng liệt kê test hiện có nằm ở [ARCHITECTURE.md](ARCHITECTURE.md) mục 9.

## 1. Các tầng

| Tầng | Vị trí | Thứ thật | Thứ bị thay | Chạy khi nào |
| --- | --- | --- | --- | --- |
| Unit | `test/features/**`, mirror `lib/` | Một class | Mọi dependency của nó | Mỗi commit (`tool/check.sh`) |
| Widget | `test/features/**/presentation/{pages,widgets}` | Một widget | Cubit (`MockCubit`) | Mỗi commit |
| Integration | `test/integration/` | Màn hình + Cubit + use case + repository + data source | Chỉ biên ngoài: `http.Client`, kho lưu trữ, đồng hồ, `FolderOpener` | Mỗi commit |
| End-to-end | `integration_test/` | Cả app trên Windows, API thật | Không gì cả | Trước mỗi bản phát hành (`/release`) |
| Sanity | [MANUAL_TEST.md](MANUAL_TEST.md): vài ca được gợi ý | Bản chạy từ mã nguồn, người dùng thao tác | Không gì cả | Sau mỗi mục backlog hoặc bug có thay đổi người dùng thấy được |
| Smoke | [MANUAL_TEST.md](MANUAL_TEST.md): toàn bộ ca; kết quả ở [test-runs/](test-runs/README.md) | Bản release, người dùng thao tác | Không gì cả | Trước mỗi bản phát hành |

Số lượng giảm dần từ trên xuống: nhiều unit test, vài integration test cho các luồng chính, một hai bài end-to-end.

## 2. Unit test

Mỗi lớp kiểm đúng trách nhiệm của nó:

| Lớp | Kiểm | Thay bằng |
| --- | --- | --- |
| Data source (remote) | URL và tham số gửi đi; đổi response thành model; mỗi kiểu response hỏng và mỗi kiểu lỗi mạng ném đúng exception | `MockClient` của `package:http/testing.dart` |
| Data source (local) | Ghi rồi đọc lại; dữ liệu sai kiểu được coi là không có; đọc lỗi ném đúng exception | `LocalStore` thật trên `MemoryFileSystem(style: FileSystemStyle.windows)` của `package:file` |
| `LocalStore` (`test/core/storage/`) | Đọc, ghi, giữ khoá khác; dữ liệu hỏng, đọc lỗi, ghi lỗi ném đúng exception và ghi đúng dòng log; hàng đợi | `MemoryFileSystem` như trên; cộng bài trên đĩa thật trong thư mục tạm, viết bằng `test()` (không `testWidgets`: IO thật không hoàn thành trong đó) |
| Model | `fromJson` / `toJson`, kể cả số nguyên và số thực | — |
| Mapper | `toEntity()` mang đủ mọi trường | — |
| Repository | Model thành entity; mỗi exception thành đúng `Failure`; phối hợp remote và local | `mocktail` cho data source |
| Use case | Chuyển đúng tham số cho repository | `mocktail` cho repository |
| Cubit | Chuỗi state phát ra; bỏ kết quả lỗi thời; không `emit` sau khi đóng | `mocktail` cho use case, `bloc_test`, `FakeAppLogger` của `test/helpers/fake_app_logger.dart` |
| Formatter | Hàm thuần: đầu vào → chuỗi | — |
| Chỗ ghi log qua hàm chỉ ghi hộ (`forCaller`) | Vị trí trong dòng log trỏ vào hàm làm việc; số dòng đối chiếu bằng `lineOf` của `test/helpers/log_disk.dart`, không ghi cứng | `AppLogger` thật với `console`, không phải `FakeAppLogger` |

Test mới cho một nhánh lỗi phải kiểm cả **message** người dùng sẽ thấy, không chỉ kiểu exception.

## 3. Widget test

- Bọc widget trong `MaterialApp` và `BlocProvider.value` với `MockCubit`; đặt state bằng `when(() => cubit.state)`.
- `MaterialApp` dùng theme của app, `theme: appTheme(Brightness.dark)` hoặc `light` (`core/ui/app_theme.dart`), gọi trong thân test: widget lấy màu qua `AppColors.of(context)`, theme không có nó thì ném lỗi. Bài dựng cả app chọn bản Sáng hay Tối bằng `setWindowsTheme(tester, …)` của `test/helpers/windows_theme.dart` (lựa chọn mặc định là `System`), hoặc bằng `startTheme` của `MyApp`. Khung test để Windows ở chế độ sáng, nên bài nào cần bản Tối phải gọi hàm này. Đổi theme của một `MaterialApp` dựng trần trong widget test thì màu chuyển dần trong 200 ms: `pump` đủ lâu, hoặc gỡ cây (`pumpWidget(const SizedBox())`) rồi dựng lại; `MyApp` thì đổi ngay trong một khung hình.
- Đọc điểm ảnh có bóng kính thì đặt `debugDisableShadows = false` trước lần `pump` đầu và trả về `true` trong `finally` của chính thân test. Để mặc định thì khung test vẽ bóng thành mảng đặc, đậm hơn app thật.
- Kiểm thứ người dùng thấy và làm được: chữ hiển thị, nút bật hay tắt, bấm thì gọi đúng hàm của Cubit.
- Tìm widget bằng chữ, tooltip hoặc kiểu. Chỉ thêm `Key` khi không còn cách nào khác.
- Múi giờ: nhãn giờ (F12) viết theo múi giờ của máy. Widget test truyền `gmtOffsetAt` cố định vào `PriceScreen`, để chuỗi mong đợi đúng trên mọi máy; chỉ bài kiểm giá trị mặc định mới dùng múi giờ của máy.
- Giá trên thẻ nằm trong `FittedBox`, nên `RenderParagraph.size` luôn đủ rộng và không chứng minh gì. Muốn biết giá có bị thu nhỏ không thì so `tester.getRect(chữ).width` với `RenderParagraph.size.width` (bằng nhau là không bị thu), và `getRect` nằm trong thẻ.
- Đổi loại tiền bằng `pickCurrency(tester, mã)` của `test/helpers/currency_panel.dart`; cùng file có `currencyButton` (nút trên thanh đáy) và `currencyTile(mã)` (ô trong bảng). Bảng nằm trong overlay, nên tìm ô qua `CurrencyPanel` chứ đừng qua `BottomBar`.
- Giả lập rời rồi quay lại cửa sổ: gọi cả `tester.binding.handleViewFocusChanged(ViewFocusEvent(...))` và `handleAppLifecycleStateChanged(inactive / resumed)`, vì engine Windows gửi cả hai.
- Tìm một thẻ giá bằng `priceCard(coin, giá, loại tiền)` của `test/helpers/price_card.dart`. Đừng lồng nhiều `find.ancestor`: cả bộ test chậm đi nhiều lần.
- `StreamController` không có ai nghe thì đừng `addTearDown(close)`: future của `close` không bao giờ xong và bài treo tới timeout.
- Nhãn giờ có hai dạng: một dòng, và hai dòng (`\n` sau dấu phẩy) khi bố cục là Nhỏ hoặc xếp dọc (cửa sổ hẹp hơn 230 + 310 × cỡ chữ Windows, tức 540 px ở 100%). `find.text` với dạng một dòng không khớp dạng hai dòng: đổi `\n` thành dấu cách rồi mới so, hoặc tìm bằng regex có `,\s` giữa ngày và giờ. Cửa sổ test mặc định rộng 800 nên nhãn một dòng.
- Bố cục: kiểm ở các kích thước cửa sổ trong ARCHITECTURE.md mục 9 và khẳng định không có lỗi tràn.
- Bố cục phụ thuộc bề rộng chữ thật (các nhóm `F11 minimum window size`, `F13 colours`, `F14 light colours`, `F14 light theme`, `F13 layout`, `F13 bottom bar` và `F13 currency panel` trong `price_screen_test.dart`, `currency_panel_test.dart`, `settings_panel_test.dart`, `test/integration/min_window_size_flow_test.dart`, `test/integration/currency_panel_flow_test.dart`, `test/integration/dracula_ui_flow_test.dart`, `test/integration/glass_bottom_bar_flow_test.dart`, `test/integration/settings_panel_flow_test.dart`, `test/integration/dim_behind_panels_flow_test.dart`, `test/integration/light_theme_screen_flow_test.dart`, `test/integration/light_theme_look_flow_test.dart`, `test/integration/light_theme_panels_flow_test.dart` và nhóm `F12 label at the minimum window size` trong `test/integration/price_time_label_flow_test.dart`) thì đo bằng Segoe UI của máy:
  - Trong `setUpAll`, gọi `loadSegoeUi()` của `test/helpers/segoe_ui.dart`: nạp `segoeui.ttf`, `seguisb.ttf` (đậm 600) và `segoeuib.ttf` (đậm 700) từ `%WINDIR%\Fonts` vào cùng họ `Segoe UI`. Thiếu file đậm thì chuỗi giá hẹp hơn thật khoảng 13 px và bài ngưỡng xanh giả.
  - Mỗi test chạy với `variant: TargetPlatformVariant.only(TargetPlatform.windows)` để theme chọn Segoe UI.
  - Thiếu file thì `fail` với message nêu đường dẫn, không `skip`. Vì vậy cổng chỉ chạy được trên Windows (lý do ở ARCHITECTURE.md mục 7).
  - Không chép file font vào repo: giấy phép của Microsoft không cho phân phối lại.
  - Font đã nạp có hiệu lực cho cả file test. Test không chạy với nền Windows vẫn dùng font test mặc định, mỗi ký tự rộng 1 em. Các widget test khác giữ font mặc định đó.

## 4. Integration test (trong `flutter test`)

Mục đích: bắt lỗi ở chỗ nối giữa các lớp mà unit test không thấy (đăng ký DI sai, state không tới được màn hình, message lỗi bị đổi dọc đường).

- Dựng app bằng đúng `init()` của `injection_container.dart`, rồi ghi đè các biên ngoài bằng bản giả (`MockClient`, kho lưu trữ trong bộ nhớ), rồi `pumpWidget(await createApp())`. Gọi `sl.reset()` trong `tearDown`.
- Kho lưu trữ trong bộ nhớ là `MemoryFileSystem(style: FileSystemStyle.windows)`, đăng ký thay `FileSystem` của `init()`. Mọi test dựng bằng `init()` phải thay nó: quên thì `createApp()` đọc đĩa thật, IO thật không hoàn thành trong `testWidgets`, và bài treo tới timeout. "Mở lại app": giữ cùng một `MemoryFileSystem`, `sl.reset()`, `init()`, thay lại các biên ngoài, rồi `pumpWidget(await createApp())`.
- `createApp()` cũng ghi log (F15), nên đĩa giả của bài có thêm thư mục `%LOCALAPPDATA%\bitcoin_ticker\logs`. Cần đĩa lỗi hay treo thì bọc nó bằng `FaultyFileSystem` của `test/helpers/faulty_file_system.dart`; setup của unit test log ở `test/helpers/log_disk.dart`. Bài giả đĩa treo phải `pump` quá hạn 30 giây của một lượt ghi trước khi hết thân, nếu không khung test báo còn timer. Lỗi ném trong `testWidgets` không tới `PlatformDispatcher.onError` (LESSONS.md): bài test gọi thẳng handler, và trả hai handler toàn cục về giá trị cũ ngay trong thân test.
- App tự tải lại giá mỗi 60 giây (F8): `pump` tổng cộng từ 60 giây trở lên kể từ lần tải cuối là có thêm một request. Bài không kiểm việc đó thì chờ ngắn hơn. Không cần tự dọn timer: `testWidgets` gỡ cây widget là Cubit đóng.
- `init()` không in gì ra console. Bài kiểm console (F16) truyền hàm thu dòng: `init(console: lines.add)`. Chuỗi thu được có mã màu ANSI theo mức (F17), còn mỗi dòng log, trong file lẫn console, có vị trí `[<file>:<dòng> <hàm>]` sau mức: bài không kiểm hai thứ đó thì bỏ bằng `withoutColor`, `withoutLocation` của `test/helpers/log_disk.dart`. `AppLogger` chỉ phát sự kiện sau `start()`: bài dựng riêng nó phải gọi `start()`.
- Thanh tiêu đề (F14): gọi `recordTitleBar(tester)` của `test/helpers/title_bar.dart` trước `pumpWidget`; nó trả tham số của các tin `setDark` app gửi cho cửa sổ (`true` là tối), `refuses: true` thì cửa sổ từ chối. Màu thật của thanh chỉ kiểm được bằng tay.
- `FolderOpener` của `init()` chạy File Explorer thật. Bài nào bấm `Open log folder` phải gỡ đăng ký và thay bằng hàm giả. Thao tác trên hai bảng của F16 (bánh răng, chọn mức, `Ctrl + Shift + L`, đi bằng Tab) dùng helper của `test/helpers/settings_panel.dart`.
- Đồng hồ là đăng ký `Clock` của `init()`. Bài kiểm giờ trên nhãn thì gỡ đăng ký và thay bằng hàm trả giờ cố định, như `http.Client`.
- Không dựng `LocalStore` (kể cả gián tiếp qua `sl` lấy data source, repository, use case, Cubit) trong `setUp` rồi dùng trong `testWidgets`: hàng đợi của nó ra đời ngoài vùng FakeAsync, lượt đầu không bao giờ chạy và bài treo tới timeout.
- Mỗi luồng chính một bài, viết theo hành động của người dùng: mở app thấy giá → đổi loại tiền → bấm Refresh thì thấy giá mới → API lỗi thì thấy message và Retry → Retry thành công thì thấy giá.
- Không gọi mạng thật, không đọc ghi đĩa thật, không chờ thời gian thật.
- Đổi cách viết giờ thì chạy cả bộ test thêm hai lần với múi giờ khác, không đưa vào cổng: `TZ=IST-5:30 fvm.bat flutter test` và `TZ=NST3:30 fvm.bat flutter test`. Dart trên Windows theo biến này. Tên đúng ba chữ cái, dấu ngược với GMT; sai dạng thì thành GMT+0 mà không báo.
- Với tính năng mới, tầng này do agent `tester` viết, không phải người cài đặt: đi từ tiêu chí chấp nhận trong REQUIREMENTS, không đọc unit test, và chỉ biết mục "Điểm chạm cho test" của bản thiết kế. Nó viết khi code chưa có và chạy lần đầu sau khi ghép ([WORKFLOW.md](WORKFLOW.md) mục 3.5). Mỗi tiêu chí chấp nhận có ít nhất một bài; tên nhóm mang mã yêu cầu (`group('F7 cached prices', ...)`).

## 5. End-to-end (`integration_test/`)

- Chạy app thật trên Windows với API CoinGecko thật. Trong Git Bash: `cd <đường dẫn tuyệt đối của project> && fvm.bat flutter test integration_test -d windows`; giữ `cd` ở đầu để tránh lỗi `C1083` (LESSONS.md, mục Công cụ). Mỗi lần chạy build lại bản Debug, mất khoảng 20–40 giây khi đã có cache build.
- Bài hiện có: `integration_test/app_test.dart` gọi `main()` thật, pump từng 250 ms tới tối đa 45 giây (dài hơn timeout 30 giây của data source) cho tới khi trong thẻ BTC có một chữ là số và một chữ là mã loại tiền **và** nhãn giờ (F12), đổi `\n` thành dấu cách, bằng `formatPricesFrom` của một giây nằm giữa lúc bài bắt đầu và hiện tại, với mã bất kỳ trong `currenciesList`: máy chạy bài có thể đã lưu loại tiền khác (F6), và bài này dùng chung file lưu với app thật. Giá đã lưu của máy (F7) hiện ngay cả khi API hỏng, nên chỉ có giá thì chưa đủ; giờ của nó cũ hơn lúc bài bắt đầu nên không được tính. App hiện thông báo lỗi (`ErrorNotice`) thì bài đỏ ngay với message đó, ví dụ `CoinGecko call failed after 3 s; the app shows: "No internet connection"`. Bài cũng kiểm file log thật (F15): trong `%LOCALAPPDATA%\bitcoin_ticker\logs`, file mới nhất là của lần chạy này, đọc được khi app đang chạy, và dòng đầu là `App <appVersion> started`. Máy chạy bài đã lưu mức log `Off` (F16) thì không có file nào để kiểm: bài đỏ ngay và nói rõ lý do.
- Sau khi thấy giá, bài mở bảng chọn, chọn một mã khác mã đang dùng, đợi giá và nhãn mới theo mã đó, rồi chọn lại mã ban đầu và đợi xong, vì file lưu là của app thật. Mỗi lần đợi có hạn 45 giây riêng. Trước mỗi lần chọn, bài chờ qua giây hiện tại để nhãn của lần tải trước không được tính.
- `app.main()` gọi `init()`, đăng ký mọi thứ vào `sl`. File có `tearDown(() => sl.reset())`; thiếu nó thì bài thứ hai gọi `app.main()` đỏ với `Type Client is already registered inside GetIt`. Thêm bài mới vào `integration_test/app_test.dart` thì giữ `tearDown` này; tạo file mới thì thêm `tearDown` tương tự.
- Chỉ kiểm điều mà các tầng dưới không thể: app khởi động được, gọi được API qua mạng thật, hiện được giá là một con số.
- Không khẳng định giá trị cụ thể của giá. Dùng thời gian chờ dài (request đầu qua proxy có thể hơn 10 giây).
- Bài này có thể đỏ vì mạng hoặc vì CoinGecko giới hạn lượt gọi. Khi đỏ: chạy lại một lần sau một phút trước khi coi là lỗi của app.
- Không nằm trong `tool/check.sh`.

## 6. Quy tắc viết test

- **Đỏ trước.** Viết test, chạy, thấy nó hỏng vì đúng lý do, rồi mới viết code. Test viết sau cho code đã có thì phải làm hỏng code tạm thời để thấy test đỏ.
- **Tên test là một câu tiếng Anh mô tả hành vi**, đọc lên như yêu cầu: `drops the result when another currency was selected meanwhile`. Không đặt tên theo hàm (`test fetchRates`).
- **Một hành vi một test.** Nhiều tình huống cùng dạng thì dùng bảng dữ liệu và vòng lặp trong `group`.
- **Kiểm hành vi, không kiểm cài đặt.** Không khẳng định thứ tự gọi nội bộ hay tên hàm private; đổi cách cài đặt mà hành vi giữ nguyên thì test không được đỏ.
- **Mỗi nhánh lỗi có test riêng; độ phủ không thay được việc này.** Mỗi `catch` và mỗi nhánh báo lỗi phải có một test chạy đúng nhánh đó và khẳng định kết quả của nó. Các điểm mù của độ phủ dòng xem mục 7.
- **Không phụ thuộc thời gian thật.** Timer, timeout, "bây giờ" đều tiêm từ ngoài vào; trong test dùng thời gian giả hoặc giá trị cố định. Thời gian giả là của `testWidgets` (`tester.pump(duration)`), kể cả cho bài không dựng widget, như nhóm F8 của Cubit; test đó tự `close` Cubit trước khi hết thân. Không dùng `Future.delayed` để chờ.
- **Fixture giống response thật.** File trong `test/fixtures/` có cấu trúc lấy từ đúng endpoint app gọi. Khi kết luận về hành vi API thì gọi thử API thật, không suy ra từ tài liệu.
- **Dữ liệu lệch nhau có chủ ý.** Dùng giá trị khác nhau cho các trường cùng kiểu (`crypto: 'ETH', currency: 'EUR'`) để nhầm trường là test đỏ.
- **Sửa bug thì thêm test tái hiện bug đó** và ghi mã debug log vào tên nhóm hoặc comment khi lý do không tự rõ.
- Tên class giả: `Mock<Tên>` (mocktail), `Fake<Tên>` (cài đặt tay trong bộ nhớ).

## 7. Độ phủ

- Độ phủ dòng của `lib/features/*/domain` và `lib/features/*/data` được đo thành hai báo cáo riêng; cả hai đều chặn cổng:

  | Báo cáo | Test được chạy | File lcov | Ngưỡng |
  | --- | --- | --- | --- |
  | `unit + widget` | mọi `*_test.dart` trong `test/` trừ `test/integration/` | `coverage/unit_widget.lcov.info` | 90% |
  | `integration` | `test/integration/` | `coverage/integration.lcov.info` | 70% |

- Tách hai báo cáo để integration test không che việc thiếu unit test. Ví dụ đã thử ở B21: xoá unit test `turns ServerException into ServerFailure` (ca 429 của repository) thì `unit + widget` giảm từ 100% xuống 96,6%, dù bài 429 của integration vẫn chạy qua dòng đó. Độ phủ dòng không phân biệt được hai nhánh của biểu thức `? :` chọn message trong data source: hai nhánh chỉ là hằng chuỗi nên lcov không có điểm đo cho chúng, còn dòng điều kiện `response.statusCode == 429` được đo và cả ca 429 lẫn ca 503 đều chạy qua dòng đó. Vì vậy vẫn cần test cho từng nhánh. Ngưỡng integration thấp hơn vì nhánh lỗi chi tiết thuộc về unit test; lúc chốt (B21) số đo là 75,9% (44/58 dòng).
- **Điểm mù của độ phủ dòng.** Con số không đổi khi thiếu test cho ba loại dòng sau, nên không dùng nó để suy ra một nhánh đã được kiểm:
  - Nhánh `catch` chỉ gồm `throw const ...`: lcov không có điểm đo cho dòng đó. Audit 2026-12-23 (7.3) đã thử bỏ cả hai test `throws NetworkException when the request cannot be sent` và `throws NetworkException when the request times out` của data source (lúc đó chưa có test `throws NetworkException on a bare SocketException`), file đó vẫn 30/30 dòng.
  - Nhánh `? :` chỉ có hằng, như ví dụ 429/503 ở trên.
  - Constructor chỉ được gọi dạng `const`: ở phép thử B34 (constructor trong `get_coin_rates.dart`, gọi dạng `const` từ test cubit, xếp sau test use case), cổng tuần tự ra 98,3% cả 3 lần. Nếu file test gọi dạng `const` xếp trước thì dòng đó có thể được tính là có chạy; chạy song song thì lúc có lúc không (LESSONS.md mục Công cụ). Vì vậy số đo không cho biết constructor đó có được kiểm hay không.

  Reviewer đòi test cho từng nhánh lỗi theo quy tắc ở mục 6, không đọc từ con số độ phủ.
- `tool/check.sh` chạy test unit + widget tuần tự (`--concurrency=1`). Chạy song song, một dòng chỉ được gọi qua constructor dạng `const` lúc được tính là có chạy, lúc không, tuỳ isolate nào báo độ phủ trước, nên số có thể ra 100% khi thật ra thấp hơn (LESSONS.md, mục Công cụ). Đã thử ở B34: thêm tạm một constructor như vậy, cổng cũ ra 100%, cổng tuần tự ra 98,3% ở cả 3 lần chạy. Integration vẫn chạy song song.
- `tool/check.sh` in mỗi báo cáo một dòng có nhãn, ví dụ `Line coverage, unit + widget (domain + data): ...` và `Line coverage, integration (domain + data): ...`. Số nào thuộc tầng nào thì đọc ở nhãn, không đoán theo thứ tự.
- File trong hai thư mục đó không xuất hiện trong file lcov của báo cáo (không test nào của tầng đó import) được bỏ qua nếu thuần khai báo (interface trừu tượng, hằng số `const`); file vắng mặt khác làm cổng đỏ, bất kể tỉ lệ. Quy tắc nhận diện ghi ở đầu `tool/check_coverage.dart`.
- Độ phủ là sàn, không phải mục tiêu. Một dòng được chạy qua mà không có `expect` nào phụ thuộc vào nó thì chưa được kiểm.
- `presentation` không có ngưỡng số; thay vào đó mỗi state và mỗi thao tác của người dùng phải có một widget test.

## 8. Lệnh

Trong Git Bash thay `fvm` bằng `fvm.bat`.

```bash
bash tool/check.sh                                   # toàn bộ cổng, gồm hai báo cáo độ phủ
# đo lại riêng báo cáo unit + widget: mọi test trừ test/integration/, chạy tuần tự (cùng lệnh cổng dùng)
fvm flutter test --concurrency=1 --coverage --coverage-path coverage/unit_widget.lcov.info $(find test -name '*_test.dart' -not -path 'test/integration/*' | sort)
fvm dart run tool/check_coverage.dart coverage/unit_widget.lcov.info 'unit + widget' 90
# đo lại riêng báo cáo integration
fvm flutter test --coverage --coverage-path coverage/integration.lcov.info test/integration
fvm dart run tool/check_coverage.dart coverage/integration.lcov.info integration 70
# đường dẫn lcov: tuyệt đối hoặc tính từ gốc project; ngưỡng: số từ 0 tới 100, sai thì mã thoát 64
fvm flutter test test/path/file_test.dart            # một file
fvm flutter test --plain-name "tên test"             # một test
cd <đường dẫn tuyệt đối của project> && fvm flutter test integration_test -d windows  # end-to-end
```
