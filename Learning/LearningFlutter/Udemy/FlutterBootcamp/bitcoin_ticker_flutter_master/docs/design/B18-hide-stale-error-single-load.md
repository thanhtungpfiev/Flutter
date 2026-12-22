# B18 — F10: Ẩn thông báo lỗi cũ, không có request chồng nhau

Yêu cầu: F10 (giữ F2, F4) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không — chỉ sửa Cubit và một widget của `presentation`; lớp state, DI, xử lý lỗi, package và thư mục không đổi. Cơ chế chặn là một câu kiểm trong Cubit sẵn có; B10 (đã đánh dấu cần architect) soát lại khi dùng nó

## Quyết định đáng chú ý

- Chặn request chồng nhau ở đúng một chỗ: dòng đầu của `fetchRates` trong Cubit. "Đang tải" là state đang là `CoinRatesLoading`, cùng điều kiện đang tắt nút Refresh và dropdown (B17). Lời gọi bị bỏ qua thì không gửi request, không đổi state. Mọi lần tải (mở app, Refresh, Retry, đổi loại tiền, timer của F8 sau này) đều đi qua `fetchRates`, nên B10 dùng lại, không cần cơ chế thứ hai.
- Thông báo lỗi bị ẩn khi state chuyển sang đang tải, không gắn vào từng nút: `listener` của màn hình gọi `clearSnackBars()` (ẩn thanh đang hiện, bỏ thanh đang xếp hàng). Không tải lại thì SnackBar ở lại cho tới khi người dùng bấm Retry, như 1.0.0; không đổi `duration` hay `persist`.
- Hai integration test F2 của B17 (`shows the most recently requested currency when the older / newer request answers last`) bị bỏ trong commit cài đặt: chúng khẳng định Retry trên SnackBar cũ tạo request thứ hai, đúng điều F10 cấm. Tiêu chí F2 vẫn giữ, nay đúng theo cách dựng (không có request thứ hai thì không có kết quả cũ về muộn), và được giữ bằng test cubit 1, viết lại từ `ignores a stale result when another currency was picked meanwhile`.
- Giữ câu kiểm sau `await` (đã đóng, currency khác) vì CONVENTIONS đòi, dù sau F10 nhánh "currency khác" không còn đường tới.
- Đã sửa sau khi cài đặt: bản chốt đầu tiên (và F10) cho rằng SnackBar lỗi tự ẩn sau khoảng 4 giây như 1.0.0. Test 6 cũ đỏ trên code hiện tại: từ Flutter 3.50.1 (cũng là bản build 1.0.0), `SnackBar.persist` mặc định `true` khi có `action`, nên thanh có nút Retry không tự ẩn. Người dùng chọn giữ hành vi đó; F10 đã sửa theo, test 6 bị bỏ.
- Đã loại: cờ `bool` riêng trong Cubit (nguồn thứ hai cho "đang tải", có thể lệch với thứ UI hiện); `droppable` của `bloc_concurrency` (phải đổi Cubit thành Bloc, thêm package); huỷ request cũ để chạy request mới (vẫn là hai request); ẩn SnackBar trong `_fetch` của màn hình (ẩn cả khi lời gọi bị bỏ qua, không phủ lần tải không qua nút như timer F8).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `lib/features/coin_rates/presentation/cubit/coin_rates_cubit.dart` | sửa | Dòng đầu `fetchRates`: `if (state is CoinRatesLoading) return;`, comment nói vì sao (F10; mọi lần tải phải đi qua đây). Câu kiểm sau `await` giữ nguyên; comment của nó thành: lưới an toàn theo CONVENTIONS, chặn ở đầu hàm đã ngăn trường hợp currency khác |
| presentation | `lib/features/coin_rates/presentation/pages/price_screen.dart` | sửa | `listener`: thêm nhánh `CoinRatesLoading()` gọi `ScaffoldMessenger.of(context).clearSnackBars()`; nhánh `CoinRatesError` giữ nguyên |
| test | `test/features/coin_rates/presentation/cubit/coin_rates_cubit_test.dart` | sửa | Test 1, 2 ở dưới |
| test | `test/features/coin_rates/presentation/pages/price_screen_test.dart` | sửa | Nhóm `F10 stale error SnackBar`, test 3–6 |
| test | `test/integration/currency_picker_flow_test.dart` | sửa | Bỏ nhóm `F2 late result of the old currency (kept by F9)` và cụm "(and the F2 criterion it keeps)" trong comment đầu file; không đụng gì khác |

Không có interface, entity hay state mới; chữ ký `Future<void> fetchRates(String currency)` giữ nguyên.

## Luồng

1. Refresh khi SnackBar lỗi đang hiện: state `CoinRatesError` nên `fetchRates` đi tiếp, emit `CoinRatesLoading` → `listener` gọi `clearSnackBars()`, SnackBar trượt ra (250 ms) cùng lúc thanh tiến trình chạy → `CoinRatesLoaded`, hoặc `CoinRatesError` với SnackBar mới. Đổi loại tiền: như vậy, với currency mới.
2. Retry: `SnackBarAction` tự ẩn thanh của nó khi bấm (đã đọc mã nguồn `material_ui` 1.14.0), rồi như bước 1; `clearSnackBars()` thêm lần nữa vô hại.
3. Không tải lại: SnackBar ở lại cho tới khi bấm Retry (`SnackBar.persist` mặc định `true` khi có `action`), như 1.0.0.
4. Biên, lời gọi khi đang tải (bấm Retry trong 250 ms thanh đang trượt ra; timer F8 sau này): `fetchRates` trả về ngay, không request, không emit.
5. Biên, SnackBar xếp hàng: lỗi về khi thanh cũ còn đang trượt ra thì thanh mới xếp hàng; nếu ngay sau đó bắt đầu tải, `clearSnackBars()` bỏ luôn thanh đang chờ, còn `hideCurrentSnackBar()` sẽ để nó hiện cạnh lần tải mới.
6. Mở app: `CoinRatesLoading` đầu tiên đến khi chưa có SnackBar; `clearSnackBars()` không làm gì.

## Test cần viết

| # | Test | Thấy đỏ khi | Tiêu chí |
| --- | --- | --- | --- |
| 1 | Cubit, thay test `ignores a stale result…`: `does not call the use case again while a request is running`. Request `EUR` giữ bằng `Completer` riêng của test; trong lúc giữ gọi `fetchRates('JPY')` rồi `fetchRates('EUR')`; trả lời xong: `[Loading(EUR), Loaded(EUR)]`, use case `called(1)` | code hiện tại | F10 không có request thứ hai; F2 |
| 2 | Cubit: `loads again once the running request has failed`. Lần đầu `Left`, lần hai `Right`: `[Loading, Error, Loading, Loaded]`, `called(2)` | tạm đổi điều kiện chặn thành `state is! CoinRatesInitial` | F10 chỉ chặn khi đang chạy; F4 |
| 3–5 | Widget, bảng ba dòng: `hides the error SnackBar as soon as a load starts from <Refresh / Retry / the currency picker>`. `No internet connection` đang hiện → thao tác → chữ đó không còn; `fetchRates` được gọi một lần, đúng currency | Refresh, dropdown: code hiện tại. Retry xanh từ đầu vì `SnackBarAction` tự ẩn; vẫn viết vì B18 đòi và để giữ hành vi nếu sau này đổi nút | F10 ẩn khi bắt đầu tải |

Dựng test widget: state đi qua một `StreamController` gắn bằng `whenListen`; stub `fetchRates` đẩy `CoinRatesLoading(<currency>)` vào stream như Cubit thật. Sau khi bắt đầu tải: `pump()` rồi `pump(const Duration(seconds: 1))`, không dùng `pumpAndSettle` (thanh tiến trình chạy mãi).

Integration: commit cài đặt chỉ bỏ hai test F2 nói trên. Integration test của F10 do `tester` viết sau (giai đoạn 5). Khi giao việc, nhắc tester phủ lại tình huống đó theo F10: SnackBar lỗi đang hiện, đổi loại tiền với request đang giữ → SnackBar biến mất, chỉ một request được gửi, màn hình và dropdown kết thúc ở loại tiền vừa chọn.

## Tài liệu phải cập nhật

- ARCHITECTURE: mục 1 số test khớp số `tool/check.sh` in ra. Mục 3 bước 4 thêm "bắt đầu tải thì SnackBar lỗi đang hiện bị ẩn". Mục 4: nhãn `Loaded/Error --> Loading` của sơ đồ thành `fetchRates`; gạch "Chặn kết quả lỗi thời" thay bằng "Một lần tải một lúc (F10)": chặn ở đầu `fetchRates` khi `state is CoinRatesLoading`, mọi lần tải phải đi qua `fetchRates` (B10 dùng lại), nhờ đó kết quả cũ không thể về sau một lựa chọn mới (F2), câu kiểm sau `await` giữ theo CONVENTIONS; gạch SnackBar thêm `clearSnackBars()` khi sang `CoinRatesLoading`. Mục 9: dòng Cubit "bỏ kết quả lỗi thời" thành "bỏ qua lời gọi khi đang tải (use case một lần), tải lại được sau lỗi"; dòng Page thêm "SnackBar lỗi ẩn khi bắt đầu tải bằng Refresh / Retry / đổi loại tiền, không tự ẩn theo thời gian"; dòng `currency_picker_flow_test.dart` bỏ phần F2.
- MANUAL_TEST: mục 5, ST-F10-01 thành `Áp dụng`, dời dòng xuống ngay sau ST-F9-02 (nhóm ca ngắt mạng, thứ tự smoke). Mục 6: thêm ca, chép nguyên từ mục 7, ngay sau ST-F9-02, kèm câu "Phần 'không có request thứ hai' của F10…". Mục 7: bỏ ca và câu đó.
- USER_MANUAL mục 4, sau câu đầu: "Thanh thông báo ở lại cho tới khi bạn bấm Retry, Refresh hoặc đổi loại tiền, và biến mất ngay khi lần tải mới bắt đầu." Không đổi dòng phiên bản.
- CHANGELOG "Chưa phát hành", nhóm **Đổi**, thêm: thanh thông báo lỗi biến mất ngay khi bắt đầu tải lại (Refresh, Retry hoặc đổi loại tiền), không còn nằm cạnh lần tải mới (F10).
- BACKLOG: tick B18. `design/README.md`: B18 thành `đã cài đặt`. CONVENTIONS, TESTING, LESSONS: không đổi.

## Ngoài phạm vi

- Integration test của F10 (`tester`); làm chặt test F9 (B27); sửa tài liệu thuộc B23.
- Bỏ câu kiểm sau `await`, sửa CONVENTIONS.
- Đổi `duration`, kiểu, vị trí SnackBar; đổi `hideCurrentSnackBar()` trong nhánh lỗi.
- Timer, tự làm mới, lỗi im lặng (F8, B10).

## Rủi ro và câu hỏi mở

- Nhánh "currency khác" sau `await` không còn đường tới và không test được. Giữ vì CONVENTIONS mục 2 (presentation); bỏ nó là đổi quy ước, việc của `architect`, đề xuất xét cùng B10.
- Cho B10: chặn dựa vào việc mọi lần tải emit `CoinRatesLoading` trước `await`. Nếu F8 làm mới mà không emit Loading (ST-F8-01 đòi thanh tiến trình chạy, nên hiện chưa phải), điều kiện chặn phải đổi. Lần tự làm mới cũng sẽ ẩn SnackBar lỗi đang hiện, khớp mục tiêu của ST-F10-01; B10 xác nhận.
- Commit cài đặt bỏ hai test trong file của `tester`; ghi lý do trong thân commit. Ở tầng integration, F2 không có bài riêng cho tới khi tester thêm bài F10.
- Không có câu hỏi làm đổi yêu cầu.
