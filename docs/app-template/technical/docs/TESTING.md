# Kiểm thử — <app_name>

Mô tả các tầng test, mỗi tầng kiểm cái gì và thay thế cái gì, và quy tắc viết test. Bảng liệt kê test hiện có nằm ở [ARCHITECTURE.md](ARCHITECTURE.md) mục 9. Gói dùng để giả lập (`mocktail`, `bloc_test`, `integration_test`) thêm vào `dev_dependencies` khi có test đầu tiên cần tới.

## 1. Các tầng

| Tầng | Vị trí | Thứ thật | Thứ bị thay | Chạy khi nào |
| --- | --- | --- | --- | --- |
| Unit | `test/features/**`, mirror `lib/` | Một class | Mọi dependency của nó | Mỗi commit (`tool/check.sh`) |
| Widget | `test/features/**/presentation/{pages,widgets}` | Một widget | Cubit (`MockCubit`) | Mỗi commit |
| Integration | `test/integration/` | Màn hình + Cubit + use case + repository + data source | Chỉ biên ngoài: client mạng, kho lưu trữ, đồng hồ, tiến trình ngoài | Mỗi commit |
| End-to-end | `integration_test/` | Cả app trên nền tảng phát hành, dịch vụ thật | Không gì cả | Trước mỗi bản phát hành (`/release`) |
| Sanity | [MANUAL_TEST.md](MANUAL_TEST.md): vài ca được gợi ý | Bản chạy từ mã nguồn, người dùng thao tác | Không gì cả | Sau mỗi mục backlog hoặc bug có thay đổi người dùng thấy được |
| Smoke | [MANUAL_TEST.md](MANUAL_TEST.md): toàn bộ ca; kết quả ở [test-runs/](test-runs/README.md) | Bản release, người dùng thao tác | Không gì cả | Trước mỗi bản phát hành |

Số lượng giảm dần từ trên xuống: nhiều unit test, vài integration test cho các luồng chính, một hai bài end-to-end. Integration test bắt buộc ngay khi app có code trong `domain` hoặc `data`: từ đó `tool/check.sh` đỏ nếu thư mục này trống.

## 2. Unit test

| Lớp | Kiểm | Thay bằng |
| --- | --- | --- |
| Data source (remote) | URL và tham số gửi đi; đổi response thành model; mỗi kiểu response hỏng và mỗi kiểu lỗi mạng ném đúng exception | `MockClient` của `package:http/testing.dart` |
| Data source (local) | Ghi rồi đọc lại; dữ liệu sai kiểu được coi là không có; đọc lỗi ném đúng exception | Kho trong bộ nhớ, ví dụ `MemoryFileSystem` của `package:file` |
| Model | `fromJson` / `toJson`, kể cả số nguyên và số thực | — |
| Mapper | `toEntity()` mang đủ mọi trường | — |
| Repository | Model thành entity; mỗi exception thành đúng `Failure` | `mocktail` cho data source |
| Use case | Chuyển đúng tham số cho repository | `mocktail` cho repository |
| Cubit | Chuỗi state phát ra; bỏ kết quả lỗi thời; không `emit` sau khi đóng | `mocktail` cho use case, `bloc_test` |
| Formatter | Hàm thuần: đầu vào → chuỗi | — |

Test mới cho một nhánh lỗi phải kiểm cả **message** người dùng sẽ thấy, không chỉ kiểu exception.

## 3. Widget test

- Bọc widget trong `MaterialApp` dùng theme của app và `BlocProvider.value` với `MockCubit`; đặt state bằng `when(() => cubit.state)`.
- Kiểm thứ người dùng thấy và làm được: chữ hiển thị, nút bật hay tắt, bấm thì gọi đúng hàm của Cubit.
- Tìm widget bằng chữ, tooltip hoặc kiểu. Chỉ thêm `Key` khi không còn cách nào khác.
- Giá trị phụ thuộc máy (múi giờ, ngôn ngữ) truyền cố định vào widget, để chuỗi mong đợi đúng trên mọi máy.
- `StreamController` không có ai nghe thì đừng `addTearDown(close)`: future của `close` không bao giờ xong và bài treo tới timeout.
- Bố cục: kiểm ở các kích thước cửa sổ yêu cầu nêu và khẳng định không có lỗi tràn.
- Bố cục phụ thuộc bề rộng chữ thật thì đo bằng font thật (chỉ Windows desktop): nạp Segoe UI của máy từ `%WINDIR%\Fonts` (`segoeui.ttf`, `seguisb.ttf`, `segoeuib.ttf`) trong `setUpAll`, chạy test với `variant: TargetPlatformVariant.only(TargetPlatform.windows)`, thiếu file thì `fail` nêu đường dẫn, không `skip`. Không chép file font vào repo: giấy phép không cho phân phối lại. Khung test mặc định dùng font mỗi ký tự rộng 1 em.

## 4. Integration test (trong `flutter test`)

Mục đích: bắt lỗi ở chỗ nối giữa các lớp mà unit test không thấy (đăng ký DI sai, state không tới được màn hình, message lỗi bị đổi dọc đường).

- Dựng app bằng đúng `init()` của `injection_container.dart`, rồi ghi đè các biên ngoài bằng bản giả, rồi `pumpWidget` widget gốc dựng bằng đúng hàm của `main.dart`. Gọi `sl.reset()` trong `tearDown`.
- Mọi test dựng bằng `init()` phải thay kho lưu trữ: quên thì app đọc đĩa thật, IO thật không hoàn thành trong `testWidgets`, và bài treo tới timeout. "Mở lại app": giữ cùng một kho, `sl.reset()`, `init()`, thay lại các biên ngoài, rồi dựng lại.
- Tài nguyên tạo trong `setUp` rồi dùng trong `testWidgets` ra đời ngoài vùng FakeAsync; hàng đợi hay timer như vậy có thể không bao giờ chạy. Tạo chúng trong thân test.
- Đồng hồ là đăng ký trong `init()`. Bài kiểm giờ thì thay bằng hàm trả giờ cố định.
- Mỗi luồng chính một bài, viết theo hành động của người dùng. Khẳng định thứ người dùng thấy.
- Không gọi mạng thật, không đọc ghi đĩa thật, không chờ thời gian thật.
- Tên file: `<tính_năng>_flow_test.dart`, ví dụ `notes_flow_test.dart`.
- **File khởi đầu** `app_start_test.dart`. Cổng đòi integration test ngay khi có code `domain` hoặc `data`, trước lúc test của `tester` được ghép. Vì vậy, kể cả khi mục có `tester` chạy song song: báo cáo integration đỏ trước lượt ghép (tụt dưới ngưỡng hoặc có file chưa được test) thì `implementer` thêm bài vào file khởi đầu; chưa có file đó thì tạo; không tạo file khác. File này dựng app qua file dựng app và kiểm màn hình đầu. Bài trong đó không mang mã `F..` và không tính là phủ tiêu chí. `tester` không dùng tên này, chỉ xem file để biết cách dựng app, không lấy khẳng định từ nó.
- Với tính năng mới, tầng này do agent `tester` viết, không phải người cài đặt: đi từ tiêu chí chấp nhận trong REQUIREMENTS, không đọc unit test, và chỉ biết mục "Điểm chạm cho test" của bản thiết kế. Mỗi tiêu chí chấp nhận có ít nhất một bài; tên nhóm mang mã yêu cầu (`group('F1 ...', ...)`). Cách ghép: [WORKFLOW.md](WORKFLOW.md) mục 3.5.

## 5. End-to-end (`integration_test/`)

- Chạy app thật với dịch vụ thật. Trên Windows (chỉ Windows desktop), trong Git Bash: `cd <đường dẫn tuyệt đối của app> && fvm.bat flutter test integration_test -d windows`; giữ `cd` ở đầu để tránh lỗi `C1083` ([TECHNICAL.md](TECHNICAL.md) mục 8). Mỗi lần chạy build lại bản Debug.
- Chỉ kiểm điều mà các tầng dưới không thể: app khởi động được, gọi được dịch vụ thật, hiện được kết quả.
- Không khẳng định giá trị thay đổi theo thời gian. Thời gian chờ dài hơn timeout của app.
- App gọi `init()` đăng ký vào `sl`, nên file test có `tearDown(() => sl.reset())`.
- Có thể đỏ vì mạng hoặc dịch vụ giới hạn lượt gọi. Khi đỏ: chạy lại một lần sau một phút trước khi coi là lỗi của app.
- Dữ liệu app ghi trên máy là của người dùng: bài đổi gì thì trả lại.
- Không nằm trong `tool/check.sh`.

## 6. Quy tắc viết test

- **Đỏ trước.** Viết test, chạy, thấy nó hỏng vì đúng lý do, rồi mới viết code. Test viết sau cho code đã có thì phải làm hỏng code tạm thời để thấy test đỏ.
- **Tên test là một câu tiếng Anh mô tả hành vi**, đọc lên như yêu cầu: `drops the result when another item was selected meanwhile`. Không đặt tên theo hàm.
- **Một hành vi một test.** Nhiều tình huống cùng dạng thì dùng bảng dữ liệu và vòng lặp trong `group`.
- **Kiểm hành vi, không kiểm cài đặt.** Không khẳng định thứ tự gọi nội bộ hay tên hàm private.
- **Mỗi nhánh lỗi có test riêng; độ phủ không thay được việc này.**
- **Không phụ thuộc thời gian thật.** Timer, timeout, "bây giờ" đều tiêm từ ngoài vào; trong test dùng thời gian giả hoặc giá trị cố định. Không dùng `Future.delayed` để chờ.
- **Fixture giống response thật.** File trong `test/fixtures/` có cấu trúc lấy từ đúng endpoint app gọi. Kết luận về hành vi API thì gọi thử API thật, không suy ra từ tài liệu.
- **Dữ liệu lệch nhau có chủ ý.** Giá trị khác nhau cho các trường cùng kiểu, để nhầm trường là test đỏ.
- **Sửa bug thì thêm test tái hiện bug đó.**
- Tên class giả: `Mock<Tên>` (mocktail), `Fake<Tên>` (cài đặt tay trong bộ nhớ).

## 7. Độ phủ

- Độ phủ dòng của `lib/features/*/domain` và `lib/features/*/data` được đo thành hai báo cáo riêng; cả hai đều chặn cổng:

  | Báo cáo | Test được chạy | File lcov | Ngưỡng |
  | --- | --- | --- | --- |
  | `unit + widget` | mọi `*_test.dart` trong `test/` trừ `test/integration/` | `coverage/unit_widget.lcov.info` | 90% |
  | `integration` | `test/integration/` | `coverage/integration.lcov.info` | 70% |

- Tách hai báo cáo để integration test không che việc thiếu unit test.
- App chưa có file `.dart` nào trong hai thư mục đó, hoặc chỉ có file thuần khai báo, thì không có gì để đo và cổng qua. Chưa có code ở đó và chưa có integration test thì bỏ qua bước integration.
- Thư mục tên `domain` hoặc `data` ở ngoài `lib/features/<feature>/{domain,data,presentation}/` làm cổng đỏ ([TECHNICAL.md](TECHNICAL.md) mục 4).
- Độ phủ dòng không phân biệt được hai nhánh chỉ có hằng của `? :`, không đo nhánh `catch` chỉ gồm `throw const ...`, và không ổn định với constructor chỉ gọi dạng `const`. Vì vậy vẫn cần test cho từng nhánh.
- `tool/check.sh` chạy test unit + widget tuần tự (`--concurrency=1`) để số đo lặp lại được.
- File trong hai thư mục đó không xuất hiện trong lcov được bỏ qua nếu thuần khai báo (interface trừu tượng, hằng số `const`); file vắng mặt khác làm cổng đỏ, bất kể tỉ lệ. Quy tắc nhận diện ghi ở đầu `tool/check_coverage.dart`.
- Độ phủ là sàn, không phải mục tiêu. Một dòng chạy qua mà không có `expect` nào phụ thuộc vào nó thì chưa được kiểm.
- `presentation` không có ngưỡng số; thay vào đó mỗi state và mỗi thao tác của người dùng phải có một widget test.

## 8. Lệnh

Trong Git Bash thay `fvm` bằng `fvm.bat`. Danh sách lệnh đầy đủ: [TECHNICAL.md](TECHNICAL.md) mục 1.

```bash
bash tool/check.sh                                   # toàn bộ cổng, gồm hai báo cáo độ phủ
# đo lại riêng báo cáo unit + widget (cùng lệnh cổng dùng)
fvm flutter test --concurrency=1 --coverage --coverage-path coverage/unit_widget.lcov.info $(find test -name '*_test.dart' -not -path 'test/integration/*' | sort)
fvm dart run tool/check_coverage.dart coverage/unit_widget.lcov.info 'unit + widget' 90
# đo lại riêng báo cáo integration
fvm flutter test --coverage --coverage-path coverage/integration.lcov.info test/integration
fvm dart run tool/check_coverage.dart coverage/integration.lcov.info integration 70
fvm flutter test test/path/file_test.dart            # một file
fvm flutter test --plain-name "tên test"             # một test
cd <đường dẫn tuyệt đối của app> && fvm flutter test integration_test -d windows  # end-to-end (chỉ Windows desktop)
```
