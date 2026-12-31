# Bài học — bitcoin_ticker

Những điều đã trả giá mới biết. Agent đọc file này trước khi thiết kế, viết code hoặc sửa bug. Mỗi mục: quy tắc, lý do, nguồn.

Quy tắc giữ file này:

- Chỉ ghi điều **không suy ra được** từ code, lint hay tài liệu khác, và đã thật sự xảy ra.
- Máy kiểm được thì thêm test hoặc lint, rồi ghi ở đây một dòng trỏ tới nó.
- Mục nào không còn đúng thì xoá. File dài quá 60 dòng thì gộp hoặc bỏ bớt.

Các mục dưới đây được rút từ lịch sử commit và báo cáo audit tính đến 2026-12-15; mục mới lấy nguồn từ debug log trong [bugs/](bugs/README.md), mục backlog hoặc review.

## API CoinGecko

- **Kết luận về API phải dựa trên response thật của đúng endpoint app gọi.** `supported_vs_currencies` không có `RON`, nhưng `/simple/price` vẫn trả giá cho `RON`; suy từ danh sách chính thức đã dẫn tới một phát hiện audit sai mức độ. *Nguồn: audit 4.3.*
- **Response 200 chưa chắc dùng được.** Loại tiền không hỗ trợ trả `200 {"bitcoin":{}}`; coin không tồn tại thì khoá của nó biến mất khỏi response. Phải kiểm từng khoá, không ép kiểu. *Nguồn: audit 4.2; test `throws a plain "unexpected response"…`.*
- **Một request cho mọi coin.** Mỗi coin một request thì dính 429 của gói miễn phí. *Nguồn: ARCHITECTURE mục 7.*

## Mạng sau proxy công ty

- **Không kiểm tra kết nối trước khi gọi.** `internet_connection_checker_plus` báo offline sai sau proxy. Nhận biết mất mạng từ chính lỗi của request. *Nguồn: ARCHITECTURE mục 7.*
- **Timeout dưới 30 giây sẽ báo sai.** Request đầu tiên qua proxy có thể mất hơn 10 giây. *Nguồn: ARCHITECTURE mục 7.*

## Dart và Flutter

- **`package:file` 7.0.1 nhận `exclusive` của `create` nhưng bỏ qua**, ở cả bản thật lẫn bản trong bộ nhớ: "chỉ tạo nếu chưa có" qua package này luôn thành công, hai cửa sổ ghi chung một file. Cần `exclusive` thì gọi `File` của `dart:io`. *Nguồn: mục B53.*
- **`toString()` của `FormatException` kèm tới 78 ký tự của nguồn đang đọc.** Ghi nó vào log là ghi luôn một đoạn file lưu hay phản hồi, gồm cả giá. `AppLogger` chỉ giữ câu lỗi và vị trí. *Nguồn: mục B54; test `does not write the source excerpt of a FormatException`.*
- **`response.body` của `http` ném khi body sai bảng mã hoặc `content-type` không đọc được.** Dùng nó trong lúc đang xử lý một lỗi thì lỗi đó bị thay bằng `FormatException`; giải mã `bodyBytes` với `allowMalformed` để dự phòng. *Nguồn: mục B54.*
- **Lỗi ném trong `testWidgets` không tới `PlatformDispatcher.instance.onError`**: khung test giữ lấy nó. Muốn kiểm handler thì gọi thẳng handler. *Nguồn: mục B53.*
- **Ép `as` lên JSON biến lỗi dữ liệu thành `TypeError`**, rồi rơi vào `catch` chung và ra UI dưới dạng `500 Error: type 'Null' is not a subtype…`. `strict-casts` không bắt được `as` viết tường minh, nên đây vẫn là việc của người viết và của test. *Nguồn: audit 4.2.*
- **Stack trace của bản release không có số cột**: khung là `file.dart:24`, bản debug và `flutter test` là `file.dart:24:47`. Đọc khung thì cột là phần tuỳ chọn; dạng release chỉ test được bằng chuỗi dựng sẵn. *Nguồn: mục B58; test trong `source_location_test.dart`.*
- **Ký hiệu tiền tệ không phân biệt được các loại tiền.** `NumberFormat.simpleCurrency` cho `$` với 7 loại tiền của app, `¥` cho CNY và JPY, `kr` cho NOK và SEK. Dùng mã ISO. *Nguồn: commit "Format prices with decimals and grouping"; test trong `price_formatter_test.dart`.*
- **`Expanded(ListView)` không đủ để chống tràn** khi cửa sổ thấp hơn phần cố định. Dùng `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)`. *Nguồn: commit "Make price screen scroll in small windows".*
- **`pumpAndSettle` hết giờ khi màn hình có `LinearProgressIndicator` chạy vô hạn.** Thanh tiến trình không bao giờ lặng, nên `pumpAndSettle` không dừng. Dùng `pump()`, có hiệu ứng thì thêm `pump(...)` đủ lâu cho nó chạy xong, như `currency_picker_flow_test.dart`. *Nguồn: review B17.*
- **`FocusNode.hasFocus` là `false` ở mọi nút khi cửa sổ không ở phía trước.** Muốn biết người dùng đang đứng ở đâu thì đọc `FocusScope.of(context).focusedChild`, vẫn nhớ đúng nút. *Nguồn: review B42, mục B43.*
- **Widget bị khoá thì bỏ focus của nó.** `InkWell` có `onTap: null` không giữ được focus, nên phím nghe từ đó (ví dụ Esc) chết theo. Đặt `Focus` bọc ngoài và cho `InkWell` `canRequestFocus: false`. *Nguồn: mục B43.*
- **Nút đang giữ focus bị khoá thì Flutter trả focus cho nút được focus trước nó**, nếu nút đó chưa bị khoá trong cùng lượt dựng; `focusedChild` khi đó khác `null` dù người dùng không chuyển đi đâu. Muốn trả focus sau đó thì tự `unfocus()` trước khi khoá, và test phải đi tới nút bằng Shift+Tab để có lịch sử focus. *Nguồn: review B43.* Khi `unfocus()` không làm gì (`hasFocus` là `false`, cửa sổ ở phía sau), focus của nút bị khoá rơi vào nút không bao giờ khoá: thêm nút như vậy vào màn hình thì test lại chỗ trả focus sau khi tải. *Nguồn thêm: mục B56.*
- **`package:flutter/material.dart` đã bị deprecated từ Flutter 3.47.** Dùng `package:material_ui/material_ui.dart`. Sau khi chạy `dart fix`, import mới nằm sai thứ tự và `directives_ordering` sẽ báo. *Nguồn: mục B03, B04.*
- **Thêm plugin phải xét cả cây phụ thuộc bắc cầu, không chỉ gói cài đặt cho Windows.** FFI plugin bắc cầu vẫn được build vào bản Windows: `shared_preferences` 2.5.6 kéo `jni` qua `shared_preferences_android` ≥ 2.5.0, và bản Release có thêm `dartjni.dll` chỉ khi máy build có JDK, nên zip phát hành phụ thuộc máy build. Sau `pub get`, kiểm `git status windows/` (CONVENTIONS mục 5). *Nguồn: mục B08.*
- **Hộp chữ không phải nét chữ.** Với `height: 1`, nét của `₿` (Segoe UI Bold) chạy tới 1,016 lần cỡ chữ, lòi khỏi đáy hộp; test đo `getRect` của chữ vẫn xanh trong khi người dùng thấy hình bị cụt. Đặt hay kiểm một glyph trang trí sát mép thì tính theo nét đo được (bảng ở UI_GUIDELINES), và xem ảnh thật. *Nguồn: mục B41, người dùng báo 2026-12-26.*
- **Engine Windows bỏ qua cờ `liveRegion`** (đọc mã nguồn engine 3.50.1): thứ cần trình đọc màn hình đọc ngay thì gọi `SemanticsService.sendAnnouncement`. *Nguồn: mục B42.*
- **Không đặt `ModalBarrier` trong lớp nổi của `OverlayPortal`.** Nó giấu semantics của mọi thứ phía sau, gồm cả `child` mà lớp nổi treo vào, nên cả lớp nổi rơi khỏi cây; Windows in `Failed to update ui::AXTree` và trình đọc màn hình kẹt ở cây cũ. Dùng `GestureDetector` trong suốt, và kiểm bằng cách đi từ gốc cây (`_reachableLabels` trong `price_screen_test.dart`): `getSemantics` của từng ô vẫn xanh. *Nguồn: [debug log](bugs/2026-12-26-panel-missing-from-screen-readers.md).*
- **`BoxShadow` của Flutter vẽ cả dưới hộp** (CSS `box-shadow` thì không), nên bóng của một tấm kính làm tối luôn phần phía sau nhìn qua kính. Tính màu kính thì tính cả bóng, hoặc đọc điểm ảnh. *Nguồn: mục B42.*
- **Ba bẫy bàn phím của một bảng.** Nhấn giữ Enter hay Space lặp lại cú bấm, nút vừa mở bảng và focus rơi vào ✕ thì lần lặp đóng ngay bảng: nuốt `KeyRepeatEvent` của hai phím này. Tab vòng từ cuối về đầu không tự cuộn tới control: `requestFocusCallback` gọi `Scrollable.ensureVisible` cho cả hai chiều. Đổi `FocusNode.skipTraversal` trong listener của `FocusNode` ném `ConcurrentModificationError`: đặt trong `build`. *Nguồn: mục B56.*
- **Cờ `button` trong semantics khiến Windows đọc một lựa chọn là nút bấm.** Ô chọn một trong nhiều dùng `InkWell` bọc `Semantics`, không dùng widget nút. *Nguồn: mục B56.*

## Công cụ

- **Trong Git Bash phải gõ `fvm.bat`.** Bash không tự tìm file `.bat`. `fvm.bat use <phiên bản>` treo khi chạy không tương tác; sửa `.fvmrc` bằng tay. *Nguồn: mục B01.*
- **Build lúc ổ đĩa là `d:`, lúc là `D:` thì lần build ngay sau khi đổi đỏ với `C1083`** ở `windows/flutter/ephemeral/cpp_client_wrapper/`. Flutter 3.50.1 so đường dẫn bằng chuỗi nên coi file của lần build trước là thừa và xoá, trong đó có file vừa chép vào `ephemeral` (đọc mã `flutter_tools`, thử có đối chứng trên bản sao). Lỗi của công cụ, không phải của app; chạy lại là hết. Git Bash giữ `d:` của nơi mở phiên, mọi lệnh `cd` đổi nó thành `D:`, nên lệnh build gõ tay bắt đầu bằng `cd` tới thư mục project. Lần đỏ ở audit 2026-12-26 được quan sát trực tiếp; hai lần đỏ trước đó chỉ khớp triệu chứng, không có log ghi chữ ổ đĩa. *Nguồn: audit 2026-12-26 (8.2).*
- **File lcov của báo cáo không chứa file chưa được test nào import**, nên tỉ lệ đọc thẳng từ nó cao hơn thật. `tool/check_coverage.dart` bỏ qua file vắng mặt nếu nó thuần khai báo (interface trừu tượng, hằng số `const`); file vắng mặt khác làm cổng đỏ, bất kể tỉ lệ. *Nguồn: audit 7.3, mục B06.*
- **Constructor chỉ được gọi dạng `const` cho số đo độ phủ dòng không ổn định.** Hằng `const` được tạo lúc biên dịch, nên dòng của constructor chỉ dùng ở `const GetCoinRatesParams.empty()` trong test lúc được ghi là có chạy, lúc không, tuỳ isolate test nào báo độ phủ trước; có khả năng do `flutter_tools` dùng chung một `coverableLineCache` cho mọi isolate test. Trước B22, `--concurrency=1` luôn ra 98,3%, chạy song song thường ra 100%. Không giữ trong `lib/` constructor chỉ để test gọi dạng `const`. Từ B34, `tool/check.sh` chạy unit + widget với `--concurrency=1`, nên số lặp lại được với cùng thứ tự file (`find … | sort`), nhưng không bảo đảm ra số thấp hơn: cùng `--concurrency=1`, đảo thứ tự hai file test thì dòng này vẫn có thể được tính là có chạy (10/58 và 11/58, xem audit 7.3). Lớp phòng thủ thật là không giữ constructor chỉ để test gọi dạng `const` (bài này) và mỗi nhánh lỗi một test (TESTING mục 6). *Nguồn: audit 7.3, mục B22, B34, B35.*
- **`dart format --set-exit-if-changed .` vừa báo lỗi vừa ghi lại file.** Sau khi cổng đỏ ở bước format, cây làm việc đã bị sửa; xem `git diff` trước khi chạy lại. *Nguồn: mục B06.*
- **Bộ lọc `if` của hook không đáng tin một mình.** Gặp lệnh phức tạp không phân tích được, Claude Code vẫn chạy hook; một hook chặn `git add .` đã chặn nhầm lệnh không có `git add`. Mỗi script trong `.claude/hooks/` tự kiểm lại nội dung lệnh (`lib.sh`). *Nguồn: lúc dựng hook, 2026-12-15.*
- **`.claude/settings.json` chỉ được nạp từ thư mục mở phiên**, không dò lên thư mục cha (agent và skill thì có). Mở phiên ở gốc repo thì hook và luật quyền của project không chạy. *Nguồn: tài liệu Claude Code, 2026-12-15.*
- **Số đếm trong tài liệu cũ đi sau code.** Audit ghi 3 cảnh báo deprecated, thực tế lúc sửa là 4 vì có file test thêm sau. Chạy lại lệnh, đừng tin con số đã ghi. *Nguồn: mục B02.*
- **`flutter test` hỏng khi đường dẫn file build từ 260 ký tự trở lên**, kể cả khi Windows và git đã bật đường dẫn dài: bộ biên dịch shader báo `Could not write file ... ink_sparkle.frag.spirv`. Worktree trong scratchpad dính lỗi này (265 ký tự); `pub get`, `dart format`, `flutter analyze` ở đó vẫn chạy. *Nguồn: mục B46.*
- **Hook `git commit` luôn chạy cổng trên cây chính**, kể cả khi lệnh gõ từ một worktree, vì nó `cd` về `CLAUDE_PROJECT_DIR`. Commit từ worktree là commit thứ chưa được kiểm. *Nguồn: mục B46.*
- **Hook `PreToolUse` hết giờ thì không chặn lệnh, trừ khi có `"onFailure": "block"`.** Cổng từng mất 6 phút 39 giây trong khi `timeout` là 300 giây, nên commit có thể đi qua khi cổng chưa xong. Giữ khoá này ở mọi hook và đặt `timeout` dài hơn hẳn cổng. *Nguồn: mục B12, 2026-12-31.*
- **Nhiều tiến trình `flutter test` chạy cùng lúc ngay sau khi `lib/` đổi thì đụng nhau ở `build/test_cache`**: `PathExistsException`, và một tiến trình treo. Đưa mọi file vào một lệnh `flutter test` thì không bị. *Nguồn: mục B49.*
