# B10 — F8: Tự làm mới mỗi 60 giây

Yêu cầu: F8 (giữ F2, F3, F5, F7, F9, F10) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — tác vụ định kỳ đầu tiên của app, thêm một trường vào state lỗi, nâng mức tối thiểu của `http`. `architect` đã soát, kết luận ở mục cuối

## Quyết định đáng chú ý

- Đếm 60 giây từ lúc **bắt đầu** mỗi lần tải, đúng với ST-F8-01 ("tính từ lúc bấm Refresh"). Mở app, Refresh, Retry, đổi loại tiền và chính lần tự làm mới đều đếm lại từ đầu. App thu nhỏ vẫn tính là đang mở nên vẫn tự làm mới.
- Lúc tự làm mới, màn hình giống hệt lúc bấm Refresh: thanh tiến trình chạy, nút Refresh và dropdown mờ đi (F3, F9). Giá ở nguyên trên thẻ.
- Tự làm mới bị lỗi thì không có thông báo; nhãn `Prices from …` hiện ra và ở lại tới khi có giá mới. Đang là `?` thì vẫn `?`, 60 giây sau thử lại.
- Request quá 30 giây nay bị **huỷ thật**. Trước đây app chỉ thôi chờ, kết nối vẫn mở (đã đo: 5 lần quá giờ để lại 5 kết nối; huỷ thì còn 0; trừ kết nối còn treo lúc bắt tay, xem kết luận soát). Có timer thì tới giây 60 sẽ có hai request cùng sống, trái F8.
- File lưu vẫn ghi đè trực tiếp như B09, dù nay được ghi mỗi 60 giây (lý do ở mục Ba câu ARCHITECTURE để lại).
- Không thêm package. Đã loại: đếm từ lúc tải **xong** (các lần cách nhau 60 giây cộng thời gian tải, lệch ST-F8-01 khi mạng chậm); timer một lần (một lần đến hạn bị bỏ qua là chuỗi dừng hẳn); timer trong widget (F8 gắn nó với Cubit); state lỗi riêng cho tự làm mới (thêm một state chỉ khác nhau ở SnackBar).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `cubit/coin_rates_cubit.dart` | sửa | Một `Timer.periodic`. `fetchRates` gọi `restartAutoRefresh()` ngay **sau** `emit(CoinRatesLoading)`: lời gọi bị câu chặn F10 bỏ qua thì không đụng timer, và gọi sau khi Cubit đóng thì `emit` ném lỗi trước khi timer kịp ra đời. Đến hạn thì gọi `fetchRates(state.currency, isAutoRefresh: true)`. Sau `await` không chỗ nào đụng timer. Sửa comment "later the auto-refresh timer" |
| presentation | `cubit/coin_rates_state.dart` | sửa | `CoinRatesError.isSilent` |
| presentation | `pages/price_screen.dart` | sửa | `listener`: nhánh lỗi chỉ khớp `CoinRatesError(isSilent: false, …)`; nhánh `CoinRatesLoading` giữ nguyên (Q1). `DropdownButton.onTap` gọi `restartAutoRefresh` (Q2) |
| data | `datasources/coin_rate_remote_data_source.dart` | sửa | `_get` thay `_client.get(uri).timeout(…)`: gửi `http.AbortableRequest`, `timeout` phủ cả phần đọc body, quá giờ thì hoàn thành `abortTrigger` rồi ném `TimeoutException` như cũ. Bảng lỗi không đổi |
| — | `pubspec.yaml` | sửa | `http: ^1.1.0` thành `^1.7.0` (`AbortableRequest` có từ 1.5.0, 1.7.0 sửa lỗi nhả kết nối khi huỷ); lock vẫn 1.7.0, `windows/` không đổi |

DI không đổi: chu kỳ có giá trị mặc định trong constructor, như `timeout` của data source. Integration test không cần thay nó, vì `testWidgets` đã chạy bằng thời gian giả.

```dart
CoinRatesCubit({required GetCoinRates getCoinRates, required GetSavedCoinRates getSavedCoinRates, required SaveSelectedCurrency saveSelectedCurrency, Duration refreshInterval = const Duration(seconds: 60)});
Future<void> fetchRates(String currency, {bool isAutoRefresh = false}); // only the timer passes true
void restartAutoRefresh(); // cancels the timer and counts a full interval again
@override Future<void> close(); // cancels the timer first, then super.close()
const CoinRatesError(super.currency, this.message, {super.snapshot, this.isSilent = false});
final bool isSilent; // an auto refresh failed: the UI stays quiet; props: + isSilent
Future<http.Response> _get(Uri uri); // remote data source: aborts the request once [_timeout] is over
```

## Luồng

1. Bình thường: `Loaded` → giây 60, `Loading` có `hasFreshPrices` (không nhãn) → `Loaded` giá mới, không nhãn. Repository lưu giá như mọi lần tải.
2. Lỗi khi đang có giá: → `Error(isSilent: true, snapshot: giá đang hiện)`: có nhãn, không SnackBar. Lần sau: `Loading` (vẫn nhãn) → `Loaded` (hết nhãn). F7 đã phủ, không thêm code.
3. Lỗi khi còn `?`: như mở app, có đọc lại file (vài ms) → `Error(isSilent: true)` không giá.
4. Người dùng bấm Refresh, Retry hay đổi loại tiền: `isSilent` là `false`, SnackBar như cũ.
5. Đến hạn khi đang tải: câu chặn F10 bỏ qua, timer vẫn chạy, 60 giây sau thử lại. Một request dài nhất 30 giây, nên chỉ gặp khi ổ đĩa treo.
6. Đóng app khi đang tải: `close()` huỷ timer; kết quả về muộn bị câu kiểm `isClosed` chặn. Audit 5.3 đã đóng ở B32: ba test hiện có giữ câu kiểm này (`does not emit when the request answers after the cubit is closed` và hai bài trong nhóm F7).

## Ba câu ARCHITECTURE để lại

| Câu | Trả lời |
| --- | --- |
| Lỗi im lặng phân biệt bằng gì | `CoinRatesError.isSilent`, do `fetchRates` đặt theo `isAutoRefresh`. Nhãn và giá không nhìn trường này |
| Ghi đè file mỗi 60 giây | **Giữ.** Đo trên máy này, file 2 KB đủ 21 loại tiền, 300 lần ghi: file chỉ rỗng trong 0,1 ms (lâu nhất 3 ms) mỗi lần, trên 60 giây. Trúng lúc đó thì mất loại tiền đã chọn và giá đã lưu, lần tải sau ghi lại file lành. Ghi qua file tạm rồi `rename` kém chắc hơn trên Windows: ghi liên tiếp 300 lần thì hỏng 1 (`Access is denied`), và hỏng khi có chỗ khác đang mở file để đọc; ghi đè không hỏng trong cả hai phép thử |
| Ổ đĩa treo khi còn `?` | **Giữ như B09.** App ở lại trạng thái đang tải tới khi mở lại; timer không gỡ được, nhưng cũng không làm tệ hơn: mỗi lần đến hạn bị bỏ qua, không có request dồn lại. Đang có giá thì lần tải không đọc file nên vẫn tự làm mới |

## Test cần viết

Cubit, nhóm `F8 auto refresh`. `blocTest` chạy giờ thật, nên nhóm này dùng `testWidgets` chỉ để có thời gian giả: `await tester.pump(const Duration(seconds: 60))`, không dựng widget, không cần package `fake_async`. Dùng chu kỳ mặc định để ghim con số 60. Mỗi bài phải `await cubit.close()` trước khi hết thân test, nếu không sẽ đỏ với `A Timer is still pending even after the widget tree was disposed`.

| Tầng · test | Tiêu chí F8 |
| --- | --- |
| Cubit: `loads the selected currency again every 60 seconds, not earlier` (59 giây: chưa; 60: có; thêm 3 phút: 3 lần) | mỗi 60 giây |
| Cubit, bảng Refresh / Retry sau lỗi / đổi loại tiền: `counts 60 seconds again after <…>` (gọi ở giây 50; 59 giây sau chưa có, 60 thì có, đúng loại tiền mới) | đếm lại từ đầu |
| Cubit: `does not start a second request when the minute is up during a load, and refreshes again afterwards` (giữ use case bằng `Completer` 150 giây) | không hai request |
| Cubit: `keeps the prices and marks the failure of an auto refresh as silent` · `does not mark a failure as silent when the user asked for the load` · `keeps refreshing after a failed auto refresh` · `brings prices when the first load failed` | lỗi im lặng, giữ giá |
| Cubit: `stops refreshing once closed` · `leaves no timer behind when closed during a load`. Đỏ khi bỏ `cancel()` trong `close()` | timer dừng |
| Cubit (Q2): `counts 60 seconds again when asked to` | Q2 |
| Page: `shows no SnackBar for a failed auto refresh, only the prices and their time`. Chiều ngược lại đã có `offers Retry on the error SnackBar` | không SnackBar |
| Page (Q2): `counts the 60 seconds again when the currency list opens` | Q2 |
| Data source: `aborts the request when it times out`: `MockClient.streaming`, đọc `(request as http.Abortable).abortTrigger`; phải `await pumpEventQueue()` trước khi `expect`, tín hiệu huỷ đến sau exception | không hai request |
| Data source: `times out and aborts when the body stops halfway`: `MockClient.streaming` trả ngay `StreamedResponse` 200 với stream không bao giờ đóng; mong đợi `NetworkException('Request timed out')` và tín hiệu huỷ. Đỏ khi đặt timeout chỉ quanh `send` | không hai request |

- **Test hiện có** (đã chạy cả 227 bài trên bản thử): đúng một bài đỏ, `keeps the error bar with Retry when the user does nothing` trong `stale_error_flow_test.dart`, vì nó chờ 60 giây rồi đòi không có request mới. Với Q1 = A: đổi 60 thành 55 bước trong commit cài đặt, ghi lý do trong thân commit. `pumpAndSettle` không bị ảnh hưởng: nó đợi khung hình, không đợi timer.
- **End-to-end** không đổi: bài chờ tối đa 45 giây, ngắn hơn chu kỳ.
- Nhắc `tester`: `pump` tổng cộng từ 60 giây trở lên kể từ lần tải cuối là có thêm một request; `Clock` giả không tự chạy theo `pump`; khi request đang bị giữ thì dùng `pump`, không `pumpAndSettle`, và sau 30 giây nó thành `Request timed out`; không cần tự dọn timer, `testWidgets` gỡ cây widget là Cubit đóng. Phủ cả tình huống của Q1 và Q2.

## Tài liệu phải cập nhật

- REQUIREMENTS: F8 và F10 đã sửa theo Q1, Q2; đi cùng commit cài đặt.
- ARCHITECTURE, CONVENTIONS: `architect` đã viết mục 1 (trừ số test), 3, 4, 5, 6, 7, 8 và hai quy ước ở CONVENTIONS mục 2. Implementer đối chiếu với code, rồi thêm: mục 1 dòng Test (số test khớp số `tool/check.sh` in ra); mục 9 các dòng data source remote, Cubit, Page (test mới) và dòng `stale_error_flow_test.dart` ("sau 60 giây" thành 55 giây).
- AUDIT_CHECKLIST, "Quyết định có chủ đích": `pubspec ^1.1.0` thành `^1.7.0`.
- TESTING: mục 4 thêm quy tắc 60 giây; mục 6 "dùng `fakeAsync`" nói rõ là thời gian giả của `testWidgets`.
- MANUAL_TEST: ST-F8-01, 02, 03 thành `Áp dụng`, dời lên mục 6. Thứ tự: 01 ngay sau ST-F4-01; 02 rồi 03 ngay sau ST-F4-02 (lúc đó có mạng và giá vừa tải), 02 giữ mạng tắt cho 03. Mục 3 thêm ghi chú: app tự tải mỗi 60 giây, thanh lỗi có thể biến mất trước khi kịp đọc hoặc bấm `Retry` (ST-F5-01, ST-F10-01, ST-F4-02); gặp vậy thì làm lại từ thao tác 1.
- USER_MANUAL: mục 3 "Cập nhật giá" (câu "Giá **không** tự cập nhật"), mục 4 (khi nào thanh thông báo biến mất, dòng 429). CHANGELOG nhóm **Thêm** (F8). BACKLOG tick B10.

## Ngoài phạm vi

- Nút tắt hay đổi chu kỳ; giãn chu kỳ khi lỗi hoặc 429; dừng khi thu nhỏ; đồng hồ đếm ngược; khoá file giữa hai cửa sổ app; timeout cho việc đọc file.

## Rủi ro và câu hỏi mở

**Người dùng đã quyết (2026-12-25)**, REQUIREMENTS F8 và F10 đã sửa theo:

- **Q1 = A**: lần tự làm mới ẩn thanh lỗi đang hiện, như mọi lần tải. Đã loại B: giữ thanh tới khi có giá mới.
- **Q2 = A**: mở danh sách loại tiền thì đếm lại 60 giây từ đầu. Đã loại B: danh sách tự đóng khi bắt đầu tự làm mới; C: nhớ lựa chọn rồi tải sau. Còn lại một giới hạn: để danh sách mở quá 60 giây thì app vẫn tự làm mới, và mục chọn đúng lúc đang tải bị bỏ, không báo.

**Chấp nhận**: bấm `Retry` trong 250 ms thanh lỗi đang trượt ra vì tự làm mới thì lần bấm bị bỏ qua (F10); mạng treo hẳn thì cứ 60 giây có 30 giây nút và dropdown bị khoá.

**Kết luận soát của architect (2026-12-25): Kiến trúc: đạt.** Đã thử lại trên bản sao tạm của project: trong 227 bài hiện có, đúng một bài đỏ như thiết kế ghi; chu kỳ, lỗi im lặng, mạng treo và đóng app khi đang tải chạy đúng như mục Luồng. Quyết định và lý do ở ARCHITECTURE mục 7, quy ước ở CONVENTIONS mục 2.

- Chấp nhận: truyền chu kỳ qua constructor thay cho truyền timer; `CoinRatesError.isSilent`; huỷ request ngay trong B10, vì thiếu nó thì mạng treo sẽ có hai request cùng chạy; giữ ghi đè file; giữ quyết định ổ đĩa treo của B09.
- Ba yêu cầu kèm theo, đã đưa vào bản này: (A) `http` là `^1.7.0`, không phải `^1.5.0`, vì tới 1.7.0 mới sửa lỗi không nhả kết nối khi huỷ trước lúc đọc body; (B) thêm test body dừng giữa chừng: đặt timeout chỉ quanh `send` mà quên phần đọc body thì test data source và `cached_prices_flow_test.dart` hiện có, cùng test huỷ ban đầu của bản này, vẫn xanh (đã thử); (C) sửa `^1.1.0` ở AUDIT_CHECKLIST.
- Hai số đo của bản này được thay bằng số ở ARCHITECTURE mục 7. Huỷ **không** đóng được kết nối còn treo ở bắt tay TLS hoặc `CONNECT` qua proxy, nhưng lúc đó chưa có request nào được gửi. File thiếu nội dung khoảng 0,5 ms mỗi lần ghi, không phải 0,1 ms; kết luận không đổi.
- Câu B18 để lại: giữ câu kiểm "currency khác" sau `await`, dù hiện không có đường tới. Đó là quy ước chung cho mọi Cubit, không phải của riêng luồng này.
