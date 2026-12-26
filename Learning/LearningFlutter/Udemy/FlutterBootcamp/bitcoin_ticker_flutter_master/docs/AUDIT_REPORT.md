# Audit report — bitcoin_ticker

Audit theo [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md), ngày 2026-12-26, trước khi phát hành **1.3.0** (so với tag `bitcoin_ticker-v1.2.0`: F13 gồm màu Dracula, thẻ giá, thanh đáy, thông báo lỗi, bảng chọn loại tiền; bản sửa bảng chọn cho trình đọc màn hình; B39, B40). Lần audit trước: 2026-12-25, trước 1.2.0; kết quả lần đó nằm trong lịch sử git.

## Môi trường & kết quả lệnh

FVM ghim `3.50.1` trong `.fvmrc` → Flutter 3.50.1, Dart 3.14.0. Nền tảng mục tiêu: Windows. Cây làm việc sạch lúc bắt đầu (HEAD `78c8825`).

| Lệnh | Kết quả |
| --- | --- |
| `bash tool/check.sh` | Xanh, 75 s. 349 test unit + widget, 248 test integration. Độ phủ integration của domain + data 93,1% (162/174); unit + widget qua ngưỡng 90%, năm file thấp nhất đều 100% |
| `fvm flutter pub get` | Chạy trên các bản sao của HEAD: xong, không lỗi |
| `fvm flutter pub outdated` | Trực tiếp: `flutter_bloc` 9.1.3 → 9.1.4 (bản vá). Dev: đã mới nhất. Còn lại là bắc cầu, không cần làm gì |
| `fvm flutter build windows --debug` | Lần đầu **đỏ** với `error C1083`, chạy lại thì xanh. Đã tìm ra nguyên nhân, xem mục "Lỗi build C1083" |

End-to-end do phiên chính chạy: lần đầu đỏ lúc build (cùng lỗi C1083, chưa chạy test nào), một phút sau xanh 1/1. Audit không chạy lại.

Bảng phiên bản ở ARCHITECTURE mục 1 khớp `pubspec.lock`; số test ở đó (597 = 349 + 248) khớp số đo. `windows/`, `tool/` và `pubspec.lock` không đổi so với `bitcoin_ticker-v1.2.0`.

**CoinGecko, gọi trực tiếp `GET /api/v3/simple/price`** (đúng endpoint app gọi), ngày 2026-12-26:

- Ba coin với cả 21 loại tiền → `200`, đủ giá là số, **kể cả `ron`** (BTC 246516). Lý do giữ `RON` vẫn đúng.
- `ids=bitcoin,notacoin&vs_currencies=xyz` → `200 {"bitcoin":{}}`, khớp LESSONS.
- `vs_currencies=usd` → cùng cấu trúc với `test/fixtures/coin_rates_usd.json`.

**Phá code có chủ ý** trên bản sao của HEAD, mỗi lần một chỗ, chạy cả bộ 597 test. 13 chỗ, 11 chỗ có test đỏ:

| Chỗ phá | Test |
| --- | --- |
| `_focusAfterLoad ??=` thành `=` | đỏ (6) |
| Luôn thêm khoảng cuộn ở ba cột | đỏ (8) |
| Phím nào cũng tính là dùng bàn phím | đỏ (1) |
| `minSymbolHeight` bằng 0 | đỏ (1) |
| `barOverlap` bằng 0 | đỏ (12) |
| Refresh không mờ khi đang tải | đỏ (1) |
| Thông báo lỗi vẫn vẽ dưới bảng chọn | đỏ (1) |
| Thông báo lỗi vẫn đọc được dưới bảng chọn | đỏ (1) |
| Bỏ câu kiểm đang tải trong `_pick` | đỏ (1) |
| Lỗi của lần tự làm mới cũng được đọc | đỏ (1) |
| Câu chặn F10 chỉ chặn cùng loại tiền | đỏ (1, test cubit) |
| Mũi tên trên nút loại tiền không đổi khi bảng mở | **xanh**, xem 7.1 |
| Không gỡ bộ nghe bàn phím khi màn hình đóng | xanh; app chỉ có một màn hình, sống tới khi đóng app, nên không đáng thêm test |

**App thật** (bản debug, thư mục lưu tạm, proxy trỏ vào cổng không ai nghe để giả mất mạng), đọc bằng một client accessibility của Windows (MSAA):

- Tiêu đề cửa sổ là `bitcoin_ticker`, xem 9.1 (a).
- Lỗi lúc mở app và lỗi sau `Retry` đều phát sự kiện alert; client đọc ra đúng `No internet connection`. Lần tự làm mới bị lỗi không phát gì.
- Mở bảng chọn thì client đọc đủ 21 mã và không còn thấy `Retry`; bấm lại nút thì bảng đóng.

## Lỗi build C1083

Lỗi `C1083 … windows/flutter/ephemeral/cpp_client_wrapper/…` là lỗi của công cụ Flutter 3.50.1, không phải của app. Nó xảy ra **đúng một lần khi chữ hoa/thường của ổ đĩa đổi giữa hai lần build** (`d:\…` và `D:\…`).

Cơ chế, đọc từ `flutter_tools/lib/src/build_system/build_system.dart`: đường dẫn file được so bằng chuỗi. Đổi `d:` thành `D:` thì `trackSharedBuildDirectory` coi mọi file của lần build trước là file thừa và xoá chúng, trong đó có các file vừa chép vào `ephemeral`. Lần chạy sau chép lại nên xanh.

Thử có đối chứng trên bản sao, chạy theo thứ tự:

| Lần | Ổ đĩa | Bản | Kết quả |
| --- | --- | --- | --- |
| 1, 2 | `C:` | debug | xanh, xanh |
| 3 | `c:` | debug | **đỏ, C1083** |
| 4 | `c:` | debug | xanh |
| 5 | `c:` | release | xanh: đổi loại bản mà giữ ổ đĩa thì không lỗi |
| 6 | `C:` | release | **đỏ, C1083** |
| 7 | `C:` | release | xanh |

- Git Bash giữ nguyên `d:` của nơi mở phiên khi lệnh không có `cd`, và đổi thành `D:` sau mọi lệnh `cd`. `tool/release.sh` luôn `cd`, nên luôn build bằng `D:`.
- Lần đỏ của audit này được quan sát trực tiếp: `ephemeral` còn đúng một file. Hai lần đỏ trước (2026-12-25 và lần end-to-end hôm nay) có cùng triệu chứng, và `CMakeCache.txt` cho thấy project từng được build bằng `d:`; nhưng không có log ghi chữ ổ đĩa của hai lần đó, nên chỉ kết luận là khớp.
- Audit trước không tái hiện được vì mọi lần thử dùng cùng một kiểu chữ ổ đĩa. Việc hai agent chạy cùng lúc không phải điều kiện cần.
- **Cho bản 1.3.0**: lần build cuối trong project là bằng `D:`, nên `bash tool/release.sh 1.3.0` không gặp lỗi này nếu trước đó không ai build từ `d:`. Gặp thì chạy lại một lần.

## Tổng kết

**Kết luận: SẴN SÀNG PHÁT HÀNH 1.3.0.** Không có High hay Medium. Phải sửa 9.1 (a) trước khi giao smoke test: một ca Cao đang không thể đạt.

- **High (0)**, **Medium (0)**.
- **Low (4)**: 3.7, 7.1, 8.2, 9.1. Gom thành mục **B47** trong BACKLOG.
- **Won't fix (2)**: 1.3, 4.3; lý do vẫn đúng.
- Các "Quyết định có chủ đích" đều còn đúng. LESSONS không có mục nào hết đúng.
- Ba phát hiện Low của lần trước (3.7, 7.1, 9.1) đã đóng ở B39.
- B26, B27, B28, B31 còn mở, đều vẫn là Low. Nội dung của B27, B28, B31 đã cũ, xem 9.1 (e).

### Giới hạn đã biết cho 1.3.0

| Giới hạn cũ | Còn không | Bằng chứng |
| --- | --- | --- |
| 1.1.0: cỡ chữ Windows trên 100% ở cửa sổ nhỏ nhất thì giá xuống dòng và phải cuộn | **Còn một nửa.** Giá không xuống dòng nữa; vẫn phải cuộn | Bảng đo bên dưới; giá nằm trong `FittedBox` (`crypto_card.dart:202`) |
| 1.2.0: loại tiền chọn đúng lúc tự tải lại bị bỏ qua, không báo | **Hết.** Bảng ở lại, các mã mờ và không chọn được cho tới khi tải xong | `price_screen.dart:101`, `currency_panel.dart:76`; test `stays open with its codes greyed while an auto refresh runs…` |
| 1.2.0: tên app bị rút gọn bằng `…` | **Hết.** Trong cửa sổ không còn tên app | Test `has no app bar and no app name in the window` |

Đo bằng Segoe UI với giá dài nhất `99,999,999.99` và câu lỗi dài nhất:

| Cỡ chữ Windows | 350 × 470, không lỗi | 350 × 470, đang có lỗi | Cỡ lúc mở app |
| --- | --- | --- | --- |
| tới 115% | không cuộn | không cuộn | không cuộn |
| 120% | không cuộn | cuộn 62 px | không cuộn |
| 125% | cuộn 8 px | cuộn 78 px | không cuộn |
| 150% | cuộn 67 px | cuộn 177 px | không cuộn |
| 200% | cuộn 185 px, giá thu còn 88% | cuộn 365 px | không cuộn |
| 225% | cuộn 244 px, giá thu còn 79% | cuộn 489 px | không cuộn |

Đề xuất nội dung nhóm "Giới hạn đã biết" của 1.3.0:

1. Đặt cỡ chữ Windows từ khoảng 120% thì ở kích thước cửa sổ nhỏ nhất có thể phải cuộn mới thấy đủ ba thẻ. Kéo cửa sổ to ra thì hết (F11, F13).
2. Chỉ có giao diện nền tối, không theo chế độ sáng của Windows (F13). Đây là giới hạn mới, REQUIREMENTS cố ý không làm.

### Đọc câu lỗi cho trình đọc màn hình

Nên ghi vào CHANGELOG: người dùng trình đọc màn hình nhận ra thay đổi này, và ở 1.2.0 câu lỗi không được đọc tự động (engine Windows bỏ qua `liveRegion`, xem LESSONS). Bằng chứng đủ để nói app **gửi** câu lỗi tới Windows và client đọc được đúng chữ; chưa đủ để nói Narrator đọc thành tiếng. Đề xuất, nhóm "Thêm":

> Khi có thông báo lỗi, ứng dụng gửi câu lỗi tới trình đọc màn hình của Windows để đọc ngay; lần tự tải lại bị lỗi thì không gửi (F5, F8).

Không ghi "hỗ trợ Narrator" cho tới khi có người nghe thử.

Thứ tự sửa đề xuất:

1. **9.1 (a)**, tiêu đề cửa sổ trong ST-NF-01: trước smoke test.
2. **9.1 (b)**, CHANGELOG: cùng bước viết release note.
3. **8.2**, **9.1 (c)–(e)**, **7.1**, **3.7**: sau bản này cũng được.

## Chi tiết

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 1.1 | OK | — | `lib/features/coin_rates/domain/**`, `lib/core/**` | `domain` chỉ import `equatable`, `fpdart`, `core/` và chính nó. `presentation` không import `data`. |
| 1.2 | OK | — | `injection_container.dart:45-57` | Repository và hai data source đi qua interface. Cubit chỉ biết use case. |
| 1.3 | Won't fix | Low | `domain/constants/coin_constants.dart` | Giữ hằng số ở `domain` là chấp nhận được cho app cỡ này. |
| 1.4 | OK | — | `coin_rate_remote_data_source_test.dart`, `crypto_card_test.dart` | F13 thêm danh sách thứ ba (tên, ký hiệu, màu, `crypto_card.dart:22`). Cả ba được giữ khớp bằng test và ghi ở ARCHITECTURE mục 8. |
| 1.5 | OK | — | `data/mappers/coin_rate_mapper.dart`, `injection_container.dart:29` | Mapper dạng extension, `_initCoinRates()`, `fpdart`. |
| 1.6 | OK | — | `injection_container.dart`, `main.dart:20,34` | Lifetime đúng. `sl` chỉ dùng ở `injection_container.dart` và `main.dart`. |
| 2.1 | OK | — | `price_screen.dart` (386 dòng), `crypto_card.dart` (282), `currency_panel.dart` (208), `bottom_bar.dart` (207) | `PriceScreen` không có logic nghiệp vụ, nhưng nay gánh bố cục, lớp nổi, focus và đọc lỗi. Chưa đáng tách vì mỗi phần có test riêng; mục sau thêm một việc nữa vào file này thì tách phần focus trước. |
| 2.2 | OK | — | constructor của hai data source, repository, Cubit, `PriceScreen` | Không class nào tự tạo dependency. |
| 2.3 | OK | — | ARCHITECTURE mục 8 | Chỉ ghi nhận. |
| 3.1 | OK | — | `README.md`, CONVENTIONS, `analysis_options.yaml` | Có ghi, có link. |
| 3.2 | OK | — | `analysis_options.yaml` | Đủ ba chế độ strict và sáu rule; không có `// ignore` nào. |
| 3.3 | OK | — | — | Bước format của cổng xanh, cây làm việc vẫn sạch. |
| 3.4 | OK | — | — | Tên file và hậu tố nhất quán. |
| 3.5 | OK | — | — | `lib/` không có import tương đối. |
| 3.6 | OK | — | `test/features/coin_rates/` | Mirror `lib/`; `dracula_colors.dart` và `error_notice.dart` không có file test riêng, được kiểm qua `price_screen_test.dart`. |
| 3.7 | Issue | Low | `test/integration/cached_prices_flow_test.dart:339` | Tên test nói nhãn nằm "on the app bar", nhưng `AppBar` đã bỏ từ B42; bài thật ra kiểm trên thanh đáy. Đổi thành "on the bottom bar". |
| 4.1 | OK | — | `coin_rate_repository_impl.dart` | Ba loại exception ra đúng `Failure`, mỗi nhánh có test. |
| 4.2 | OK | — | `coin_rate_remote_data_source.dart:114-129`, `coin_rates_snapshot_model.dart:15-39` | Kiểm kiểu từng bước; không đổi từ 1.2.0. |
| 4.3 | Won't fix | Low | `coin_constants.dart:19` | Gọi lại ngày 2026-12-26: cả 21 loại tiền, kể cả `RON`, đều có giá. |
| 4.4 | OK | — | `price_screen.dart:136-154` | UI chỉ hiện `Failure.message`. |
| 4.5 | OK | — | `coin_rate_remote_data_source.dart:56-63` | Message riêng, Retry, Refresh, tự thử lại sau 60 giây. |
| 4.6 | OK | — | `coin_rate_local_data_source.dart` | Không đổi từ 1.2.0. Cả ba ý của mục đều có test, gồm bài đọc loại tiền khi lần lưu đang chạy (thêm ở B39). |
| 5.1 | OK | — | `coin_rates_state.dart` | `sealed`, bất biến, `Equatable`. |
| 5.2 | OK | — | `coin_rates_cubit.dart:54` | Một lần tải một lúc; nới câu chặn thì test đỏ. |
| 5.3 | OK | — | `coin_rates_cubit.dart:78,82,101` | Mỗi `await` đều kiểm `isClosed` trước khi `emit`. |
| 5.4 | OK | — | `coin_rates_cubit.dart:35-47,67` | Huỷ timer khi đóng, đếm lại khi mở bảng chọn, lỗi thì im lặng (đã xem trên app thật). |
| 6.1 | OK | — | `bottom_bar.dart`, `error_notice.dart` | Thanh tiến trình, Refresh, Retry đều trên kính ở đáy. |
| 6.2 | OK | — | `price_screen.dart:352-359` | Ở 100% không phải cuộn tại 350 × 470, kể cả khi có lỗi. Cỡ chữ lớn hơn: xem "Giới hạn đã biết". |
| 6.3 | OK | — | `price_formatter.dart`, `load_time_formatter.dart` | Giá và mã ISO là hai chữ riêng; thập phân theo loại tiền. |
| 6.4 | OK | — | — | Một `BlocConsumer`; chưa đo được rebuild thừa. |
| 6.5 | OK | — | `price_screen.dart:143,332`, `currency_panel.dart:177`, `bottom_bar.dart:121` | Client accessibility đọc đủ thẻ, nút, 21 mã và câu lỗi trên app thật. Giá cũ có hình tam giác, không chỉ khác màu. Tương phản có test. Chưa ai nghe bằng Narrator. |
| 7.1 | Issue | Low | `price_screen.dart:220` | Truyền `isPanelOpen: false` vào `BottomBar` thì cả 597 test vẫn xanh: `bottom_bar_test.dart` chỉ kiểm widget riêng, không ai kiểm chỗ nối, nên mũi tên có thể chỉ sai hướng mà không bị phát hiện. Thêm một khẳng định về mũi tên vào bài mở bảng có sẵn trong `price_screen_test.dart`. Mọi yêu cầu F1–F13 đều có test tự động và ca thủ công. |
| 7.2 | OK | — | `coin_rate_remote_data_source_test.dart`, `coin_rate_local_data_source_test.dart` | Đủ ca biên của checklist. |
| 7.3 | OK | — | `tool/check.sh` | Cả hai báo cáo qua ngưỡng 90% và 70%. |
| 7.4 | OK | — | `test/fixtures/coin_rates_usd.json` | Cùng cấu trúc với response thật hôm nay. |
| 8.1 | OK | — | `pubspec.yaml` | Không bỏ lỡ bản major nào; F13 không thêm package. |
| 8.2 | Issue | Low | Flutter 3.50.1; `.claude/skills/release/SKILL.md:31` | Dart 3.14.0 thoả `sdk: ^3.10.0`. Bản Flutter đang ghim có lỗi C1083 khi đổi `d:` và `D:` (mục riêng ở trên). `/release` gặp lỗi này ở bước build thì dừng, dù app không sai. Đề xuất: ghi bài học vào LESSONS; lệnh end-to-end trong skill và TESTING mục 5 bắt đầu bằng `cd` tới thư mục project, để mọi lần build từ Git Bash dùng `D:`; bước build của skill cho phép chạy lại một lần khi lỗi là C1083. |
| 8.3 | OK | — | — | Không có secret; chỉ gọi `Uri.https`. |
| 8.4 | N/A | — | — | Chỉ build Windows. |
| 9.1 | Issue | Low | (a) `MANUAL_TEST.md:121`, `windows/runner/main.cpp`; (b) `CHANGELOG.md:12-21`; (c) `.claude/agents/doc-writer.md:35`, `implementer.md:25`, `tester.md:28`, `chore.md:17`; (d) `TESTING.md:48`; (e) `BACKLOG.md`, B27, B28, B31 | **(a)** ST-NF-01 (Cao) thao tác 2 đòi tên `Coin Ticker` ở thanh tiêu đề Windows, nhưng app thật ghi `bitcoin_ticker`: ca này không thể đạt, và ca Cao không đạt thì chặn phát hành. Người dùng chọn: sửa ca thành `bitcoin_ticker`, hoặc đổi tiêu đề cửa sổ thành `Coin Ticker` cho khớp USER_MANUAL (một dòng trong `windows/`, phải hỏi, làm trước khi build). **(b)** Thiếu dòng về câu lỗi cho trình đọc màn hình và nhóm "Giới hạn đã biết"; nội dung đề xuất ở trên. **(c)** Bốn agent ghi cứng tên model ở dòng `Co-Authored-By`: ba file ghi Opus 5.5 trong khi khai báo `model: sonnet`, `chore` ghi Haiku 5.5. Trái CLAUDE.md. Các commit từ 1.2.0 vẫn ghi đúng Sonnet 5.6, vì agent đã không theo dòng đó. Thay bằng "ghi đúng tên model đang chạy, theo CLAUDE.md". **(d)** Danh sách test đo bằng Segoe UI thiếu `currency_panel_test.dart`, `currency_panel_flow_test.dart`, `dracula_ui_flow_test.dart`, `glass_bottom_bar_flow_test.dart`. **(e)** B27 và B28 đòi kiểm màu chữ của dropdown và thanh lỗi đang trượt ra, hai thứ F13 đã bỏ; phần còn giá trị của bài test B28 đã được test cubit giữ. Ý thứ ba của B31 nay nằm ở `test/helpers/segoe_ui.dart`. Viết lại hoặc đóng. README, ARCHITECTURE, USER_MANUAL và UI_GUIDELINES khớp code; F13 còn nằm dưới "chưa làm" là đúng cho tới khi 1.3.0 có tag. |
