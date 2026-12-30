# Bitcoin Ticker

App Windows một màn hình, xem giá BTC, ETH và LTC theo loại tiền pháp định bạn chọn trong bảng chọn loại tiền. Dữ liệu lấy từ CoinGecko `GET /api/v3/simple/price`, không cần API key. Dự án gốc là bài tập của khoá Complete Flutter Development Bootcamp (The App Brewery); phần hiện tại được viết lại theo Clean Architecture và là app mẫu cho quy trình làm việc của repo.

## Chạy

```bash
fvm flutter pub get
fvm flutter run -d windows
```

Trong Git Bash gõ `fvm.bat` thay cho `fvm`, vì bash không tự tìm file `.bat`. PowerShell và cmd dùng `fvm`. Phiên bản Flutter được ghim trong `.fvmrc`.

Chạy một file test:

```bash
fvm flutter test test/path/to/file_test.dart
```

## Kiểm tra chất lượng

```bash
bash tool/check.sh
```

Script chạy lần lượt: format, analyze (`--fatal-infos`), test unit + widget, test integration (`test/integration/`), mỗi lần chạy một báo cáo độ phủ, rồi kiểm tra độ phủ dòng của `domain` và `data`: unit + widget ít nhất 90%, integration ít nhất 70%. Bước nào hỏng thì dừng ngay.

## Nguồn dữ liệu

- Mỗi lần tải, app gửi một request cho cả ba coin và loại tiền đang chọn, nằm trong giới hạn của gói miễn phí CoinGecko.
- Khi bị giới hạn tần suất (HTTP 429), app báo riêng; khi response không đúng định dạng, app báo `Unexpected response from CoinGecko`.
- Danh sách coin và loại tiền nằm ở `lib/features/coin_rates/domain/constants/coin_constants.dart`.

## Tài liệu

| Tài liệu | Nội dung |
| --- | --- |
| [USER_MANUAL.md](docs/USER_MANUAL.md) | Hướng dẫn sử dụng cho người dùng cuối |
| [CHANGELOG.md](docs/CHANGELOG.md) | Thay đổi theo từng phiên bản, cho người phát triển |
| [release-notes/](docs/release-notes/) | Release note song ngữ của từng bản, đi kèm file zip và GitHub Release |
| [WORKFLOW.md](docs/WORKFLOW.md) | Các giai đoạn từ yêu cầu đến phát hành, ai làm gì |
| [CONVENTIONS.md](docs/CONVENTIONS.md) | Quy ước code từng lớp |
| [UI_GUIDELINES.md](docs/UI_GUIDELINES.md) | Màu, cỡ chữ, khoảng cách, mẫu thông báo lỗi đang có |
| [TESTING.md](docs/TESTING.md) | Các tầng test và quy tắc viết test |
| [MANUAL_TEST.md](docs/MANUAL_TEST.md) | Các ca kiểm thử thủ công: sanity sau từng thay đổi, smoke trước mỗi bản phát hành |
| [test-runs/](docs/test-runs/README.md) | Kết quả từng lần chạy smoke test |
| [LESSONS.md](docs/LESSONS.md) | Bài học rút ra từ bug và audit |
| [bugs/](docs/bugs/README.md) | Quy trình sửa bug và các debug log |
| [design/](docs/design/README.md) | Bản thiết kế của từng mục backlog |
| [REQUIREMENTS.md](docs/REQUIREMENTS.md) | App phải làm gì và ngưỡng chất lượng |
| [requirements/](docs/requirements/) | Tiêu chí chấp nhận của từng yêu cầu, theo chủ đề |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Các layer, luồng dữ liệu, xử lý lỗi, lý do thiết kế |
| [BACKLOG.md](docs/BACKLOG.md) | Việc tiếp theo, làm từ trên xuống, mỗi mục một commit |
| [todo/](docs/todo/README.md) | Ý tưởng chưa chốt, ghi nhanh |
| [CLAUDE.md](CLAUDE.md) | Quy tắc làm việc và định dạng commit |
| [AUDIT_CHECKLIST.md](docs/AUDIT_CHECKLIST.md) | Tiêu chí rà soát và các quyết định có chủ đích |
| [AUDIT_REPORT.md](docs/AUDIT_REPORT.md) | Kết quả audit và trạng thái từng phát hiện |

## Quy ước

Quy tắc làm việc và định dạng commit: xem [CLAUDE.md](CLAUDE.md). Quy tắc lint: xem [analysis_options.yaml](analysis_options.yaml).
