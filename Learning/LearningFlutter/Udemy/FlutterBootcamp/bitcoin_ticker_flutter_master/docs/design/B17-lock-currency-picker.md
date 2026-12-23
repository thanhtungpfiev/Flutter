# B17 — F9: Khóa dropdown loại tiền khi đang tải

Yêu cầu: F9 (giữ F2) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không — chỉ sửa một widget của `presentation`; state, Cubit, DI, xử lý lỗi, package và thư mục không đổi

## Quyết định đáng chú ý

- Trong lúc tải, danh sách loại tiền bị tắt theo đúng điều kiện đang tắt nút Refresh, nên hai thứ luôn khóa và mở cùng lúc. Chỉ sửa `price_screen.dart`; Cubit, state và package giữ nguyên.
- Danh sách bị tắt vẫn hiện loại tiền đang tải, chữ và mũi tên chuyển sang màu tắt của theme, chuột lẫn bàn phím đều không mở được. Đã đọc mã nguồn `material_ui` 1.14.0: `DropdownButton` có `onChanged: null` làm đúng ba điều đó, không cần `disabledHint`.
- Giữ nguyên việc Cubit bỏ kết quả về muộn (F2): Retry trên thông báo lỗi cũ vẫn bắt đầu được một lần tải khác trong lúc đang tải, cho tới khi F10 (B18) chặn hẳn.
- Ca thủ công "Đổi loại tiền liên tiếp" (ST-F2-02) bị bỏ vì không còn làm được; ST-F9-01 và ST-F9-02 bắt đầu áp dụng.
- Đã loại: bọc bằng `IgnorePointer` (không xám, bàn phím vẫn mở được); thêm cờ đang tải vào state (thừa, `CoinRatesLoading` đã nói điều đó); chặn trong Cubit (việc của F10).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `lib/features/coin_rates/presentation/pages/price_screen.dart` | sửa | Trong `builder`: biến cục bộ `isLoading = state is CoinRatesLoading`, dùng chung cho thanh tiến trình, `onPressed` của Refresh và `onChanged` của `DropdownButton<String>` (`null` khi `isLoading`). Giữ nguyên `value: state.currency` và `items` |
| test | `test/features/coin_rates/presentation/pages/price_screen_test.dart` | sửa | Nhóm `F9 currency picker`, các test ở dưới |

Không có interface, entity hay state mới. `coin_rates_cubit.dart`, `coin_rates_state.dart` và test cubit không đổi.

## Luồng

1. Bình thường: chọn `EUR` → Cubit phát `CoinRatesLoading('EUR')` → thanh tiến trình chạy, Refresh tắt, danh sách hiện `EUR` màu xám, bấm không mở → `CoinRatesLoaded` → cả ba bật lại.
2. Lỗi: `CoinRatesLoading` → `CoinRatesError` → danh sách bật lại, vẫn hiện loại tiền vừa chọn; SnackBar có Retry như cũ.
3. Mở app: `main.dart` gọi `fetchRates` ngay khi tạo Cubit, nên danh sách khóa từ khung hình đầu tới khi tải xong. `CoinRatesInitial` không phải đang tải, danh sách bật (giống Refresh).
4. Biên: bấm Retry trên SnackBar cũ trong lúc đang tải (chưa có F10) bắt đầu một lần tải khác; kết quả của lần trước bị Cubit bỏ vì `state.currency` đã khác. Đây là lý do giữ chặn kết quả lỗi thời.

## Test cần viết

Widget, `price_screen_test.dart`, nhóm `F9 currency picker`. Test 1 và 2 phải đỏ trên code hiện tại; test 3 phải thấy đỏ khi tạm cho `onChanged` luôn là `null` (khóa vĩnh viễn).

| # | Test | Tiêu chí F9 |
| --- | --- | --- |
| 1 | `greys out the picker and keeps showing the currency being loaded`: `CoinRatesLoading('EUR')`, thấy đúng một `EUR`, màu chữ (`DefaultTextStyle.of` của nó) là `Theme.of(context).disabledColor` | hiện xám, vẫn hiện loại tiền đang tải |
| 2 | `does not open the currency list while loading`: bấm danh sách, `pump()` + `pump(const Duration(seconds: 1))` (không dùng `pumpAndSettle` vì thanh tiến trình chạy vô hạn nên không bao giờ lặng), không thấy `GBP`; `fetchRates` không được gọi | bấm vào không mở danh sách |
| 3 | `lets the user pick a currency again after <rates load / loading fails>`: bảng hai dòng; `whenListen` từ `CoinRatesLoading('EUR')` sang `CoinRatesLoaded` / `CoinRatesError` như test Retry hiện có; bấm danh sách, chọn `GBP`, `fetchRates('GBP')` được gọi một lần | tải xong, thành công hay lỗi, bật lại |
| 4 | Cubit, không sửa: `ignores a stale result when another currency was picked meanwhile` vẫn xanh | F2 vẫn giữ |

Finder: khi danh sách đóng, các mục chưa chọn nằm trong `IndexedStack` và bị `find.text` bỏ qua vì offstage (Flutter 3.50.1), nên `find.text('GBP')` chỉ thấy khi danh sách đã mở. Integration test của F9 do `tester` viết sau, không thuộc commit cài đặt.

## Tài liệu phải cập nhật

- ARCHITECTURE: mục 1 số test khớp số `tool/check.sh` in ra; mục 3 bước 4 thêm "dropdown loại tiền bị tắt"; mục 4 gạch "Chặn kết quả lỗi thời": bỏ ví dụ đổi nhanh USD → EUR, nêu lý do giữ ở luồng 4; mục 9 dòng Page thêm "dropdown tắt khi loading, bật lại sau Loaded / Error".
- MANUAL_TEST mục 5: ST-F2-02 thành `Đã bỏ: F9 không còn cho đổi liên tiếp; tiêu chí F2 về kết quả cũ vẫn được test cubit giữ`. ST-F9-01, ST-F9-02 thành `Áp dụng`; dời dòng ST-F9-01 xuống ngay sau ST-F2-02, ST-F9-02 ngay sau ST-F4-02 (thứ tự chạy smoke). Mục 6: thêm hai ca đó, chép nguyên từ mục 7, theo thứ tự bảng; bỏ phần chi tiết của ST-F2-02 (dòng trong bảng giữ mã và lý do). Mục 7: bỏ hai ca đã dời.
- USER_MANUAL: mục 2, dòng "Thanh chọn loại tiền" thêm "mờ đi trong lúc đang tải"; mục 3 "Đổi loại tiền" thêm: trong lúc đang tải (thanh tiến trình chạy) danh sách mờ đi và không mở được, giống nút Refresh; tải xong, kể cả khi lỗi, thì chọn lại được. Không đổi dòng phiên bản (việc của `/release`).
- CHANGELOG "Chưa phát hành": thay "Chưa có thay đổi nào." bằng nhóm **Đổi**, một dòng: danh sách chọn loại tiền mờ đi và không mở được trong lúc đang tải giá; tải xong, kể cả khi lỗi, thì chọn lại được (F9).
- BACKLOG: tick B17. LESSONS: không có.

## Ngoài phạm vi

- Bỏ qua lời gọi `fetchRates` khi đang tải; ẩn SnackBar cũ khi bắt đầu tải: F10 (B18).
- Đổi state, Cubit, DI; đổi màu, kiểu hay `disabledHint` của danh sách.
- Bỏ hay sửa chặn kết quả lỗi thời và test cubit của nó.

## Rủi ro và câu hỏi mở

- Theme tối của app: chữ tắt là trắng 38% trên nền xanh nhạt; nút Refresh khi tắt cũng mờ đi tương tự. Nếu lúc sanity thấy khó nhận ra thì đó là yêu cầu mới, không chỉnh trong B17.
- Cho B10 (F8): lần tự làm mới có thể bắt đầu lúc danh sách đang mở; mục chọn lúc đó bị bỏ qua, vì `DropdownButton` gọi `onChanged` hiện tại (đã là `null`) khi danh sách đóng. Hiện chưa xảy ra được: danh sách đang mở thì lần bấm ra ngoài chỉ đóng nó, không tới Refresh hay Retry.
- Không có câu hỏi làm đổi yêu cầu.
