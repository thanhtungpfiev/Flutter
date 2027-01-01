# Kỹ thuật — <app_name>

Mọi điều quy trình cần biết về công nghệ nằm ở đây: lệnh, thư mục, file phải hỏi, quy tắc, đóng gói. Các agent và skill chỉ gọi bằng tên ("lệnh test một file", "thư mục mã nguồn"); giữ nguyên tên và số mục khi sửa.

## 1. Lệnh

Chạy trong thư mục app. `flutter` và `dart` gọi qua FVM. Trong Git Bash gõ `fvm.bat` thay cho `fvm` (bash không tự tìm file `.bat`); PowerShell và cmd gõ `fvm`.

| Tên | Lệnh |
| --- | --- |
| Cổng chất lượng | `bash tool/check.sh` |
| Chuẩn bị cây | `fvm flutter pub get` |
| Chạy app | `fvm flutter run -d windows` (chỉ Windows desktop) |
| Chạy toàn bộ test | `fvm flutter test` |
| Test một file | `fvm flutter test test/path/file_test.dart` (một bài: thêm `--plain-name "tên test"`) |
| Kiểm một file | `fvm dart format <file>` rồi `fvm dart analyze --fatal-infos <file>` |
| Test end-to-end | `cd <đường dẫn tuyệt đối của app> && fvm flutter test integration_test -d windows` (chỉ Windows desktop) |
| Xem thư viện lỗi thời | `fvm flutter pub outdated` |
| Đóng gói | `bash tool/release.sh <phiên bản>` (chỉ Windows desktop) |

## 2. Thư mục

| Tên | Chỗ |
| --- | --- |
| Thư mục mã nguồn | `lib/`, feature-first: `lib/features/<feature>/{domain,data,presentation}`, dùng chung ở `lib/core/` |
| Thư mục test | `test/`, gồm unit test, widget test và integration test |
| Thư mục unit test | `test/`, mirror `lib/`, trừ `test/integration/` |
| Thư mục integration test | `test/integration/` |
| File integration test khởi đầu | `test/integration/app_start_test.dart`, của `implementer`: báo cáo integration đỏ trước lượt ghép (tụt dưới ngưỡng hoặc có file chưa được test) thì thêm bài vào file khởi đầu; chưa có file đó thì tạo; không tạo file khác. `tester` không dùng tên này |
| Thư mục end-to-end | `integration_test/` |
| File dựng app | `lib/injection_container.dart` (`init()`) và `lib/main.dart` (hàm dựng widget gốc) |
| Code giao diện | `lib/features/*/presentation/`, `lib/core/ui/` |
| Hằng cỡ cửa sổ | `windows/runner/` (chỉ Windows desktop) |
| Thư mục không đọc | `build/`, `.dart_tool/`, `coverage/`, `dist/` |

Thư mục chưa có thì tạo khi mục backlog đầu tiên cần tới.

## 3. File phải hỏi

Hỏi người dùng trước khi sửa: `tool/check.sh`, `tool/check_coverage.dart`, `analysis_options.yaml` (cấu hình phân tích), và mọi thứ trong `windows/` (chỉ Windows desktop).

Khối `permissions` của `.claude/settings.json`, thay nguyên khối đang có (dòng `./windows/**` chỉ Windows desktop):

```json
  "permissions": {
    "deny": [
      "Read(./.dart_tool/**)",
      "Read(./coverage/**)"
    ],
    "ask": [
      "Edit(./windows/**)",
      "Edit(./tool/check.sh)",
      "Edit(./tool/check_coverage.dart)",
      "Edit(./analysis_options.yaml)"
    ]
  },
```

## 4. Quy tắc kỹ thuật bắt buộc

- **Hướng phụ thuộc**: `presentation → domain ← data`. `domain` không import `flutter`, `http`, package lưu trữ, `data`, `presentation`.
- **DI**: `sl()` chỉ gọi trong `injection_container.dart` và `main.dart`; mọi class khác nhận dependency qua constructor.
- **Lỗi**: data source ném exception, repository đổi sang `Failure`, UI chỉ hiện `Failure.message`. Không đưa `e.toString()` hay status code ra UI.
- **Dữ liệu ngoài** (API, file, dữ liệu đã lưu): kiểm tra kiểu tường minh, không ép `as` trực tiếp.
- **Import**: `package:<app_name>/...` trong `lib/`.
- **Feature-first**: code `domain` và `data` chỉ nằm trong `lib/features/<feature>/domain/` và `.../data/`. Thư mục tên `domain` hoặc `data` trong `lib/` mà nằm ngoài `lib/features/<feature>/{domain,data,presentation}/` (chia theo layer, gom nhóm feature, `core/`) làm cổng đỏ, vì độ phủ không đo tới.

Chi tiết từng lớp: [CONVENTIONS.md](CONVENTIONS.md).

## 5. Khi nào cần `architect`, và chọn thư viện

Gọi `architect` khi thay đổi làm một trong các việc:

- thêm thư viện, hoặc nâng major của một dependency, hoặc thay thư viện;
- nâng Flutter hay Dart SDK;
- thêm feature mới, thêm thư mục con mới trong một lớp;
- sửa `lib/core/`;
- đổi cách xử lý lỗi, DI, state hay lưu trữ;
- lần đầu đưa vào một loại hạ tầng (lưu trữ cục bộ, log, mã native, gọi mạng).

Điều kiện chọn thư viện:

- Tra tài liệu hiện hành của đúng phiên bản, không dựa vào trí nhớ.
- SDK hoặc thư viện đã có không làm được việc đó.
- Còn được bảo trì, giấy phép dùng được.
- Hỗ trợ mọi nền tảng phát hành của app.
- Xét cả cây phụ thuộc bắc cầu (`fvm flutter pub deps`). Sau `fvm flutter pub get`, `git status windows/` phải sạch; `windows/flutter/generated_plugins.cmake` đổi nghĩa là có mã native sắp vào bản phát hành, là quyết định kiến trúc (chỉ Windows desktop).

## 6. Điều `reviewer` và `tester` phải soát

- **Bất đồng bộ**: sau mỗi `await` trong Cubit, kiểm `isClosed` và kết quả còn ứng với lựa chọn hiện tại không rồi mới `emit`. Không có request thứ hai khi một request đang chạy, trừ khi yêu cầu đòi; kết quả về muộn không đè kết quả mới.
- **`emit` sau khi đóng**: không có đường nào `emit` sau `close()`.
- **Timer, subscription**: huỷ trong `close()`, không được tạo lại sau đó.
- **Dựng app trong test**: gọi đúng `init()` của file dựng app rồi chỉ thay biên ngoài (`http.Client`, đĩa, đồng hồ, tiến trình ngoài); `sl.reset()` trong `tearDown`; bản thay phải đăng ký trước lần dùng đầu.
- **Dọn**: `testWidgets` gỡ cây widget thì Cubit được đóng; bài đo thời gian dùng thời gian giả (`tester.pump(duration)`), không chờ thật. Cubit dựng tay thì tự `close` trước khi hết thân.
- **Không** mạng thật, đĩa thật, thời gian thật trong unit, widget và integration test.

## 7. Đóng gói

| Thứ | Giá trị |
| --- | --- |
| File khai phiên bản | `pubspec.yaml`, dòng `version:` |
| File khai dependency | `pubspec.yaml` |
| File khoá dependency | `pubspec.lock` |
| File ghim SDK | `.fvmrc` (ràng buộc `environment.sdk` trong `pubspec.yaml` phải khớp) |
| Cách tăng phiên bản | `version: <phiên bản>+<số build tăng 1>` |
| Gói phát hành | `dist/<app_name>-<phiên bản>-windows.zip` (chỉ Windows desktop) |
| Nội dung gói | Toàn bộ `build/windows/x64/runner/Release/` (`<app_name>.exe`, `flutter_windows.dll`, `data/`, các `.dll` của plugin), cùng `USER_MANUAL.md` và `RELEASE_NOTES.md` ở gốc gói (chỉ Windows desktop) |

- `.gitignore` phải có: `/coverage/`, `/dist/`, `.fvm/`.
- Build đỏ với `C1083` là lỗi của công cụ (mục 8): chạy lại đúng một lần (chỉ Windows desktop).

## 8. Bẫy đã biết

Bài về ngôn ngữ và công cụ không phụ thuộc app này; bài của riêng app ở [LESSONS.md](LESSONS.md).

- **Trong Git Bash phải gõ `fvm.bat`.** `fvm.bat use <phiên bản>` treo khi chạy không tương tác; sửa `.fvmrc` bằng tay.
- **Đổi chữ ổ đĩa giữa hai lần build (`d:` thành `D:`) làm lần build ngay sau đỏ với `C1083`** ở `windows/flutter/ephemeral/` (chỉ Windows desktop). Git Bash giữ chữ ổ đĩa của nơi mở phiên, còn `cd` đổi nó, nên lệnh build và end-to-end bắt đầu bằng `cd` tới thư mục app. Chạy lại là hết.
- **`flutter test` hỏng khi đường dẫn file build từ 260 ký tự trở lên** (`Could not write file ... .spirv`), kể cả khi Windows và git đã bật đường dẫn dài (chỉ Windows desktop). Worktree ở đường dẫn sâu dính lỗi này; `pub get`, format, analyze ở đó vẫn chạy.
- **`dart format --set-exit-if-changed .` vừa báo lỗi vừa ghi lại file.** Cổng đỏ ở bước format thì cây đã bị sửa; xem `git diff` trước khi chạy lại.
- **Nhiều tiến trình `flutter test` chạy cùng lúc ngay sau khi `lib/` đổi thì đụng nhau ở `build/test_cache`** (`PathExistsException`, một tiến trình treo). Đưa mọi file vào một lệnh `flutter test`.
- **lcov không chứa file chưa test nào import**, nên tỉ lệ đọc thẳng từ nó cao hơn thật. `tool/check_coverage.dart` xử lý: file vắng mặt mà không thuần khai báo làm cổng đỏ.
- **Constructor chỉ được gọi dạng `const` cho số đo độ phủ không ổn định.** Không giữ trong `lib/` constructor chỉ để test gọi dạng `const`. Cổng chạy unit + widget tuần tự nên số lặp lại được, nhưng không bảo đảm ra số thấp.
- **`pumpAndSettle` hết giờ khi màn hình có `LinearProgressIndicator` hay hiệu ứng lặp vô hạn.** Dùng `pump()`, cần thì thêm `pump(...)` đủ lâu.
- **Thêm plugin phải xét cả cây phụ thuộc bắc cầu.** FFI plugin bắc cầu (ví dụ `jni` đi theo gói Android của plugin federated) vẫn được build vào bản Windows, làm gói phát hành phụ thuộc máy build (chỉ Windows desktop).
- **`package:flutter/material.dart` bị deprecated từ Flutter 3.47**, thay bằng `package:material_ui/material_ui.dart`. Sau `dart fix`, import mới nằm sai thứ tự và `directives_ordering` sẽ báo.
- **Ép `as` lên JSON biến lỗi dữ liệu thành `TypeError`**, rồi rơi vào `catch` chung. `strict-casts` không bắt được `as` viết tường minh.
