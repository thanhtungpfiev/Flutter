# Audit report — bitcoin_ticker

Audit theo [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md), ngày 2026-12-30, trước khi phát hành **1.4.0** (so với tag `bitcoin_ticker-v1.3.0`: F14 giao diện Sáng, Tối và thanh tiêu đề; F15 file log; F16 bảng `Settings` và mức log; F17 vị trí trong mã nguồn, màu console; F18 nền tối sau bảng; B57 phản hồi không giải mã được). Lần audit trước: 2026-12-26, trước 1.3.0; kết quả lần đó nằm trong lịch sử git.

## Tổng kết

**Kết luận: SẴN SÀNG PHÁT HÀNH 1.4.0.** Không có High hay Medium.

- **High (0)**, **Medium (0)**.
- **Low (3)**: 2.1, 7.1, 9.1. Gom thành mục **B62** trong BACKLOG; không mục nào phải làm trước smoke test.
- **Won't fix (2)**: 1.3, 4.3; lý do vẫn đúng.
- **B59** (hai phát hiện Low của F16) người dùng đã chốt làm sau 1.4.0, nên không báo lại ở đây.
- Các "Quyết định có chủ đích" đều còn đúng. LESSONS không có bài học nào hết đúng; chỉ câu giới thiệu ở đầu file đã cũ, xem 9.1 (b).
- Bốn phát hiện Low của lần trước (3.7, 7.1, 8.2, 9.1) đã đóng ở B47. Đã kiểm lại 7.1: mũi tên trên nút loại tiền không đổi thì nay có test đỏ.

Thứ tự sửa đề xuất: 7.1 (test), 9.1 (câu chữ), 2.1 (ghi quy tắc; việc tách làm khi có mục kế tiếp sửa file đó).

## Môi trường & kết quả lệnh

FVM ghim `3.50.1` trong `.fvmrc` → Flutter 3.50.1, Dart 3.14.0. Nền tảng mục tiêu: Windows. Cây làm việc sạch lúc bắt đầu và sau mọi lệnh (HEAD `6c64543`).

| Lệnh | Kết quả |
| --- | --- |
| `bash tool/check.sh` | Xanh, 6 phút 39 giây. 903 test unit + widget, 765 test integration. Độ phủ domain + data: unit + widget 100,0% (220/220), integration 93,2% (205/220) |
| `fvm flutter pub get` | Chạy trên bản sao của HEAD: xong, `pubspec.lock` không đổi |
| `fvm flutter pub outdated` | Trực tiếp: `flutter_bloc` 9.1.3 → 9.1.4 (bản vá). Dev: đã mới nhất. Còn lại là bắc cầu, không cần làm gì |
| `fvm flutter build windows --release` | Lần đầu **đỏ** với `error C1083`, chạy lại một lần thì xanh: đúng lỗi của công cụ Flutter đã ghi ở LESSONS, không phải của app. Lần build cuối trong project nay là bằng `D:`; `/release` cho phép chạy lại một lần nếu gặp |

End-to-end do phiên chính chạy: xanh ở `23349c2`, từ đó chỉ có tài liệu đổi. Audit không chạy lại; bước 6 của `/release` chạy nó lần nữa.

Bảng phiên bản ở ARCHITECTURE mục 1 khớp `pubspec.lock`; số test ở đó (1668 = 903 + 765) khớp số đo. So với `bitcoin_ticker-v1.3.0`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml` và `tool/check*` không đổi; trong `windows/` chỉ có `runner/flutter_window.cpp` đổi.

**CoinGecko, gọi trực tiếp `GET /api/v3/simple/price`** (đúng endpoint app gọi), ngày 2026-12-30:

- Ba coin với cả 21 loại tiền → `200`, đủ giá là số, **kể cả `ron`** (BTC 246195). Lý do giữ `RON` vẫn đúng.
- `ids=bitcoin,notacoin&vs_currencies=xyz` → `200 {"bitcoin":{}}`, khớp LESSONS.
- `vs_currencies=usd` → cùng cấu trúc với `test/fixtures/coin_rates_usd.json`.

## Phá code có chủ ý

Trên bản sao của HEAD, mỗi lần một chỗ, chạy các file test liên quan. Tập trung vào phần mới từ 1.3.0. **50 chỗ, 49 chỗ có test đỏ.**

| Phần | Chỗ phá | Kết quả |
| --- | --- | --- |
| Thanh tiêu đề (F14) | gửi lại khi không đổi; gửi ngược sáng, tối; theo Windows thay vì theo app; không nuốt lỗi khi cửa sổ từ chối; runner để Windows đặt lại kiểu thanh; sai tên kênh ở runner | 6/6 đỏ |
| Giao diện (F14) | chọn lại đúng giao diện đang dùng vẫn phát state; bỏ `noAnimation`; hai loại nút tự chuyển màu dần | 4/4 đỏ |
| Nền tối (F18) | bỏ màu lớp phủ; lớp phủ bản Sáng nhạt hơn; câu mô tả mức `Error` sai màu | 3/3 đỏ |
| Bảng `Settings`, console (F16) | bấm ngoài, Esc không đóng; bảng chọn loại tiền không nhường chỗ; AltGr, phím giữ mở bảng console; Enter còn giữ vẫn bấm; mọi ngăn đều là chặng Tab; Tab vòng không cuộn; ngăn đang chọn không được đọc; mở bảng làm đếm lại 60 giây; Cubit tạo ngay lúc mở app; kết quả đo cũ thắng; không đo lại khi ghi được; đo khi không ghi được; mở thư mục hai lần; focus kẹt ở nút bị khoá; không đọc cảnh báo | 17/17 đỏ |
| Focus quanh một lần tải | lần tải kết thúc giật focus khỏi bảng; bánh răng mất focus người dùng đặt; bánh răng giữ focus Flutter đưa | 3/3 đỏ |
| Log (F15–F17) | giữ mã màu từ ngoài; `FormatException` kèm đoạn nguồn; đường dẫn thật trong log; vị trí trỏ vào closure hay hàm ghi hộ (3 chỗ); mức đã lưu không áp dụng; dòng đổi mức ghi sau khi đổi; bản release in lỗi không ai bắt | 9/9 đỏ |
| Tải giá, bảng chọn (F5, F7, F13) | B57: phản hồi 200 không giải mã được thành lỗi chung; mô tả phản hồi ném lỗi; giá đã lưu về muộn đè giá mới; lỗi vẫn đọc được dưới bảng chọn; mũi tên không đổi; chọn lúc đang tự tải lại | 6/6 đỏ |
| Mở app (F16) | bỏ hạn 5 giây | đỏ |
| Mở app (F14) | đọc giao diện đã lưu ngoài hạn 5 giây | **xanh**, xem 7.1 |

## App thật, bản release

Chạy `bitcoin_ticker.exe` bản release năm lần với `LOCALAPPDATA` trỏ vào thư mục tạm; Windows đang ở chế độ tối, 125%.

| Lần mở | Thấy gì |
| --- | --- |
| Chưa có dữ liệu | Tiêu đề `Coin Ticker`; thanh tiêu đề tối theo Windows; tải `USD` xong; log có `App … started` không có vị trí, các dòng sau có `[file.dart:<dòng> <hàm>]`, không có cột |
| Đã lưu `light`, `EUR`, `debug` | Thanh tiêu đề sáng ngay lúc cửa sổ hiện, dù Windows đang tối; tải thẳng `EUR`; log ở `DEBUG` từ dòng thứ hai; không có giá nào trong log |
| Đã lưu `dark`, `JPY`, `warning` | Thanh tiêu đề tối; log chỉ có dòng `App … started` |
| Proxy trỏ vào cổng không ai nghe | Dòng `ERROR` có lỗi gốc và stack trace; không có đường dẫn thật |
| Đã lưu mức `Off` | Không tạo thư mục hay file log; giá vẫn tải và lưu |

- Thanh tiêu đề đọc bằng `DwmGetWindowAttribute`. Gửi `WM_DWMCOLORIZATIONCOLORCHANGED` tới cửa sổ thì kiểu thanh không đổi, ở cả năm lần.
- Cửa sổ tối thiểu Windows nhận được khớp vùng trong 350 × 470 ở 125%.
- Mở từ một console: console không hiện dòng nào. Khi output được chuyển hướng thì chỉ có một dòng của engine Flutter (`Using the Impeller rendering backend…`), không có dòng log của app.
- Cả năm lần đều thoát mã 0 khi đóng cửa sổ.

**Cỡ chữ Windows lớn**, đo bằng Segoe UI với giá `99,999,999.99` (số px phải cuộn). F16 thêm chỗ cho nút bánh răng nên đo lại; câu "từ khoảng 120%" trong CHANGELOG và USER_MANUAL vẫn đúng.

| Cỡ chữ | 350 × 470, không lỗi | 350 × 470, đang có lỗi | 1280 × 720 |
| --- | --- | --- | --- |
| tới 115% | 0 | 0 | 0 |
| 120% | 46 | 114 | 0 |
| 125% | 60 | 130 | 0 |
| 150% | 119 | 229 | 0 |
| 200% | 237 | 417 | 0 |
| 225% | 296 | 541 | 0 |

## Chưa kiểm được

- Màu vẽ thật trên màn hình của bản release (chụp cửa sổ chỉ ra màu trắng). Phần màu dựa vào test đọc điểm ảnh và sanity của người dùng.
- Đổi chế độ sáng, tối của Windows khi app đang mở: audit không đổi thiết lập máy. Dựa vào test và ST-F14-03.
- Bấm `Open log folder` mở File Explorer thật: dựa vào ST-F16-01.
- Chưa ai nghe bằng Narrator.

## Chi tiết

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 1.1 | OK | — | `lib/features/*/domain/**`, `lib/core/**` | `domain` chỉ import `equatable`, `fpdart`, `core/usecase`, `core/utils` và `domain`. `core/` không import feature nào; `settings` không import `coin_rates`; `presentation` không import `data`. |
| 1.2 | OK | — | `injection_container.dart:88-146` | Hai repository và ba data source đi qua interface. Chỉ `pages/price_screen.dart` dùng `settings/presentation`, đúng CONVENTIONS mục 1. |
| 1.3 | Won't fix | Low | `domain/constants/coin_constants.dart` | Giữ hằng số ở `domain` là chấp nhận được cho app cỡ này. |
| 1.4 | OK | — | `coin_rate_remote_data_source_test.dart`, `crypto_card_test.dart` | Ba danh sách coin được giữ khớp bằng test. |
| 1.5 | OK | — | `injection_container.dart:42-56` | Mapper dạng extension, một hàm `_initXxx()` cho mỗi feature, `fpdart`. |
| 1.6 | OK | — | `injection_container.dart`, `main.dart` | Lifetime đúng; `ThemeCubit` nhận giá trị đầu qua `registerFactoryParam`. `sl` chỉ dùng ở hai file này. |
| 2.1 | Issue | Low | `price_screen.dart:112-169`, `:426-472` (cả file 517 dòng, ở 1.3.0 là 386) | Audit trước đề nghị tách phần focus trước khi thêm việc vào file này; F16 và F18 thêm hai bảng, phím tắt và một nút mà không tách, và đề nghị đó chỉ nằm trong báo cáo cũ nên không ai thấy. Phần focus và phím nay có ba biến phụ thuộc nhau (`_focusAfterLoad`, `_movedSinceLock`, `_lastInputWasKey`) nằm lẫn với bố cục. Hành vi đúng và mọi nhánh đã thử đều có test, nên **không đáng tách ngay**. Đề xuất: ghi quy tắc vào ARCHITECTURE mục 8 để mục kế tiếp sửa file này tách trước. |
| 2.2 | OK | — | constructor của data source, repository, Cubit, `AppLogger`, `LocalStore` | Không class nào tự tạo dependency từ ngoài. |
| 2.3 | OK | — | ARCHITECTURE mục 8 | Chỉ ghi nhận. |
| 3.1 | OK | — | `README.md`, CONVENTIONS, `analysis_options.yaml` | Có ghi, có link. |
| 3.2 | OK | — | `analysis_options.yaml` | Đủ ba chế độ strict và sáu rule; không có `// ignore` hay `TODO` nào. |
| 3.3 | OK | — | — | 144 file, không file nào đổi. |
| 3.4 | OK | — | — | Tên file và hậu tố nhất quán. |
| 3.5 | OK | — | — | `lib/` không có import tương đối. |
| 3.6 | OK | — | `test/` | Mirror `lib/`. `error_notice.dart`, `panel_frame.dart`, `segment_picker.dart`, `log_level_picker.dart`, `settings_button.dart` không có file riêng, được kiểm qua test của màn hình và các bảng; phá chúng thì có test đỏ. |
| 3.7 | OK | — | — | Comment nói lý do; tên test khớp thứ nó kiểm. |
| 4.1 | OK | — | `coin_rate_repository_impl.dart`, `settings_repository_impl.dart` | Ba loại exception ra đúng `Failure`, mỗi nhánh có test. |
| 4.2 | OK | — | `coin_rate_remote_data_source.dart:83-108,185-202` | Kiểm kiểu từng bước. B57: nội dung không giải mã được cũng ra `Unexpected response from CoinGecko`, có test ở hai tầng. |
| 4.3 | Won't fix | Low | `coin_constants.dart` | Gọi lại ngày 2026-12-30: cả 21 loại tiền, kể cả `RON`, đều có giá. |
| 4.4 | OK | — | `price_screen.dart:220-238` | UI chỉ hiện `Failure.message`; chi tiết kỹ thuật chỉ vào log. |
| 4.5 | OK | — | `coin_rate_remote_data_source.dart:70-81` | Message riêng, Retry, Refresh, tự thử lại sau 60 giây. |
| 4.6 | OK | — | `local_store.dart:41-106` | Một hàng đợi cho mọi khoá; file hỏng thì coi như rỗng, lỗi IO thì không ghi đè. Log hỏng hay treo không ảnh hưởng tới việc xem giá. |
| 5.1 | OK | — | `coin_rates_state.dart`, `settings_state.dart`, `theme_cubit.dart` | State sealed; hai ngoại lệ (`SettingsState`, `ThemeChoice`) đúng CONVENTIONS. |
| 5.2 | OK | — | `coin_rates_cubit.dart:75` | Một lần tải một lúc. |
| 5.3 | OK | — | `coin_rates_cubit.dart:107,111,162`, `settings_cubit.dart:97` | Kiểm `isClosed` sau mỗi `await`, trước khi `emit`. |
| 5.4 | OK | — | `coin_rates_cubit.dart:45-51,65-68,88` | Mở bảng `Settings` không đếm lại 60 giây; mở bảng chọn loại tiền thì có, đúng F8 và F16. |
| 6.1 | OK | — | `bottom_bar.dart`, `error_notice.dart` | Tiến trình, Refresh, Retry đều có. |
| 6.2 | OK | — | `price_screen.dart:483-490` | Ở 100% không phải cuộn tại 350 × 470, kể cả khi có lỗi và có nút bánh răng. |
| 6.3 | OK | — | `price_formatter.dart`, `load_time_formatter.dart` | Mã ISO, thập phân theo loại tiền. |
| 6.4 | OK | — | — | Chưa đo được rebuild thừa. |
| 6.5 | OK | — | `panel_frame.dart`, `segment_picker.dart`, `settings_panel.dart` | Tab, mũi tên, Esc, trả focus, vai trò dialog, ngăn đang chọn và cảnh báo log đều có test; tương phản có test ở cả hai bản màu. |
| 7.1 | Issue | Low | `main.dart:51-55` | Bỏ `savedTheme` khỏi `Future.wait` có hạn 5 giây thì chạy 1.324 test, gồm mọi file gọi `createApp()`, vẫn xanh: bài đĩa treo cho treo từ lượt đọc đầu, nên hạn của hai lượt trước che mất lượt thứ ba. Đã thử cho riêng lượt thứ ba treo: code hiện tại mở app sau 5 giây; bỏ `savedTheme` thì 10 phút sau vẫn chưa mở. Code hiện tại đúng; cái thiếu là test giữ quy tắc "thiết lập mới đọc cùng `Future.wait`" ở ARCHITECTURE mục 8. Thêm một bài cho đĩa treo từ lượt đọc thứ ba. Mọi yêu cầu F1–F18 đều có test tự động và ca thủ công. |
| 7.2 | OK | — | `coin_rate_remote_data_source_test.dart`, `log_limits_test.dart` | Đủ ca biên của checklist, thêm phản hồi không giải mã được và đĩa lỗi, đĩa treo. |
| 7.3 | OK | — | `tool/check.sh` | Cả hai báo cáo qua ngưỡng 90% và 70%. |
| 7.4 | OK | — | `test/fixtures/coin_rates_usd.json` | Cùng cấu trúc với response thật hôm nay. |
| 8.1 | OK | — | `pubspec.yaml` | Không bỏ lỡ bản major nào; 1.4.0 không thêm package. |
| 8.2 | OK | — | `.fvmrc`, `pubspec.yaml` | Dart 3.14.0 thoả `sdk: ^3.10.0`. C1083 còn xảy ra, cách xử lý đã có ở LESSONS và `/release`. |
| 8.3 | OK | — | — | Không có secret; chỉ gọi `Uri.https`. Log thay đường dẫn `%LOCALAPPDATA%`, không có giá trong phản hồi dùng được. |
| 8.4 | N/A | — | — | Chỉ build Windows. |
| 9.1 | Issue | Low | (a) `WORKFLOW.md:86`; (b) `LESSONS.md:11`; (c) `BACKLOG.md:19`; (d) `REQUIREMENTS.md:44`; (e) `pubspec.yaml:2` | USER_MANUAL, CHANGELOG, ARCHITECTURE khớp code; không link nội bộ nào hỏng (link "hỏng" trong `design/B40`, `B45`, `B46` là đoạn trích của file khác). Trong 43 ca đang áp dụng (23 Cao, 19 Trung bình, 1 Thấp) không thấy ca nào không thể đạt. Còn năm câu đã cũ: **(a)** `architect` được gọi khi "Thêm feature thứ hai", nhưng app đã có hai feature: đổi thành "Thêm feature mới". **(b)** "từ nay mục mới đi kèm một debug log" không đúng: phần lớn mục mới lấy nguồn từ mục backlog hay review. **(c)** Mục lục ghi Giai đoạn 2 là "F12–F17", thiếu F18. **(d)** "Mọi dòng của bảng đã áp dụng thì bỏ bảng", trong khi `/release tag` mới là bước bỏ bảng: ghi rõ lúc bỏ. **(e)** `description` vẫn là câu mẫu `A new Flutter application.` |
