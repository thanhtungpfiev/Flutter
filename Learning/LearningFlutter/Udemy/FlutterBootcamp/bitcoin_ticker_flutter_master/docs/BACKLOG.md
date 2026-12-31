# Backlog — bitcoin_ticker

Làm từ trên xuống, mỗi mục một commit. Quy tắc làm việc ở [CLAUDE.md](../CLAUDE.md), yêu cầu ở [REQUIREMENTS.md](REQUIREMENTS.md). Mã trong ngoặc là mục tương ứng của [AUDIT_REPORT.md](AUDIT_REPORT.md).

Nhãn loại việc quyết định agent: `cơ học` → `chore`, `cài đặt` → `implementer`, `thiết kế + cài đặt` → `designer` (và `architect` khi đụng cấu trúc chung), `implementer` song song với `tester` (WORKFLOW mục 3.5). Mục đụng giao diện (điều kiện ở WORKFLOW mục 3.3a) qua `ui-designer` trước, nhãn nào cũng vậy; khi đó `cơ học` làm như `cài đặt`. Mọi mục có code đều qua `reviewer`. Luồng đầy đủ ở [WORKFLOW.md](WORKFLOW.md); lệnh là `/next-item`.

Dòng có nhãn **người dùng** là việc chỉ người dùng làm được; agent không tự tick khi người dùng chưa báo kết quả. Có hai loại (định nghĩa ở [MANUAL_TEST.md](MANUAL_TEST.md)):

- **Sanity**: `/next-item` và `/fix-bug` thêm dòng này dưới mục vừa làm, kèm các ca gợi ý. Không bắt buộc và không chặn mục kế tiếp.
- **Smoke**: nằm trong mục phát hành; bắt buộc, `/release tag` chỉ chạy khi dòng này đạt.

## Mục lục

- **[Đang mở](#đang-mở)** — việc sẽ làm, xếp theo thứ tự
- [Giai đoạn 1](#giai-đoạn-1--đóng-audit-và-dựng-cổng-chất-lượng) — audit, cổng chất lượng
- [Phát hành 1.0.0](#phát-hành-100)
- [Giai đoạn 1b](#giai-đoạn-1b--hạ-tầng-kiểm-thử-và-phát-hành) — hạ tầng kiểm thử và phát hành
- [Giai đoạn 1c](#giai-đoạn-1c--sửa-trải-nghiệm-sau-smoke-test-100) — F9–F11
- [Giai đoạn 2](#giai-đoạn-2--tính-năng-mới) — F6–F8, F12–F18, quy trình
- [Phát hiện review](#phát-hiện-review) — việc phát sinh từ review và audit
- [Ý tưởng chưa chốt](todo/README.md) — ngoài backlog

| Phiên bản | Tính năng → mục | Mục phát hành |
| --- | --- | --- |
| 1.0.0 | F1–F5 | B16 |
| 1.1.0 | F9 → B17 · F10 → B18 · F11 → B19 | B20 |
| 1.2.0 | F6 → B08 · F7 → B09 · F8 → B10 · F12 → B38 | B11 |
| 1.3.0 | F13 → B41, B42, B43 | B44 |
| 1.4.0 | F15 → B53, B54 · F16 → B55, B56 · F17 → B58 · F18 → B60, B61 · F14 → B48, B49, B50, B51 | B52 |

Quy tắc trình bày: mục đang mở luôn nằm ngoài khối gập. Phát hành xong thì chuyển các mục đã tick vào khối "Đã xong" của phần đó và thêm mã vào dòng `<summary>`. Thêm yêu cầu `F..` thì thêm vào bảng trên.

## Giai đoạn 1 — Đóng audit và dựng cổng chất lượng

<details>
<summary>Đã xong: B01, B02, B03, B04, B05, B06, B07</summary>

- [x] **B01 — Ghim phiên bản Flutter** (8.2) · cơ học
  - `.fvmrc` ghi phiên bản cụ thể mà `fvm flutter --version` đang báo, thay cho `stable`.
  - Xong khi: `fvm flutter --version` vẫn báo đúng phiên bản đó; `fvm flutter test` xanh.

- [x] **B02 — Bỏ `cupertino_icons`** (8.1) · cơ học
  - Xoá khỏi `pubspec.yaml`, chạy `fvm flutter pub get`.
  - Xong khi: không còn tham chiếu nào trong `lib/` và `pubspec.yaml`; analyze không thêm thông báo; test xanh.

- [x] **B03 — Hết cảnh báo deprecated của `material.dart`** (3.2) · cài đặt
  - `fvm flutter analyze` đang báo 3 `info` `deprecated_member_use` cho `package:flutter/material.dart`. Làm theo đúng hướng dẫn trong thông báo của analyzer và tài liệu Flutter của phiên bản đã ghim.
  - Xong khi: `fvm flutter analyze` báo `No issues found`; test xanh; ARCHITECTURE.md cập nhật nếu có dependency mới.
  - Nếu package thay thế không tải được qua proxy: dừng và báo, không tắt lint.

- [x] **B04 — Siết lint** (3.2) · cài đặt
  - `analysis_options.yaml`: bật `strict-casts`, `strict-inference`, `strict-raw-types`; thêm rule `prefer_single_quotes`, `always_declare_return_types`, `prefer_final_locals`, `directives_ordering`, `avoid_dynamic_calls`, `unawaited_futures`. **Không** bật `require_trailing_commas`.
  - Sửa code cho hết thông báo, không dùng `// ignore`. Không đổi hành vi.
  - Xong khi: analyze `No issues found`; format không đổi file nào; test xanh.

- [x] **B05 — Test cho `CryptoCard` và mapper** (7.1) · cài đặt
  - Widget test `CryptoCard`: hiện đúng chuỗi `1 <coin> = <giá>`. Unit test `coin_rate_mapper.dart`: `toEntity()` giữ nguyên mọi trường.
  - Xong khi: hai file test mới nằm đúng vị trí mirror `lib/`; test xanh; ARCHITECTURE.md mục 9 cập nhật.

- [x] **B06 — Cổng chất lượng `tool/check.sh`** · cài đặt
  - Script chạy lần lượt và dừng ở bước đầu tiên hỏng: `fvm dart format --set-exit-if-changed .` → `fvm flutter analyze --fatal-infos` → `fvm flutter test --coverage` → kiểm tra độ phủ.
  - Script phải chạy được trong Git Bash: tự tìm `fvm` hoặc `fvm.bat`.
  - Kiểm tra độ phủ bằng `tool/check_coverage.dart` (Dart thuần, không thêm package): đọc `coverage/lcov.info`, tính độ phủ dòng của mọi file `.dart` dưới `lib/features/*/domain/` và `lib/features/*/data/`; file không có trong `lcov.info` tính là 0%; thoát mã khác 0 nếu dưới 90%, in tỉ lệ và các file kéo điểm xuống.
  - Xong khi: `bash tool/check.sh` xanh trên cây hiện tại; thử hạ tạm ngưỡng/đổi một test để chắc script đỏ đúng lúc (rồi hoàn lại); CLAUDE.md bỏ dòng "Trước khi có `tool/check.sh`".

- [x] **B07 — Viết lại README và đóng audit** (9.1, 3.1, 1.3, 4.3) · cơ học
  - README.md mới, tiếng Việt, ngắn: app làm gì, cách chạy, API dùng, cách chạy cổng chất lượng, bảng link tới các tài liệu, quy ước (trỏ sang CLAUDE.md, không chép lại).
  - AUDIT_REPORT.md: đánh dấu các mục đã sửa ở B01–B06; 1.3 và 4.3 chuyển `Won't fix` (1.3: giữ hằng số ở `domain` là chấp nhận được; 4.3: giữ `RON`, nếu CoinGecko ngừng hỗ trợ thì người dùng thấy `Unexpected response from CoinGecko`).
  - AUDIT_CHECKLIST.md: thêm quyết định giữ `RON` vào mục "Quyết định có chủ đích"; ngưỡng coverage ở 7.3 đổi thành 90% và trỏ tới `tool/check.sh`.
  - Xong khi: không còn mục `Issue` nào chưa có trạng thái cuối trong AUDIT_REPORT.md; `bash tool/check.sh` xanh.

</details>

## Phát hành 1.0.0

<details>
<summary>Đã xong: B16</summary>

Bản đầu tiên, gồm F1–F5. Đã phát hành: tag `bitcoin_ticker-v1.0.0`.

- [x] **B16 — Phát hành 1.0.0**
  - [x] Cổng chất lượng xanh; audit đã đóng (xem [AUDIT_REPORT.md](AUDIT_REPORT.md)).
  - [x] [USER_MANUAL.md](USER_MANUAL.md) và mục 1.0.0 của [CHANGELOG.md](CHANGELOG.md).
  - [x] Build và đóng gói: `dist/bitcoin_ticker-1.0.0-windows.zip` (build tay, vì `tool/release.sh` chưa có).
  - [x] **người dùng** — Smoke test: chạy 10 ca đang áp dụng của [MANUAL_TEST.md](MANUAL_TEST.md) trên bản giải nén từ file zip; ghi kết quả vào [test-runs/smoke-1.0.0-2026-12-15.md](test-runs/smoke-1.0.0-2026-12-15.md) hoặc nói kết quả để phiên chính ghi.
  - [x] Smoke đạt: `/release tag` ghi kết quả, điền ngày vào CHANGELOG, gắn tag `bitcoin_ticker-v1.0.0`. Ca ưu tiên Cao không đạt: `/fix-bug <mã ca>`, build lại, chạy lại toàn bộ.

</details>

## Giai đoạn 1b — Hạ tầng kiểm thử và phát hành

<details>
<summary>Đã xong: B13, B14, B15</summary>

Làm trước giai đoạn 2, để mọi tính năng mới đi qua đủ các tầng test của [TESTING.md](TESTING.md).

- [x] **B13 — Integration test trong `flutter test`** · cài đặt
  - `test/integration/price_flow_test.dart`: dựng app bằng `init()` thật của `injection_container.dart`, chỉ thay `http.Client` bằng `MockClient`; `sl.reset()` trong `tearDown`.
  - Mục này dựng khung và phủ F1–F5 đã có; từ B08 trở đi agent `tester` thêm bài cho từng tính năng mới.
  - Các luồng: mở app thấy giá USD; đổi loại tiền thấy giá mới; API trả 429 thì thấy `Too many requests, try again in a minute` và nút Retry; bấm Retry khi API đã ổn thì thấy giá.
  - Nếu `init()` chưa cho phép thay `http.Client`: sửa tối thiểu để thay được (ví dụ đăng ký đè sau `init()`), không đổi hành vi lúc chạy thật.
  - Xong khi: bài test xanh và đã thấy nó đỏ khi cố ý đăng ký sai một dependency; cổng xanh; ARCHITECTURE.md mục 9 có dòng Integration; TESTING.md bỏ câu "chưa có" cho tầng này.

- [x] **B14 — End-to-end trên Windows** · cài đặt
  - Thêm `integration_test` (SDK) vào `dev_dependencies`; `integration_test/app_test.dart` chạy `main()` thật, đợi tới khi thẻ BTC hiện một giá là số (không khẳng định giá trị), thời gian chờ đủ cho request đầu qua proxy.
  - Xong khi: `fvm flutter test integration_test -d windows` xanh hai lần liên tiếp; bài này **không** nằm trong `tool/check.sh`; `tool/check.sh` vẫn xanh (analyze phủ cả `integration_test/`); TESTING.md bỏ câu "chưa có".
  - Máy không build được Windows (thiếu Visual Studio toolchain): dừng và báo.

- [x] **B15 — Script phát hành `tool/release.sh`** · cài đặt
  - Nhận phiên bản làm tham số; chạy `flutter build windows --release`; nén nội dung `build/windows/x64/runner/Release/` thành `dist/bitcoin_ticker-<phiên bản>-windows.zip`; file zip kèm ở gốc `docs/USER_MANUAL.md` và `docs/release-notes/<phiên bản>.md` đổi tên thành `RELEASE_NOTES.md` (không có file release note thì dừng và báo); in đường dẫn và kích thước. Không sửa `pubspec.yaml`, không commit, không gắn tag (việc của `/release`).
  - Chạy được trong Git Bash, tự tìm `fvm` hoặc `fvm.bat`; nén bằng công cụ có sẵn trên Windows (PowerShell `Compress-Archive` hoặc `tar`), không thêm phụ thuộc.
  - Xong khi: chạy script tạo ra file zip, giải nén ra thư mục ngoài project thì `bitcoin_ticker.exe` mở được và hiện giá; `dist/` không xuất hiện trong `git status`.

</details>

## Giai đoạn 1c — Sửa trải nghiệm sau smoke test 1.0.0

<details>
<summary>Đã xong: B17, B18, B19, B20</summary>

F9–F11, rút từ góp ý khi chạy smoke test 1.0.0. Làm sau giai đoạn 1b, trước giai đoạn 2. Tiêu chí chấp nhận nằm ở REQUIREMENTS.md mục 2; ca kiểm thử thủ công đã áp dụng nằm ở MANUAL_TEST.md mục 6.

- [x] **B17 — F9: Khóa dropdown loại tiền khi đang tải** · thiết kế + cài đặt
  - Xong khi:
    - Có widget test: dropdown bị tắt khi state đang tải, và bật lại sau khi tải thành công hoặc tải lỗi.
    - Test cubit hiện có về kết quả cũ về muộn (F2) vẫn xanh.
    - ST-F9-01 và ST-F9-02 chuyển sang `Áp dụng` và được dời lên mục 6. ST-F2-02 chuyển sang `Đã bỏ`, lý do: F9 không còn cho đổi liên tiếp; tiêu chí F2 về kết quả cũ vẫn được test cubit giữ.
    - USER_MANUAL và mục "Chưa phát hành" của CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F9-01, ST-F9-02, ST-F2-01, ST-F4-01, ST-F4-02 — đạt cả 5 (2026-12-22)
- [x] **B18 — F10: Ẩn thông báo lỗi cũ, không có request chồng nhau** · thiết kế + cài đặt
  - Xong khi:
    - Có widget test: SnackBar lỗi đang hiện bị ẩn khi bắt đầu tải bằng Refresh, bằng Retry, và bằng đổi loại tiền.
    - Có test cubit: gọi tải lần nữa khi đang có request chạy thì use case không bị gọi lần thứ hai.
    - ST-F10-01 chuyển sang `Áp dụng` và được dời lên mục 6.
    - USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F10-01, ST-F4-02, ST-F4-01, ST-F9-02, ST-F2-01 — đạt cả 5 (2026-12-22)
- [x] **B19 — F11: Kích thước cửa sổ tối thiểu** · thiết kế + cài đặt · cần architect (sửa `windows/runner/`, đo kích thước)
  - `architect` đo kích thước tối thiểu trên app thật, ghi con số và lý do vào ARCHITECTURE.md. Sửa `windows/` phải hỏi người dùng (CLAUDE.md).
  - Xong khi:
    - Có widget test ở đúng kích thước tối thiểu: không tràn; không có phần cuộn được; chuỗi giá dài nhất nằm trên một dòng.
    - ST-F11-01 chuyển sang `Áp dụng` và được dời lên mục 6. Thao tác 2 của ST-F1-03 (cuộn để tới dropdown) được sửa cho khớp hành vi mới.
    - USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F1-01, ST-F1-02, ST-F1-03, ST-F11-01 — đạt cả 4 (2026-12-23)
- [x] **B20 — Phát hành 1.1.0** · `/release 1.1.0`
  - Cần B14 (end-to-end) và B15 (`tool/release.sh`) xong trước.
  - [x] Đồng bộ tài liệu (`doc-writer`), audit toàn bộ (`auditor`), end-to-end, build và đóng gói.
  - [x] **người dùng** — Smoke test: chạy toàn bộ ca đang áp dụng của [MANUAL_TEST.md](MANUAL_TEST.md) (lúc đó gồm cả các ca `ST-F9-*`, `ST-F10-*`, `ST-F11-*`) trên bản giải nén từ file zip. — đạt 13/13 (2026-12-23)
  - [x] Smoke đạt: `/release tag`.

</details>

## Giai đoạn 2 — Tính năng mới

Mỗi mục một phiên (`/next-item B08`, …). Mỗi tính năng có bản thiết kế trong [design/](design/README.md) trước khi cài đặt, và chuyển các ca kiểm thử thủ công của nó sang trạng thái `Áp dụng` trong [MANUAL_TEST.md](MANUAL_TEST.md) khi xong.

### Đã xong của giai đoạn 2

<details>
<summary>Đã xong: B08, B09, B10, B38, B11, B40, B41, B42, B43, B44, B45, B46</summary>

- [x] **B08 — F6: Nhớ loại tiền đã chọn** · thiết kế + cài đặt · cần architect (lần đầu có lưu trữ cục bộ)
  - Xong khi:
    - ARCHITECTURE.md có dòng quyết định về lưu trữ cục bộ (cách lưu, lý do, phương án đã loại) do `architect` ghi.
    - Mọi tiêu chí của F6 có test xanh, kể cả giá trị đã lưu không hợp lệ và lưu thất bại.
    - ST-F6-01 chuyển sang `Áp dụng` và được dời lên mục 6.
    - USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F1-01, ST-F2-01, ST-F9-01, ST-F6-01 — đạt cả 4 (2026-12-24)
- [x] **B09 — F7: Hiện giá đã lưu** · thiết kế + cài đặt
  - Xong khi:
    - Mọi tiêu chí của F7 có test xanh, kể cả dữ liệu lưu bị hỏng và loại tiền chưa từng tải.
    - Các lần ghi file lưu trữ chạy lần lượt, phủ cả khoá loại tiền đã chọn của F6; có test hai lần ghi chồng nhau (review B08).
    - ST-F7-01, ST-F7-02, ST-F7-03 chuyển sang `Áp dụng` và được dời lên mục 6.
    - USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F7-01, ST-F5-01, ST-F7-02, ST-F7-03, ST-F6-01 — đạt cả 5 (2026-12-25)
- [x] **B10 — F8: Tự làm mới mỗi 60 giây** · thiết kế + cài đặt · cần architect (lần đầu có tác vụ định kỳ)
  - Dùng lại cơ chế chặn request chồng nhau của F10 (B18), không cài cơ chế thứ hai.
  - Xong khi:
    - Mọi tiêu chí của F8 có test xanh; test về chu kỳ 60 giây không chờ thời gian thật.
    - ST-F8-01, ST-F8-02, ST-F8-03 chuyển sang `Áp dụng` và được dời lên mục 6.
    - USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F2-01, ST-F8-01, ST-F4-02, ST-F8-02, ST-F8-03 — đạt cả 5 (2026-12-25)
- [x] **B38 — F12: Luôn hiện giờ của giá** · thiết kế + cài đặt
  - Đổi hành vi nhãn của F7: trước đây nhãn chỉ hiện khi giá cũ. Đo lại bề rộng nhãn có giây và múi giờ ở cửa sổ tối thiểu, nhãn hiện tại chỉ còn dư khoảng 10 px (design B09, mục Bố cục nhãn).
  - Xong khi:
    - Mọi tiêu chí của F12 có test xanh, kể cả bố cục ở kích thước cửa sổ tối thiểu với font thật và độ tương phản của hai màu.
    - ST-F12-01, ST-F12-02 chuyển sang `Áp dụng` và được dời lên mục 6. Các ca đang ghi nhãn "biến mất" hoặc "không còn nhãn" (ST-F7-01, ST-F2-01, ST-F4-02) và mọi ca ghi dạng nhãn cũ được sửa cho khớp.
    - Test end-to-end không còn dựa vào việc nhãn `Prices from` biến mất để biết giá là giá mới.
    - USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F7-01, ST-F2-01, ST-F12-01, ST-F4-02, ST-F12-02 — đạt cả 5 (2026-12-25)
- [x] **B11 — Phát hành 1.2.0** · `/release 1.2.0`
  - [x] Đồng bộ tài liệu (`doc-writer`), audit toàn bộ (`auditor`), end-to-end, build và đóng gói.
  - [x] **người dùng** — Smoke test: chạy toàn bộ ca đang áp dụng của [MANUAL_TEST.md](MANUAL_TEST.md) (lúc đó gồm cả các ca `ST-F6-*`, `ST-F7-*`, `ST-F8-*`, `ST-F12-*`) trên bản giải nén từ file zip. — đạt 22/22 (2026-12-25)
  - [x] Smoke đạt: `/release tag`.
- [x] **B40 — Thêm agent `ui-designer` cho quyết định UI/UX** · thiết kế
  - Vì sao: `designer` lo cách cài đặt và không có tiêu chí UI/UX; UI/UX chỉ được soát ở mục 6 của AUDIT_CHECKLIST, lúc sắp phát hành.
  - Tạo `.claude/agents/ui-designer.md`. Chỉ gọi khi mục thêm màn hình hoặc widget, đổi bố cục, màu, chữ hiển thị hay luồng thao tác; chạy sau khi yêu cầu được duyệt và trước `designer`.
  - Agent quyết định: bố cục theo kích thước cửa sổ, đủ trạng thái (đang tải, rỗng, lỗi, dữ liệu cũ), câu chữ, màu và độ tương phản, bàn phím, cỡ chữ lớn. Không viết code, không thêm yêu cầu, không quyết định kiến trúc.
  - Đầu ra: phần "Giao diện" trong bản thiết kế của mục (thêm vào mẫu ở `docs/design/README.md`). Có quyết định người dùng nhìn thấy được mà REQUIREMENTS không quy định thì đưa 2–3 phương án phác thảo vào "Cần người dùng quyết".
  - Agent làm chủ `docs/UI_GUIDELINES.md`: ngắn, ghi màu, cỡ chữ, khoảng cách, mẫu thông báo lỗi **đang có** trong app; không đổi giao diện.
  - Cập nhật WORKFLOW (vai trò, giai đoạn, điều kiện gọi), `/next-item`, `designer` (làm theo phần "Giao diện"), `reviewer` (đối chiếu phần đó), bảng tài liệu và lệnh trong CLAUDE.md, câu về nhãn loại việc ở đầu file này.
  - Xong khi: các file trên thống nhất về thứ tự và điều kiện gọi; mục không đụng giao diện vẫn đi theo luồng cũ; mọi giá trị trong UI_GUIDELINES khớp code; cổng xanh. Dùng thử thật ở app refactor tiếp theo, không chặn mục này.
- [x] **B41 — F13: Màu Dracula và thẻ giá mới** · thiết kế + cài đặt
  - `ui-designer` quyết định giao diện cho toàn bộ F13 ở mục này (màu, cỡ chữ, ngưỡng ba cột / ba hàng, thanh đáy, bảng chọn, thông báo lỗi, mọi trạng thái); B42 và B43 dùng lại, chỉ gọi lại khi thiếu.
  - Cài đặt: màu, thẻ giá, bố cục ba cột / ba hàng. `AppBar`, dropdown và SnackBar giữ chỗ và cách hoạt động cũ, chỉ đổi sang màu Dracula.
  - Xong khi:
    - Tiêu chí "Màu", "Thẻ giá", "Bố cục" của F13 có test xanh, kể cả tương phản và hai phía của ngưỡng đổi bố cục với font thật; phần "thanh đáy không che thẻ" thuộc B42.
    - Dòng F1 trong REQUIREMENTS và mọi ca thủ công ghi dạng `1 BTC = …` đã sửa cho khớp.
    - UI_GUIDELINES, ARCHITECTURE, USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F1-01, ST-F1-02, ST-F12-02, ST-F1-03, ST-F11-01 — đạt cả 5 (2026-12-26)
- [x] **B42 — F13: Thanh đáy và thông báo lỗi bằng kính** · thiết kế + cài đặt
  - Cài đặt: thanh đáy (nút loại tiền, nhãn giờ, Refresh, tiến trình), bỏ `AppBar`, thông báo lỗi kính thay SnackBar. Nút loại tiền tạm mở danh sách dropdown cũ tới B43.
  - Từ review B41: thẻ ba cột không có đệm dưới, nên ở cỡ chữ 150%, cửa sổ cao 470 dòng loại tiền chạm mép thẻ. Phần chừa 88 px cho thanh đáy phải xử lý luôn chỗ này, có test.
  - Xong khi:
    - Tiêu chí "Thanh đáy", "Thông báo lỗi", "Kính" của F13 và phần cuộn của "Bố cục" có test xanh; mọi tiêu chí của F3, F4, F5, F8, F10, F11, F12 vẫn có test xanh.
    - Các dòng F3, F4, F11, F12 trong REQUIREMENTS đã sửa theo bảng của F13; F11 bỏ câu "cách hiển thị khi phóng to (F1) không đổi", đã lệch với tiêu chí "Bố cục".
    - ST-F13-01, ST-F13-02, ST-F13-04 chuyển sang `Áp dụng` và được dời lên mục 6. Mọi ca ghi `Coin Ticker`, thanh tiêu đề trong app, chỗ của thanh tiến trình hay màu vàng hổ phách được sửa cho khớp.
    - UI_GUIDELINES, ARCHITECTURE, USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F2-01, ST-F8-02, ST-F13-04, ST-F13-01, ST-F13-02 — đạt cả 5 (2026-12-26)
- [x] **B43 — F13: Bảng chọn loại tiền** · thiết kế + cài đặt
  - Từ review B42: (1) xử lý trường hợp mất focus khi người dùng quay lại cửa sổ đúng lúc app đang tự tải (mục "Rủi ro và câu hỏi mở" của [bản thiết kế B42](design/B42-glass-bottom-bar.md)); (2) viết test cho điều kiện "không giành lại focus nếu người dùng đã chuyển đi chỗ khác" (`focusedChild == null` trong `_onState`), chứng minh test đỏ khi bỏ điều kiện — hiện chưa test nào phủ; (3) bỏ tham số thừa `dragOff` của helper `click` trong `price_screen_test.dart`.
  - Xong khi:
    - Tiêu chí "Bảng chọn loại tiền" của F13 có test xanh, kể cả bàn phím, bốn cách đóng và cỡ 350 × 470; mọi tiêu chí của F2, F6, F8, F9 vẫn có test xanh.
    - Dòng F2, F9 trong REQUIREMENTS đã sửa theo bảng của F13; không còn `DropdownButton` trong `lib/`.
    - ST-F13-03 chuyển sang `Áp dụng` và được dời lên mục 6; mọi ca ghi "dropdown" hoặc danh sách có thanh cuộn được sửa cho khớp.
    - Test end-to-end chọn loại tiền qua bảng mới và chạy xanh.
    - UI_GUIDELINES, ARCHITECTURE, USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F2-01, ST-F9-02, ST-F13-04, ST-F13-03, ST-F6-01 — đạt cả 5 (2026-12-26)
- [x] **B44 — Phát hành 1.3.0** · `/release 1.3.0`
  - [x] Đồng bộ tài liệu (`doc-writer`), audit toàn bộ (`auditor`), end-to-end, build và đóng gói.
  - [x] **người dùng** — Smoke test: chạy toàn bộ ca đang áp dụng của [MANUAL_TEST.md](MANUAL_TEST.md) (lúc đó gồm cả các ca `ST-F13-*`) trên bản giải nén từ file zip. — đạt 26/26 (2026-12-27)
  - [x] Smoke đạt: `/release tag`.
- [x] **B45 — Thêm bước mockup bấm được vào `/requirement`** · thiết kế
  - Vì sao: F13 đã chọn hướng từ ba mockup trước khi viết yêu cầu, nhưng quy trình chưa ghi bước này. Phác thảo ASCII của mục 3.3a đủ để chọn bố cục, không cho thấy màu, độ mờ hay thao tác.
  - Khi nào: yêu cầu thêm màn hình, đổi phong cách, hoặc có luồng nhiều bước. Thay đổi giao diện nhỏ hơn vẫn dùng phác thảo ASCII ở 3.3a; người dùng không thấy khác thì bỏ qua.
  - Chạy trong `/requirement`, trước khi viết tiêu chí chấp nhận: 2–3 mockup HTML bấm được, người dùng chọn một. Luồng nhiều bước thì kèm một sơ đồ luồng. Không dùng Figma.
  - Mockup phải có đủ: bình thường, đang tải, lỗi, chưa có dữ liệu, dữ liệu cũ, và mọi cỡ bố cục, kể cả cửa sổ tối thiểu; trạng thái nào không áp dụng thì ghi rõ. Mockup F13 thiếu cảnh lỗi ở ba hàng và cỡ Vừa nên `ui-designer` phải tự quyết sau.
  - Mockup chỉ minh họa; REQUIREMENTS là chuẩn khi lệch. Màu và tương phản vẫn do `ui-designer` đo lại.
  - Lưu bản được chọn vào `docs/design/mockups/` và dẫn link từ dòng `F..`, theo cách đặt tên ở [design/README.md](design/README.md). Mockup hướng A của F13 đã nằm ở đó.
  - Cập nhật skill `/requirement` (kể cả mục "Không làm", để không mâu thuẫn với việc vẽ mockup), WORKFLOW (giai đoạn 1 và 3.3a), `ui-designer` (đọc mockup đã chọn), bảng tài liệu trong CLAUDE.md.
  - Xong khi: các file trên thống nhất về điều kiện, thứ tự và nơi lưu; yêu cầu không đụng giao diện vẫn đi theo luồng cũ; mockup F13 mở được từ repo không cần mạng; cổng xanh.
- [x] **B46 — `tester` viết integration test song song với `implementer`** · thiết kế
  - Vì sao: hiện `tester` chỉ bắt đầu khi code đã xong. Viết từ REQUIREMENTS ngay sau khi chốt thiết kế thì yêu cầu mơ hồ lộ ra trước khi có code, và `tester` không thể bị code có sẵn dẫn dắt.
  - Chỉ cho mục `thiết kế + cài đặt`, bắt đầu khi không còn điểm nào chờ người dùng quyết. Unit test và widget test vẫn do `implementer` viết trước code.
  - `designer` ghi thêm mục "Điểm chạm cho test" trong bản thiết kế: tên widget, chữ ký công khai và helper mà test cần để tìm phần tử. `tester` chỉ được đọc mục đó, không đọc phần còn lại.
  - `tester` làm trong git worktree riêng, để test còn đỏ không làm đỏ `tool/check.sh` của `implementer`. Khi `implementer` đã commit, `tester` ghép test vào cây chính, chạy, sửa lỗi của chính test, rồi kết luận `ĐẠT`, `CODE SAI` hoặc `YÊU CẦU MƠ HỒ` như hiện nay.
  - Phải quyết trong thiết kế: ai tạo và dọn worktree; `YÊU CẦU MƠ HỒ` báo giữa chừng thì `implementer` dừng hay làm tiếp; "Điểm chạm" đổi lúc cài đặt thì báo `tester` thế nào.
  - Cập nhật WORKFLOW (giai đoạn 4, 5 và mục 3.5), skill `/next-item` (kể cả quy tắc "Agent chạy lần lượt, không song song"), agent `designer`, `tester`, `implementer`, mẫu ở [design/README.md](design/README.md), TESTING nếu quy tắc viết test đổi.
  - Xong khi: các file trên thống nhất về thứ tự, nơi làm việc và thứ `tester` được đọc; mục `cài đặt` và `cơ học` vẫn đi theo luồng cũ; đã thử tạo worktree, ghép test và dọn worktree một lần trên máy này; cổng xanh.

</details>

### Đang mở

- [x] **B53 — F15: Ghi log ra file** · thiết kế + cài đặt · cần architect
  - Phần nền: chỗ ghi log, và hai nguồn đầu tiên là lần mở app và lỗi không ai bắt. Người dùng đã đồng ý (2026-12-27): `AppLogger` truyền qua constructor, không gọi static; dùng lại `package:file`; không dùng `path_provider`, `shared_preferences`. `architect` quyết dùng package `logger` hay tự viết một lớp nhỏ, và cách lấy phiên bản app; thư mục log truyền từ ngoài vào để sau này thêm được Android.
  - Xong khi:
    - Tiêu chí "Chỗ lưu", "Sang file mới khi app đang mở", "Dạng dòng", "Giữ 5 ngày", "Tổng tối đa 50 MB", "Không làm hỏng app" của F15 có test xanh, kể cả hai lần mở trong cùng một giây, qua nửa đêm, file vừa chạm 10 MB, tổng vừa chạm 50 MB và việc ghi bị treo.
    - Trong "Ghi những gì": dòng đầu của file và lỗi không ai bắt có test xanh. Trong "Không ghi": việc thay đường dẫn `%LOCALAPPDATA%` có test xanh. Bản debug vẫn in lỗi không ai bắt ra console như trước.
    - Dòng Bảo mật ở REQUIREMENTS mục 3 đã sửa theo bảng của F15. Quyết định "không có logging" được thay ở mọi chỗ đang ghi: ARCHITECTURE (tech stack, mục 5, mục 7), CONVENTIONS, AUDIT_CHECKLIST.
    - ST-F15-03, ST-F15-04 chuyển sang `Áp dụng` và được dời lên mục 6.
    - USER_MANUAL (cách tìm file log, lời nhắc trước khi gửi, câu "Ứng dụng có lưu hay gửi dữ liệu gì của tôi không?", phần gỡ bỏ) và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F6-01, ST-F15-03, ST-F15-04 — đạt cả 3 (2026-12-28)
- [x] **B54 — F15: Ghi lần tải giá và lỗi gốc vào log** · thiết kế + cài đặt · cần architect
  - Hai data source đang bỏ lỗi gốc khi đổi sang exception của app. Đổi cách xử lý lỗi nên `architect` quyết ghi ở lớp nào; quy tắc "UI chỉ hiện `Failure.message`" giữ nguyên.
  - Xong khi:
    - Phần còn lại của "Ghi những gì" và "Không ghi" trong F15 có test xanh: mỗi dòng ở bảng lỗi của ARCHITECTURE mục 5 cho ra lỗi gốc trong log; phản hồi không dùng được cho ra đúng 200 ký tự đầu; mỗi dòng đúng mức đã chia trong F15; state chỉ ghi tên. Các dòng `DEBUG` để B55.
    - Mỗi lỗi gốc được ghi một lần, không lặp lại ở lớp khác. Mọi câu lỗi của F5 không đổi, có test.
    - ST-F15-01, ST-F15-02 chuyển sang `Áp dụng` và được dời lên mục 6.
    - ARCHITECTURE, USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F8-02, ST-F15-01, ST-F15-02 — đạt cả 3 (2026-12-28); ST-F15-03, ST-F15-04 người dùng chọn không chạy lại ở mục này (đã đạt ở B53)
- [x] **B55 — F16: Mức log, lưu và đọc mức đã chọn** · thiết kế + cài đặt · cần architect
  - Phần không nhìn thấy. ARCHITECTURE mục 8 (dòng "Lưu thêm một thiết lập không thuộc việc xem giá") đã định trước là phải tách thiết lập ra khỏi `CoinRateRepository`; `architect` quyết chỗ đặt, để F14 dùng lại.
  - Xong khi:
    - Tiêu chí "Mỗi mức ghi gì", "Dòng đổi mức", "Nhớ mức", "Console" của F16 và các dòng `DEBUG` của F15 có test xanh. App chưa có chỗ chọn mức nên file và console vẫn chạy ở `Info`.
    - File `local_store.json` do 1.3.0 ghi ra vẫn đọc được loại tiền và giá; lưu mức log không làm mất chúng và ngược lại, có test. Tiêu chí của F6, F7 vẫn có test xanh.
    - Dòng Bảo mật ở REQUIREMENTS mục 3 đã sửa theo bảng của F16; ARCHITECTURE đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F7-01, ST-F15-01, ST-F6-01, ST-F15-04 — đạt cả 4 (2026-12-28)
- [x] **B58 — F17: Log ghi vị trí trong mã nguồn, console có màu theo mức** · thiết kế + cài đặt · cần architect
  - Đổi dạng của mọi dòng log nên làm trước B56. Đã thử ngày 2026-12-28: chương trình Dart biên dịch AOT vẫn có tên file, số dòng và hàm trong stack trace; chưa thử trên bản release của app.
  - Xong khi:
    - Mọi tiêu chí của F17 có test xanh, gồm cả bốn mức, dòng đổi state, dòng đọc và ghi `local_store.json`, lỗi không ai bắt (có và không có dòng của app trong stack trace, không có stack trace) và sự kiện xảy ra trước khi log khởi động. Mọi tiêu chí khác của F15, F16 đã có test vẫn xanh.
    - Đã chạy bản build release trên máy này và thấy vị trí đúng trong file log; đã chạy `fvm flutter run -d windows` và thấy màu trên terminal, hoặc ghi rõ phần màu để người dùng kiểm bằng ST-F17-02.
    - Các dòng F15 (Dạng dòng) và F16 (Console) trong REQUIREMENTS đã sửa theo bảng của F17.
    - ST-F17-01, ST-F17-02 chuyển sang `Áp dụng` và được dời lên mục 6.
    - ARCHITECTURE, CONVENTIONS nếu cách gọi log đổi, USER_MANUAL (log ghi những gì) và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F15-01, ST-F15-02, ST-F17-01, ST-F17-02, ST-F15-04 — đạt cả 5 (2026-12-29)
- [x] **B56 — F16: Nút cài đặt, bảng `Settings` và bảng mức log của console** · thiết kế + cài đặt · cần architect
  - Mở File Explorer từ app là loại hạ tầng mới: `architect` quyết cách làm, không thêm plugin native khi chưa hỏi người dùng.
  - Xong khi:
    - Các tiêu chí còn lại của F16 có test xanh ở cả ba cỡ bố cục, kể cả 350 × 470 có thông báo lỗi; mọi tiêu chí của F8, F10, F11, F13 vẫn có test xanh.
    - Các dòng F11 và F13 (Kính) trong REQUIREMENTS đã sửa theo bảng của F16.
    - ST-F16-01 tới ST-F16-05 chuyển sang `Áp dụng` và được dời lên mục 6. Các ca cũ lệch với giao diện mới được sửa, ít nhất ST-F11-01, ST-F13-01 và ST-F13-02 (chưa kể nút cài đặt).
    - UI_GUIDELINES, ARCHITECTURE, USER_MANUAL (cách bật `Debug` và lấy file log khi báo lỗi; không nhắc tới `Ctrl + Shift + L`) và CHANGELOG đã cập nhật; phím tắt cho dev được ghi ở ARCHITECTURE; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F16-01, ST-F16-02, ST-F16-03, ST-F16-04, ST-F16-05 — đạt cả 5 (2026-12-29)
- [x] **B60 — F18: Tối nền phía sau bảng `Settings` và `Console log level`, đổi màu câu mô tả mức log** · cài đặt
  - Làm trước B49 để bộ màu Sáng tính luôn lớp phủ. Đổi một quyết định của bản thiết kế B56 (phần còn lại của cửa sổ không tối đi).
  - Xong khi:
    - Mọi tiêu chí của F18, trừ ý "Bản Sáng" (thuộc B49), có test xanh ở cả hai bảng và cả ba cỡ bố cục, kể cả 350 × 470 có thông báo lỗi; có test giữ việc bảng chọn loại tiền không làm tối nền. Mọi tiêu chí của F13 và F16 vẫn có test xanh.
    - Dòng "Bản Tối" của F14 đã sửa theo bảng của F18.
    - ST-F18-01 chuyển sang `Áp dụng` và được dời lên mục 6; ST-F16-05 thao tác 2 nói thêm nền tối đi khi bảng hiện và sáng lại khi bảng ẩn.
    - UI_GUIDELINES (lớp phủ, màu câu mô tả, tương phản đo lại) và CHANGELOG đã cập nhật, ARCHITECTURE và USER_MANUAL nếu có chỗ lệch; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F16-01, ST-F16-05, ST-F18-01 — đạt cả 3 (2026-12-29)
- [x] **B61 — F18: Câu mô tả mức log có màu theo mức** · cài đặt
  - Làm trước B49 để bộ màu Sáng tính luôn các màu này. `ui-designer` đo và chốt mã đỏ của `Error`; các màu khác đã chốt trong F18.
  - Xong khi:
    - Ý "Câu mô tả mức log" của F18 có test xanh ở cả hai bảng và cả năm mức, kể cả màu đổi ngay khi đổi mức và ngăn, nhãn, giá trị giữ màu cũ; câu của cả năm mức từ 4,5:1 trở lên. Mọi tiêu chí khác của F13, F16 và F18 vẫn có test xanh.
    - ST-F18-02 chuyển sang `Áp dụng` và được dời lên mục 6; ST-F18-01 thao tác 2 (đang ghi câu mô tả xám ở cả năm mức) bỏ đi hoặc sửa theo.
    - UI_GUIDELINES (màu theo mức, tương phản), CHANGELOG, ARCHITECTURE và USER_MANUAL nếu có chỗ lệch đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F16-05, ST-F18-01, ST-F18-02 — đạt cả 3 (2026-12-29)
- [x] **B48 — F14: Lưu và đọc giao diện đã chọn** · thiết kế + cài đặt · cần architect
  - Phần không nhìn thấy: lưu, đọc một trong ba lựa chọn và quy tắc mặc định. Dùng lại chỗ lưu thiết lập đã tách ở B55.
  - Xong khi:
    - Lưu rồi đọc lại ra đúng lựa chọn. Chưa lưu, giá trị lạ, sai kiểu hoặc đọc lỗi đều ra `System`; lưu lỗi không ném ra ngoài. Mỗi nhánh một test.
    - File `local_store.json` do 1.3.0 ghi ra vẫn đọc được loại tiền và giá; lưu giao diện không làm mất chúng và mức log, và ngược lại, có test.
    - Tiêu chí của F6, F7 vẫn có test xanh; app chạy y như trước. Dòng Bảo mật ở REQUIREMENTS mục 3 đã sửa theo bảng của F14.
    - ARCHITECTURE đã cập nhật; cổng xanh.
- [x] **B49 — F14: Bộ màu Sáng** · thiết kế + cài đặt
  - Mọi widget lấy màu theo giao diện đang dùng thay vì ghi cứng màu Dracula; thêm bộ màu Alucard. App vẫn luôn chạy bản Tối tới B50; bản Sáng chỉ dựng trong test. `ui-designer` chốt và đo từng màu.
  - Xong khi:
    - Tiêu chí "Bản Sáng" của F14 có test xanh ở cả ba cỡ bố cục, kể cả tương phản trên kính với chỗ tối nhất phía sau, ở các trạng thái bình thường, đang tải, lỗi, chưa có dữ liệu, dữ liệu cũ và bảng chọn đang mở.
    - Ý "Bản Sáng" của F18 có test xanh ở cả hai bảng; dòng "Bản Sáng" của F14 đã sửa theo bảng của F18.
    - Mọi màu của bản Tối không đổi, có test; app chạy y như 1.3.0.
    - Các dòng F12 và F13 (Màu) trong REQUIREMENTS đã sửa theo bảng của F14; UI_GUIDELINES có cả hai bộ màu; ARCHITECTURE đã cập nhật; cổng xanh.
- [x] **B50 — F14: Công tắc giao diện, nhớ và theo hệ thống** · thiết kế + cài đặt · cần architect
  - Xong khi:
    - Tiêu chí "Công tắc", "Bàn phím và trình đọc màn hình", "Theo hệ thống", "Nhớ lựa chọn", "Độc lập với việc tải giá" của F14 có test xanh, kể cả bảng `Settings` ở 350 × 470; mọi tiêu chí của F8, F10, F11, F13, F16 vẫn có test xanh.
    - Dòng F13 (Cố ý không làm) trong REQUIREMENTS đã sửa theo bảng của F14.
    - ST-F14-04 chuyển sang `Áp dụng` và được dời lên mục 6. Các ca cũ lệch với giao diện mới được sửa, ít nhất ST-F13-01 (ghi "Nền tối") và ST-F16-01 (chưa kể phần `Theme`).
    - UI_GUIDELINES, ARCHITECTURE, USER_MANUAL (đang ghi "chỉ có nền tối") và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F13-01, ST-F16-01, ST-F16-04, ST-F14-04, ST-F6-01 — đạt cả 5 (2026-12-30)
- [x] **B51 — F14: Thanh tiêu đề Windows** · thiết kế + cài đặt · cần architect
  - Thanh tiêu đề hiện chỉ theo chế độ của Windows (`UpdateTheme` trong `windows/runner/win32_window.cpp`). Sửa `windows/` phải hỏi người dùng (CLAUDE.md).
  - Xong khi:
    - Tiêu chí "Thanh tiêu đề Windows" của F14 đạt. Phần Dart có test xanh; phần nằm trong runner kiểm bằng ST-F14-01, ST-F14-02, ST-F14-03.
    - `cd <đường dẫn tuyệt đối của project> && fvm.bat flutter build windows --debug` thành công.
    - ST-F14-01, ST-F14-02, ST-F14-03 chuyển sang `Áp dụng` và được dời lên mục 6.
    - UI_GUIDELINES, ARCHITECTURE, USER_MANUAL và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F11-01, ST-F14-01, ST-F14-02, ST-F14-03 — đạt cả 4 (2026-12-30)
- [x] **B52 — Phát hành 1.4.0** · `/release 1.4.0`
  - [x] Đồng bộ tài liệu (`doc-writer`), audit toàn bộ (`auditor`), end-to-end, build và đóng gói.
  - [x] **người dùng** — Smoke test: chạy toàn bộ ca đang áp dụng của [MANUAL_TEST.md](MANUAL_TEST.md) (lúc đó gồm cả các ca `ST-F14-*`, `ST-F15-*`, `ST-F16-*`, `ST-F17-*` và `ST-F18-*`) trên bản giải nén từ file zip. — đạt 43/43 (2026-12-31)
  - [x] Smoke đạt: `/release tag`.
- [x] **B12 — Rút template cho các app khác vào `docs/` ở gốc repo: thiết kế chung và phần quy trình** · thiết kế
  - Người dùng chốt ngày 2026-12-31:
    - Template là bộ file chép dùng ngay, có chỗ trống (ví dụ `<app_name>`), kèm một file hướng dẫn.
    - Chỉ file hướng dẫn có hai bản Anh–Việt; các file để chép chỉ có tiếng Việt. Ghi ngoại lệ này vào `CLAUDE.md` và `CLAUDE_vi.md` ở gốc repo.
    - Tách hai mục: mục này làm thiết kế chung cho cả template và phần quy trình; phần kỹ thuật Flutter ở B63.
    - `ui-designer` (B40) vào template không cần nhãn "thử nghiệm": đã dùng thật qua 1.3.0 và 1.4.0.
  - Gồm bộ tài liệu trong `docs/`, `CLAUDE.md`, và `.claude/` (agent, skill, hook) đã được dùng thật qua ít nhất một bản phát hành.
  - Phạm vi: chỉ cho các app Flutter trong repo này, không làm bản cho mọi loại app.
  - Phần **quy trình**: backlog, vai trò, lệnh, mẫu debug log và bản thiết kế, LESSONS, quy ước commit. Không chứa chi tiết riêng của Flutter hay bitcoin_ticker; chỗ cần kỹ thuật thì dẫn sang phần kỹ thuật. Sau này cần cho loại app khác thì chỉ viết lại phần kỹ thuật.
  - Cố ý không làm: áp dụng vào app thật, bản gọn cho portfolio, bản cho web gia phả, đóng gói plugin.
  - Xong khi:
    - Bản thiết kế liệt kê mọi file của template (cả hai phần), nguồn của từng file, thuộc phần nào, và danh sách chỗ trống.
    - `grep -rniE "bitcoin|coingecko|flutter|dart|fvm"` trên thư mục phần quy trình không có kết quả.
    - Chép phần quy trình vào một thư mục git tạm ngoài repo, chỉ làm theo file hướng dẫn: không còn chỗ trống chưa điền, và hook chặn được `git commit` khi `tool/check.sh` (bản giả) đỏ, cho qua khi xanh.
    - Hai bản của file hướng dẫn khớp nhau; mọi link tương đối trong template trỏ tới file có thật sau khi chép (link sang file của B63 thì liệt kê trong bản thiết kế); cổng xanh.
- [ ] **B63 — Template cho các app khác: phần kỹ thuật Flutter** · cài đặt · làm sau B12, theo bản thiết kế của B12
  - Gồm `tool/check*`, `tool/release.sh`, ARCHITECTURE, CONVENTIONS, TESTING, mục kỹ thuật của checklist audit. Chỉ file hướng dẫn có hai bản, như B12; danh sách đủ file: mục 2 của bản thiết kế B12.
  - Xong khi:
    - Phần nào chỉ cho Windows desktop thì ghi rõ ngay tại chỗ.
    - Phần kiến trúc dẫn tới `docs/flutter-clean-architecture-template.md` ở gốc repo, không chép lại nội dung.
    - Chép cả hai phần vào một app Flutter mới tạo ngoài repo, chỉ làm theo file hướng dẫn: không còn chỗ trống chưa điền, `bash tool/check.sh` xanh, hook chặn được `git commit` khi cố ý làm một test đỏ, và không link tương đối nào hỏng.
    - Hai bản của file hướng dẫn khớp nhau; cổng xanh.

Tiêu chí chấp nhận của F6–F8, F12–F18: xem bảng ở REQUIREMENTS.md mục 2.

## Phát hiện review

<details>
<summary>Đã xong: B21, B22, B23, B24, B25, B26, B27, B28, B29, B30, B31, B32, B33, B34, B35, B36, B37, B39, B47</summary>

- [x] **B21 — Bổ sung integration test sau review B13** · cài đặt
  - Thêm bài "Refresh tải lại giá" vào `test/integration/price_flow_test.dart` (đổi phản hồi của `MockClient` rồi bấm tooltip `Refresh`), để nhóm `F1-F5 price flow` phủ cả F4.
  - Bài 429 khẳng định thêm `find.textContaining('429')` không tìm thấy gì (F5: không hiện status code).
  - Tách độ phủ thành hai báo cáo (người dùng đã đồng ý sửa `tool/check*` cho mục này, 2026-12-22):
    - Unit + widget (mọi thứ trong `test/` trừ `test/integration/`): giữ ngưỡng 90% cho domain + data như hiện nay.
    - Integration (`test/integration/`): ghi ra file lcov riêng, ngưỡng 70% cho domain + data. Lúc chốt (sau B13) số đo là 75,9% (44/58 dòng); ngưỡng thấp hơn unit vì nhánh lỗi chi tiết thuộc về unit test. Cả hai ngưỡng đều chặn cổng.
    - `tool/check.sh` in rõ hai dòng, có nhãn, để không nhầm số nào thuộc tầng nào.
  - Xong khi: hai khẳng định mới xanh và đã thấy đỏ khi cố ý làm sai; xoá tạm một unit test của nhánh 429 thì độ phủ unit + widget giảm, dù integration test vẫn chạy qua nhánh đó; bỏ tạm bài integration cho tới khi độ phủ integration xuống dưới 70% thì cổng đỏ; TESTING.md mục 7 và mục 8 mô tả hai báo cáo; cổng xanh.
- [x] **B22 — Làm cổng độ phủ chắc hơn sau review B21** · cài đặt · sửa `tool/check_coverage.dart`, phải hỏi người dùng trước
  - Số đo dao động: `GetCoinRatesParams.empty()` (`get_coin_rates.dart:20`) chỉ được gọi dạng `const` trong test, nên lcov lúc thì ghi có chạy, lúc thì không (98,3% hoặc 100%). Bỏ constructor này khỏi `lib/`, và trong test dùng `const GetCoinRatesParams(cryptos: [], currency: '')`. Ghi bài học vào LESSONS.md: constructor chỉ được gọi dạng const không ổn định với độ phủ dòng.
  - `check_coverage.dart`: ngưỡng chỉ nhận số hữu hạn trong khoảng 0..100, đường dẫn rỗng thì thoát mã 64 (hiện tại `NaN` cho qua cổng, `-5` được nhận). Nhận đường dẫn lcov tuyệt đối, hoặc ghi rõ trong Usage là đường dẫn tính từ gốc project.
  - TESTING.md mục 8: ghi lệnh cụ thể để đo lại riêng phần unit + widget (danh sách file từ `find`, bỏ `test/integration/`). Mục 7: sửa lời giải thích về `? :` cho đúng với dữ liệu lcov (hai nhánh chỉ là hằng nên không có điểm đo; dòng điều kiện được đo, và ca 503 cũng chạy qua dòng đó). Mục 4: thêm luồng Refresh.
  - Xong khi: chạy cổng 5 lần liên tiếp (xen với `flutter test test/integration`) đều ra unit + widget 100%; ngưỡng `NaN`, `-5`, `101` và đường dẫn rỗng thoát mã 64; cổng xanh.
- [x] **B23 — Đồng bộ tài liệu với cổng hai báo cáo độ phủ** · cơ học
  - README.md dòng 26, REQUIREMENTS.md mục 4 (dòng 100): mô tả hai lần chạy test, ngưỡng 90% cho unit + widget và 70% cho integration.
  - AUDIT_CHECKLIST.md 7.3: đọc từ `coverage/unit_widget.lcov.info` và `coverage/integration.lcov.info`, thay cho `coverage/lcov.info`.
  - ARCHITECTURE.md dòng 221: "file lcov của báo cáo" thay cho "`lcov.info`".
  - Review B17: `docs/design/B17-lock-currency-picker.md` dòng test 2 ghi `pump()` + `pump(const Duration(seconds: 1))` thay cho `pumpAndSettle`, kèm lý do thanh tiến trình không dừng; BACKLOG giai đoạn 1c sửa câu "ca kiểm thử thủ công nằm ở MANUAL_TEST.md mục 7" (ca đã xong thì ở mục 6); LESSONS.md thêm bài học: `pumpAndSettle` hết giờ khi màn hình có `LinearProgressIndicator` chạy vô hạn.
  - README.md và CLAUDE.md, khối "Lệnh" (review B15): thêm dòng `bash tool/release.sh <phiên bản>`.
  - ARCHITECTURE.md mục 7, dòng "End-to-end bằng `integration_test`" (review B24): cột Lý do chỉ giữ ý cần mạng thật qua proxy, có thể bị 429; bỏ lệnh chạy và quy tắc `tearDown`, vì hai thứ đó đã có ở TESTING.md mục 5.
  - Xong khi: `grep -rn "lcov.info" docs README.md` chỉ còn tên file mới; cổng xanh.
- [x] **B24 — Hoàn thiện end-to-end sau review B14** · cài đặt
  - `integration_test/app_test.dart`: thêm `tearDown` gọi `sl.reset()`, để bài thứ hai trong cùng file gọi `app.main()` không bị ném lỗi `Type Client is already registered inside GetIt`. TESTING.md mục 5 ghi rõ quy tắc này cho `tester`.
  - ARCHITECTURE.md dòng 17: tách rõ hai con số, ví dụ "48 test trong cổng (...); 1 test end-to-end ngoài cổng (`integration_test/`)". Con số trong cổng phải khớp với số `tool/check.sh` in ra.
  - ARCHITECTURE.md mục 7: thêm dòng quyết định "End-to-end bằng `integration_test`, ngoài `tool/check.sh`". Lý do: cần mạng thật qua proxy và có thể bị 429. Phương án đã loại: chạy trong cổng (đỏ ngẫu nhiên, chặn commit).
  - Xong khi: thêm tạm một bài thứ hai gọi `app.main()` thì cả hai bài đều xanh, rồi bỏ bài tạm; `fvm flutter test integration_test -d windows` xanh; cổng xanh.
- [x] **B25 — Làm `tool/release.sh` an toàn hơn sau review B15** · cài đặt
  - Không ghi đè bản đã phát hành: nếu đã có tag `bitcoin_ticker-v<phiên bản>` (`git rev-parse -q --verify refs/tags/...`) thì dừng trước khi build. Script chỉ đọc git, vẫn không commit, không tag.
  - Không để lại zip dở dang: nén ra `<zip>.partial`, khi tar xong mới `mv -f` sang tên thật; không xoá zip cũ trước khi có zip mới.
  - Phiên bản tham số phải khớp `version:` trong `pubspec.yaml` (so phần trước `+`). Không khớp thì dừng trước khi build, không sửa pubspec.
  - Xoá `build/windows/x64/runner/Release/` trước khi build, để file còn sót từ lần build trước không lọt vào zip.
  - Xong khi: `bash tool/release.sh 1.0.0` dừng vì đã có tag và `dist/bitcoin_ticker-1.0.0-windows.zip` vẫn đúng 11.687.020 byte; phiên bản lệch pubspec thì dừng; tar lỗi (giả lập) thì không còn file zip dở mang tên chuẩn; cổng xanh.
- [x] **B26 — Rào chắn tag của `tool/release.sh` không được lặng lẽ cho qua (review B25)** · cài đặt
  - `git rev-parse -q --verify refs/tags/...` trả 0 thì dừng vì đã có tag; trả 1 thì đi tiếp; mã khác (không phải repo git, `dubious ownership`, không có `git` trên PATH) thì dừng với `cannot check git tags`.
  - Đặt `trap` ngay sau `mktemp -d` (gán `zip` và `partial` trước), để `mkdir -p dist` lỗi không để lại thư mục tạm.
  - Xong khi: trên bản sao trong scratchpad, chạy ngoài repo git và chạy khi không có `git` trên PATH đều dừng trước khi build, zip cũ còn nguyên; cổng xanh.
- [x] **B27 — Làm chặt integration test F9 sau review B17** · cài đặt
  - `test/integration/currency_picker_flow_test.dart`: bài `greys out the picker and keeps showing the currency being loaded after the user picks another currency` chỉ khẳng định nút loại tiền bị khoá (`onPressed == null`), không kiểm việc làm mờ. Đổi tên cho khớp ("locks" thay cho "greys out"). Không thêm khẳng định về độ mờ: widget test `greys out the picker and keeps showing the currency being loaded` (`price_screen_test.dart`) đã giữ `Opacity` 0,45 của nút loại tiền và Refresh.
  - Cùng file, bài `does not open the currency list when the user taps the picker while loading`: cú bấm nút loại tiền đang khoá (`tester.tap(picker, warnIfMissed: false)`) bỏ `warnIfMissed: false`, hoặc ghi comment vì sao cần.
  - Xong khi: `grep -n "greys out" test/integration/currency_picker_flow_test.dart` không còn kết quả; `warnIfMissed: false` trong file đó đã bỏ hoặc có comment; cổng xanh.
- [x] **B28 — Sửa số test trong bản thiết kế B18 (review B18)** · cơ học
  - `docs/design/B18-hide-stale-error-single-load.md`, bảng "Thay đổi theo lớp": "test 3–5" thay cho "test 3–6" (test 6 đã bỏ, bảng "Test cần viết" của cùng file ghi 3–5).
  - Đã bỏ khỏi mục (2026-12-27, B47): số test ở ARCHITECTURE mục 1 (đã khớp cổng); cụm "(không tự ẩn theo thời gian)" ở ARCHITECTURE mục 9 (nay đúng: widget test `keeps the error while no load starts`); bài integration tải loại tiền khác trong lúc đang tải (câu chặn do test cubit `does not call the use case again while a request is running` giữ: nới câu chặn như mục cũ mô tả thì nó đỏ; thao tác bấm Retry trên thanh lỗi đang trượt ra không còn, từ F13 bảng chọn che thanh lỗi).
  - Xong khi: `grep -n "3–6" docs/design/B18-hide-stale-error-single-load.md` không còn kết quả; cổng xanh.
- [x] **B29 — Sắp lại thứ tự ca kiểm thử thủ công theo trạng thái mạng** · cơ học
  - MANUAL_TEST.md mục 5: thêm câu giải thích bảng xếp theo thứ tự chạy smoke test, gom theo trạng thái mạng, không theo mã ca (mã không đổi, không dùng lại); thêm cột **Mạng** (`có` / `tắt`) cho mọi ca.
  - Cụm tắt mạng chỉ tắt mạng một lần, thứ tự: ST-F5-01 → ST-F9-02 → ST-F10-01 → ST-F4-02 (ca cuối bật mạng lại trong thao tác). Mục 6 đổi theo đúng thứ tự đó.
  - Dòng "Sau ca này" của ST-F5-01, ST-F9-02, ST-F10-01: khi chạy smoke thì giữ mạng tắt cho ca kế tiếp; khi chạy riêng (sanity) thì bật mạng lại. Điều kiện trước của ST-F9-02 và ST-F10-01: "đang chọn `USD`" (thẻ hiện giá hoặc `?` đều được), để mỗi ca vẫn tự đủ.
  - Không đổi thao tác, kết quả mong đợi, ưu tiên hay mã của ca nào.
  - Xong khi: chạy theo bảng thì mạng chỉ tắt một lần và bật một lần; điều kiện trước của mỗi ca khớp trạng thái ca trước để lại (kể cả ST-F1-03 sau cụm); cổng xanh.
- [x] **B30 — Hoàn thiện tài liệu và integration test sau review B19** · cài đặt · nên làm trước B20
  - ARCHITECTURE.md mục 1: số test khớp output của `tool/check.sh` (lúc review: 54 unit + widget, 27 integration).
  - TESTING.md mục 3: câu "hiện chỉ có nhóm F11 trong `price_screen_test.dart`" thêm `test/integration/min_window_size_flow_test.dart`.
  - `test/integration/min_window_size_flow_test.dart`: đọc hằng bằng đúng regex của widget test (`^constexpr int <tên> = (\d+);$`, `multiLine`, khớp đúng một lần, không thì `fail`); bỏ fallback `C:\Windows` khi thiếu `WINDIR`, thiếu thì `fail` (TESTING mục 3).
  - ARCHITECTURE.md mục 4 (gạch `CustomScrollView`) và bản thiết kế B19 (Luồng bước 6): sửa câu "lưới an toàn khi màn hình nhỏ hơn cỡ đó". Trên Windows cửa sổ không nhỏ hơn mức tối thiểu; màn hình nhỏ hơn thì cửa sổ vượt ra ngoài. Cuộn được giữ cho cỡ nhỏ trong test và khi cỡ chữ Windows lớn hơn 100%.
  - CHANGELOG.md, dòng quy tắc nhóm: thêm "Giới hạn đã biết" vào danh sách nhóm, để `/release` và `doc-writer` mang nhóm này sang release note.
  - ~~Báo vai trò `requirement`: ST-F11-01 bước 3 và ví dụ trong F11 dùng `RUB` thay cho `IDR`.~~ Người dùng duyệt, đã sửa ngày 2026-12-23.
  - Xong khi: thêm tạm dòng comment `// constexpr int kMinClientWidth = 340;` vào runner thì cả widget test lẫn integration test vẫn xanh (đọc ra 350); thêm tạm một dòng thật trùng `constexpr int kMinClientWidth = 340;` thì cả hai đều `fail`; hoàn tác; cổng xanh.
- [x] **B31 — Ghi đúng rằng cả hai tầng test F11 đọc runner và font** · cài đặt · từ review B30, không chặn B20
  - `windows/runner/flutter_window.cpp` dòng ~12: comment "The widget tests read these two lines" nêu cả widget lẫn integration test F11, và nói hai dòng hằng phải viết sát đầu dòng, mỗi hằng một dòng, không trùng. Sửa `windows/` phải hỏi người dùng (CLAUDE.md).
  - `docs/design/B19-minimum-window-size.md`: dòng 10 "Widget test đọc thẳng hai hằng này từ file" và dòng 26 (bảng "Thay đổi theo lớp", dòng runner Windows) "widget test đọc hai dòng này" đều nêu test F11 gồm cả widget lẫn integration. ARCHITECTURE mục 7 đã ghi đúng.
  - `test/helpers/segoe_ui.dart` (`loadSegoeUi`): thiếu `WINDIR` thì `fail` với thông điệp nêu `WINDIR`, thay vì báo "Segoe UI not found at null\Fonts\…".
  - Xong khi: `grep -n -i "widget test đọc" docs/design/B19-minimum-window-size.md` không còn kết quả; chạy một test dùng `loadSegoeUi` với `WINDIR` rỗng thì `fail` với thông điệp nêu `WINDIR`; `git diff` của runner chỉ đổi comment; cổng xanh và `cd <đường dẫn tuyệt đối của project> && fvm.bat flutter build windows --debug` thành công.
- [x] **B32 — Đóng các phát hiện Low của audit 2026-12-23** (3.7, 4.1, 5.3, 6.2, 7.3, 9.1) · cài đặt · không chặn B20
  - MANUAL_TEST.md ST-F1-03 thao tác 2 (6.2): kết quả mong đợi đổi thành "Thanh chọn loại tiền nằm trọn trong cửa sổ; màn hình không có thanh cuộn. Danh sách mở ra (có thanh cuộn riêng) và chọn được". Danh sách mở ra ở mọi cỡ cửa sổ dưới khoảng 1100 px đều cuộn, và `DropdownButton` luôn hiện thanh cuộn (`thumbVisibility: true`). Nên làm trước smoke 1.1.0; không kịp thì khi giao smoke, dặn người dùng đọc ca theo nghĩa này. Báo vai trò `requirement`, người dùng duyệt.
  - `coin_rates_cubit_test.dart` (5.3): thêm `blocTest` giữ response bằng `Completer`, gọi `close()`, rồi trả lời; khẳng định chỉ có `[CoinRatesLoading]` và không có lỗi.
  - `coin_rate_remote_data_source_test.dart` (4.1): thêm test `MockClient` ném `SocketException` thì ra `NetworkException('No internet connection')`. AUDIT_CHECKLIST.md "Quyết định có chủ đích", dòng `ConnectionChecker`: ghi rằng `IOClient` của `http` ≥ 1.0 gói `SocketException` thành `ClientException`, còn nhánh `SocketException` chỉ để phòng client khác.
  - TESTING.md mục 7 (7.3): ghi rằng độ phủ dòng không thấy các nhánh `catch` chỉ gồm `throw const ...` (đã thử: bỏ cả hai test `throws NetworkException …` thì data source vẫn 30/30), nhánh `? :` chỉ có hằng, và constructor chỉ gọi dạng const. Mỗi nhánh lỗi phải có test riêng, không suy từ con số độ phủ. Nếu B22 chưa xong: thêm vào "Xong khi" của B22 phép thử `fvm flutter test --concurrency=1 --coverage --coverage-path coverage/unit_widget.lcov.info <danh sách file unit + widget>` phải ra 100%; phép thử này hiện luôn ra 98,3%, còn 5 lần chạy cổng song song có thể đều ra 100% dù chưa sửa.
  - `crypto_card.dart:12` và `crypto_card_test.dart` (3.7): ví dụ giá `€41,080.00` thành `41,080.00 EUR`.
  - Tài liệu (9.1): REQUIREMENTS.md mục 2 chuyển F9–F11 từ "Giai đoạn 1c (chưa làm)" sang "Đã có" sau khi 1.1.0 có tag (`requirement` hoặc người dùng duyệt). REQUIREMENTS.md dòng 76 và LESSONS.md dòng 34: file vắng khỏi file lcov được bỏ qua nếu thuần khai báo, ngược lại thì cổng đỏ, như TESTING.md mục 7. MANUAL_TEST.md mục 7: "F6–F8" thay cho "F6–F11". ARCHITECTURE.md mục 8, dòng "Thêm currency": nêu cả fixture RUB trong `test/integration/min_window_size_flow_test.dart`, và viết "gọi thử `/simple/price` với loại tiền đó" thay cho "kiểm tra … trong `vs_currencies`".
  - Xong khi: tạm xoá `isClosed` trong `fetchRates` thì test mới của Cubit đỏ, rồi hoàn tác; tạm xoá nhánh `on SocketException` thì test mới của data source đỏ, rồi hoàn tác; `grep -n "F6–F11" docs/MANUAL_TEST.md` không còn kết quả; `grep -rn "41,080" lib test` chỉ còn dạng `41,080.00 EUR`; cổng xanh.
- [x] **B33 — Luật test: nhánh lỗi phải có test riêng, reviewer đòi bằng chứng bằng cách phá code** · cơ học · người dùng duyệt 2026-12-23
  - TESTING.md mục 6: thêm quy tắc "Mỗi nhánh lỗi có test riêng; độ phủ không thay được việc này". Trỏ sang mục 7 cho các điểm mù của độ phủ dòng (phần giải thích do B32 viết; B32 chưa xong thì chỉ thêm câu trỏ, không viết trùng).
  - `.claude/agents/reviewer.md` bước 3 (Test): với nhánh lỗi hoặc hành vi mà reviewer nghi không có test nào đỏ khi sai, ghi thành phát hiện Medium, đề nghị `implementer` chứng minh bằng một lần tạm phá đúng dòng đó (thấy test đỏ, rồi hoàn tác) và ghi lệnh cùng dòng kết quả vào báo cáo. Reviewer vẫn chỉ đọc, không tự phá code.
  - `.claude/agents/implementer.md` mục báo cáo cuối: với phát hiện loại này, ghi dòng đã phá, test nào đỏ, và xác nhận `git diff -- lib` rỗng sau khi hoàn tác.
  - Xong khi: `grep -n "nhánh lỗi" docs/TESTING.md` thấy quy tắc ở mục 6; reviewer.md và implementer.md có hai đoạn trên; cổng xanh.
- [x] **B34 — Cổng đo unit + widget tuần tự, sửa bài học B22 (review B22)** · cài đặt · sửa `tool/check.sh`, phải hỏi người dùng trước
  - `tool/check.sh` bước unit + widget: chạy với `--concurrency=1`, để cơ chế gây dao động (dòng chỉ được gọi dạng `const`, `coverableLineCache` dùng chung giữa các isolate) không thể lặng lẽ cho ra 100% khi số thật thấp hơn. Lúc review, lần chạy tuần tự mất khoảng 14 giây. Integration giữ nguyên.
  - LESSONS.md dòng ~36: ghi "trước B22" cho con số 98,3% / 100%, và viết nguyên nhân `coverableLineCache` thành "có khả năng do…", khớp AUDIT_REPORT dòng 34. TESTING.md mục 8: nếu lệnh đo lại riêng trở nên trùng với cổng thì ghi rõ.
  - Xong khi: tạm thêm lại `const GetCoinRatesParams.empty() : this(cryptos: const [], currency: '');` và gọi nó dạng `const` trong một test, thì `bash tool/check.sh` ra unit + widget dưới 100% ở cả 3 lần chạy liên tiếp; hoàn tác; cổng xanh và in thời gian chạy.
- [x] **B35 — Ghi đúng giới hạn của cổng chạy tuần tự (review B34)** · cơ học
  - LESSONS.md dòng ~36 và comment `tool/check.sh` dòng ~42–44: chạy tuần tự chỉ cho số lặp lại được với cùng thứ tự file (`find … | sort`), không bảo đảm ra số thấp hơn. Theo AUDIT_REPORT dòng 33, cùng `--concurrency=1` mà đảo thứ tự hai file test thì dòng chỉ gọi dạng `const` lại được tính là có chạy. Lớp phòng thủ thật vẫn là quy tắc không giữ constructor chỉ để test gọi dạng `const` (LESSONS) và quy tắc mỗi nhánh lỗi một test (TESTING mục 6). Sửa comment `check.sh` phải hỏi người dùng.
  - Xong khi: LESSONS.md và comment `check.sh` nêu rõ giới hạn trên; `git diff` của `check.sh` chỉ đổi comment; cổng xanh.
- [x] **B36 — Sửa câu chữ sau review B32** · cài đặt · sửa `tool/check_coverage.dart`, phải hỏi người dùng trước
  - AUDIT_CHECKLIST.md dòng ~30: "với `http` ≥ 1.1 (pubspec `^1.1.0`; đã kiểm ở 1.7.0)" thay cho "≥ 1.0". Việc gói `SocketException` có từ `http` 1.1.0 theo CHANGELOG của package.
  - TESTING.md mục 7 dòng ~91: ghi tên hai test đã bỏ trong lần thử của audit (`… when the request cannot be sent` và `… when the request times out`; lúc đó chưa có test `SocketException`).
  - TESTING.md mục 7 dòng ~93: câu về constructor chỉ gọi dạng `const` nói rõ cổng tuần tự luôn tính dòng đó là không chạy, chỉ chạy song song mới lúc có lúc không.
  - `tool/check_coverage.dart` dòng ~112: thông điệp "(counted 0%)" sửa cho khớp hành vi thật: file không được cộng vào tổng và cổng đỏ bất kể tỉ lệ (dòng ~75–80, ~117), như TESTING mục 7.
  - Xong khi: `grep -n "≥ 1.0" docs/AUDIT_CHECKLIST.md` không còn kết quả; tạm xoá một test import file `data/` để file đó vắng khỏi lcov thì thông điệp mới hiện ra và cổng đỏ, rồi hoàn tác; cổng xanh.
- [x] **B37 — Giới hạn câu về constructor `const` vào đúng phép thử B34 (review B36)** · cơ học
  - TESTING.md mục 7 dòng ~93: chữ "luôn được tính là không chạy với thứ tự file hiện tại" mạnh hơn LESSONS.md:36 và comment `tool/check.sh`. Kết quả tuỳ thứ tự của đúng hai file test (file có lời gọi `const` và file test thường của cùng file nguồn), không phải thứ tự chung. Viết lại theo phép thử: "Ở phép thử B34 (constructor trong `get_coin_rates.dart`, gọi dạng `const` từ test cubit, xếp sau test use case), cổng tuần tự ra 98,3% cả 3 lần. Nếu file test gọi dạng `const` xếp trước thì dòng đó có thể được tính là có chạy; chạy song song thì lúc có lúc không (LESSONS.md mục Công cụ)."
  - Xong khi: `grep -n "luôn được tính" docs/TESTING.md` không còn kết quả; câu mới khớp LESSONS.md:36; cổng xanh.
- [x] **B39 — Đóng các phát hiện Low của audit 2026-12-25** (3.7, 7.1, 9.1) · cài đặt · không chặn B11
  - ~~MANUAL_TEST.md mục 3, dòng về thanh thông báo lỗi biến mất do tự làm mới (9.1 b): thêm "với ST-F4-02 thì tắt mạng lại trước khi làm lại từ thao tác 1".~~ Người dùng duyệt, đã sửa ngày 2026-12-25, trước smoke 1.2.0.
  - `coin_rate_local_data_source_test.dart`, nhóm `takes turns` (7.1): thêm bài đọc `getSelectedCurrency()` khi `saveSelectedCurrency()` còn đang chạy thì thấy loại tiền vừa lưu.
  - Comment đầu file của `currency_picker_flow_test.dart`, `min_window_size_flow_test.dart`, `price_flow_test.dart`, `stale_error_flow_test.dart` trong `test/integration/` (3.7): ghi rằng cả `http.Client` lẫn `FileSystem` bị thay.
  - `.claude/skills/release/SKILL.md`, lượt hai (9.1 a): thêm bước chuyển các yêu cầu của bản vừa có tag từ "chưa làm" sang "Đã có" trong REQUIREMENTS.md mục 2. Làm bước đó cho F6, F7, F8, F12 sau khi 1.2.0 có tag (`requirement` hoặc người dùng duyệt).
  - Xong khi: tạm bỏ `_inTurn` khỏi `getSelectedCurrency` thì bài mới đỏ, rồi hoàn tác; đầu cả bốn file test nêu `FileSystem`; `grep -n "Đã có" .claude/skills/release/SKILL.md` thấy bước mới; sau tag 1.2.0, F6, F7, F8, F12 nằm dưới "Đã có"; cổng xanh.
- [x] **B47 — Đóng các phát hiện Low của audit 2026-12-26** (3.7, 7.1, 8.2, 9.1) · cài đặt · không chặn B44, trừ ý đầu phải xong trước smoke test 1.3.0
  - MANUAL_TEST.md ST-NF-01 thao tác 2 (9.1 a): ca đòi `Coin Ticker` ở thanh tiêu đề Windows, app ghi `bitcoin_ticker`, nên ca Cao này không thể đạt. **Người dùng chọn**: sửa ca theo app, hoặc đổi tiêu đề trong `windows/runner/main.cpp` thành `Coin Ticker` (sửa `windows/` phải hỏi; làm trước khi build). — Xong 2026-12-27: người dùng chọn đổi tiêu đề thành `Coin Ticker`.
  - CHANGELOG.md, "Chưa phát hành" (9.1 b): thêm dòng về câu lỗi gửi tới trình đọc màn hình và nhóm "Giới hạn đã biết", theo nội dung đề xuất trong AUDIT_REPORT. Không ghi "hỗ trợ Narrator" khi chưa ai nghe thử. Làm cùng B44. — Đã xong ở 1.3.0.
  - Lỗi build C1083 (8.2): thêm bài học vào LESSONS.md (Flutter 3.50.1 xoá nhầm `windows/flutter/ephemeral` khi hai lần build khác nhau ở `d:` và `D:`; chạy lại là hết). Lệnh end-to-end trong `.claude/skills/release/SKILL.md` và TESTING.md mục 5 bắt đầu bằng `cd` tới thư mục project; bước build của skill cho chạy lại một lần khi lỗi là C1083.
  - `.claude/agents/doc-writer.md`, `implementer.md`, `tester.md`, `chore.md` (9.1 c): bỏ tên model ghi cứng ở dòng `Co-Authored-By`, thay bằng "ghi đúng tên model đang chạy, theo CLAUDE.md".
  - `price_screen_test.dart` (7.1): bài mở bảng chọn khẳng định thêm mũi tên trên nút chỉ xuống, và chỉ lên lại khi bảng đóng.
  - `test/integration/cached_prices_flow_test.dart:339` (3.7): tên test đổi "app bar" thành "bottom bar".
  - TESTING.md mục 3 (9.1 d): danh sách test đo bằng Segoe UI thêm `currency_panel_test.dart`, `currency_panel_flow_test.dart`, `dracula_ui_flow_test.dart`, `glass_bottom_bar_flow_test.dart`.
  - B27, B28, B31 (9.1 e): viết lại hoặc đóng; chúng còn nói về dropdown và thanh lỗi trượt ra, hai thứ F13 đã bỏ.
  - Xong khi: ST-NF-01 thao tác 2 khớp tiêu đề cửa sổ của app đang chạy; tạm truyền `isPanelOpen: false` trong `price_screen.dart` thì test đỏ, rồi hoàn tác; `grep -rnE "Claude (Opus|Sonnet|Haiku) [0-9]" .claude` không còn kết quả; `grep -n "C1083" docs/LESSONS.md` thấy bài học; B27, B28, B31 không còn nhắc dropdown; cổng xanh.

</details>

- [x] **B57 — F5: Phản hồi 200 không giải mã được phải báo `Unexpected response from CoinGecko`** · cài đặt
  - Người dùng quyết ngày 2026-12-30: bản sửa này vào 1.4.0.
  - Phát hiện khi làm B54, lỗi có từ trước, hiếm gặp: phản hồi 200 có nội dung sai bảng mã, hoặc có `content-type` không đọc được, làm `response.body` của `http` ném lỗi. Lỗi đó rơi vào `catch` chung của `coin_rate_remote_data_source.dart` nên màn hình hiện `Failed to load coin rates`. Theo bảng lỗi ở ARCHITECTURE mục 5, phản hồi 200 không dùng được phải hiện `Unexpected response from CoinGecko`.
  - Không đổi câu của các lỗi khác (429, status khác 200, mạng, timeout, lỗi TLS), kể cả khi nội dung của chúng cũng không giải mã được.
  - Xong khi:
    - Cả hai trường hợp hiện `Unexpected response from CoinGecko`: unit test ở data source, và một bài integration thấy câu đó trên màn hình. Unit test `keeps the message of a 200 whose … cannot be decoded` đang giữ hành vi cũ, sửa theo hành vi mới.
    - Log vẫn có đúng một dòng lỗi cho mỗi lần tải, kèm lỗi gốc, status, loại nội dung, độ dài và đoạn đầu như F15.
    - ARCHITECTURE mục 5 (bảng lỗi, đoạn phân biệt lỗi gốc của `Failed to load coin rates`) và CHANGELOG đã cập nhật; cổng xanh.
  - [x] **người dùng** — Sanity: ST-F2-01, ST-F5-01, ST-F15-02 — đạt cả 3 (2026-12-30)
- [ ] **B59 — F16: `Open log folder` khi đĩa treo, và focus của bảng `Settings` khi cửa sổ ở phía sau** · thiết kế + cài đặt
  - Người dùng chốt ngày 2026-12-30: làm sau 1.4.0.
  - Hai phát hiện Low khi review B56, hiếm gặp, chỉ suy ra từ code, chưa tái hiện.
    - `prepareFolder()` không có hạn chờ: đĩa treo lúc bấm `Open log folder` thì các lần bấm sau không có phản ứng gì tới khi đĩa trả lời, và File Explorer có thể bật lên rất muộn.
    - Bấm `Open log folder` bằng bàn phím, File Explorer lên trước, rồi một lần ghi log hỏng: bảng chuyển focus về ✕ và có thể kéo cửa sổ app lên trước. Chưa rõ Windows có làm vậy thật không. Không chỉ thêm điều kiện `hasFocus`: khi quay lại, nút đã khoá không nhận focus nên Esc có thể không chạy.
  - Xong khi:
    - Đĩa treo thì `Open log folder` ngừng chờ sau một hạn đã chốt ở bản thiết kế, bảng thành trạng thái không ghi được log, kết quả về muộn không mở File Explorer, và đĩa chạy lại thì bấm được; có test.
    - Log hỏng lúc cửa sổ app ở phía sau thì app không xin focus; quay lại app thì Tab và Esc chạy đúng trong bảng; có test.
    - ARCHITECTURE đã cập nhật; cổng xanh.
- [x] **B62 — Đóng các phát hiện Low của audit 2026-12-30** (2.1, 7.1, 9.1) · cài đặt · không chặn B52
  - `test/main_test.dart` (7.1): thêm bài cho ổ đĩa treo từ lượt đọc thiết lập thứ ba (hai lượt đầu đọc được), app vẫn mở sau 5 giây. Bài đang có cho treo từ lượt đầu nên không thấy được một thiết lập bị đọc ngoài hạn 5 giây.
  - ARCHITECTURE.md mục 8 (2.1): thêm dòng cho việc thêm phím tắt, bảng hay một chỗ nhận focus vào `price_screen.dart`: tách phần focus và phím (`_onKey`, `_onState`, `_focusAfterLoad`, `_movedSinceLock`, `_lastInputWasKey`) ra một lớp riêng trước, không đổi hành vi. Không tách trong mục này.
  - Câu đã cũ (9.1):
    - WORKFLOW.md mục 3.2: "Thêm feature thứ hai" thành "Thêm feature mới".
    - LESSONS.md, câu giới thiệu trước mục đầu tiên: mục mới lấy nguồn từ debug log, mục backlog hoặc review, không phải lúc nào cũng có debug log.
    - BACKLOG.md, Mục lục, Giai đoạn 2: "F12–F18".
    - REQUIREMENTS.md mục 2, câu cuối: bảng "Đang ghi → Thành" được bỏ ở `/release tag`, sau khi mọi dòng đã áp dụng. Người dùng duyệt trước khi sửa.
    - `pubspec.yaml`: `description` mô tả đúng app thay cho câu mẫu `A new Flutter application.`
  - Xong khi: tạm bỏ `savedTheme` khỏi `Future.wait` trong `createApp()` thì bài mới đỏ, rồi hoàn tác; `grep -n "feature thứ hai" docs/WORKFLOW.md` và `grep -n "A new Flutter application" pubspec.yaml` không còn kết quả; ARCHITECTURE mục 8 có dòng trên; cổng xanh.
