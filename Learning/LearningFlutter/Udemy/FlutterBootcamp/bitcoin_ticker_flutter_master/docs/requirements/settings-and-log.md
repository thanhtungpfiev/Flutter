# Yêu cầu: Cài đặt và log

Log chẩn đoán, bảng `Settings`, mức log. Trạng thái của từng yêu cầu ở [REQUIREMENTS.md](../REQUIREMENTS.md) mục 2.

## F15 — Ghi log ra file để chẩn đoán lỗi

Vì sao: bản release không có console và app bỏ mất lỗi gốc, nên khi người dùng báo "không tải được giá" thì không biết do proxy, DNS, chứng chỉ hay nội dung trả về lạ. Người dùng chốt phạm vi ngày 2026-12-27 và các con số ngày 2026-12-28.

- **Chỗ lưu**
  - `%LOCALAPPDATA%\bitcoin_ticker\logs\`, file văn bản UTF-8.
  - Mỗi lần mở app là một file mới, tên là ngày giờ của máy lúc tạo file, dạng `YYYY-MM-DD_HHmmss.log`, ví dụ `2026-12-28_140532.log`; trùng tên thì thêm `-2`, `-3`… trước `.log`, không ghi vào file có sẵn.
  - Hai cửa sổ app mở cùng lúc thì mỗi cửa sổ một file.
  - Mở được file bằng Notepad trong lúc app đang chạy.
- **Sang file mới khi app đang mở**
  - Khi file đang ghi sắp vượt 10 MB (10 × 1024 × 1024 byte), hoặc khi qua nửa đêm.
  - Không file nào vượt 10 MB, không file nào chứa dòng của hai ngày, không mất và không cắt đôi sự kiện nào ở chỗ chuyển.
  - Dòng đầu của file tiếp theo ghi tên file trước.
- **Dạng dòng**
  - Mỗi sự kiện bắt đầu bằng ngày, giờ tới mili giây, độ lệch GMT và mức, ví dụ `2026-12-28 14:05:32.123 +07:00 INFO`; ngay sau mức là vị trí trong mã nguồn, theo F17.
  - Có bốn mức `DEBUG`, `INFO`, `WARNING`, `ERROR`, chia như ở "Ghi những gì".
  - F15 ghi từ mức `INFO` trở lên; chọn mức khác là việc của F16.
  - Nội dung bằng tiếng Anh.
  - Stack trace nằm ở các dòng ngay sau dòng lỗi.
  - Các sự kiện nằm đúng thứ tự xảy ra và có trong file chậm nhất 1 giây sau khi xảy ra, khi ổ đĩa ghi được bình thường.
- **Ghi những gì**:
  - `INFO`, dòng đầu của mọi file: phiên bản app, đúng nguyên giá trị `version` trong `pubspec.yaml` kể cả số build (ví dụ `1.3.0+4`), và file bắt đầu do mở app hay do ghi tiếp file trước.
  - Mỗi lần tải giá, kể cả tự làm mới: loại tiền, thời gian tải tính bằng mili giây, và kết quả. Thành công là `INFO`. Lỗi khi mở app hoặc do người dùng bấm (Refresh, Retry, đổi loại tiền) là `ERROR`; lỗi khi tự làm mới là `WARNING`.
  - Tải lỗi: loại và nội dung của lỗi gốc kèm stack trace; có phản hồi HTTP thì thêm status code. Phản hồi không dùng được (status khác 200, hoặc 200 nhưng nội dung sai dạng) thì thêm loại nội dung, độ dài, và 200 ký tự đầu của nội dung, viết gọn trên một dòng.
  - `WARNING`, lỗi đọc, ghi `local_store.json`: lỗi gốc kèm stack trace. Chưa có file thì không phải lỗi.
  - `ERROR`, lỗi không ai bắt, gồm lỗi khi dựng giao diện và lỗi bất đồng bộ: lỗi gốc kèm stack trace.
  - `INFO`, mỗi lần Cubit đổi state, gồm cả Cubit của bảng `Settings` ở F16 (người dùng chốt 2026-12-29): chỉ tên state.
  - `DEBUG`, chỉ có khi chọn mức `Debug` của F16: URL của mỗi request, status code và độ dài của phản hồi thành công, mỗi lần đọc và ghi `local_store.json`.
- **Không ghi**: giá của các coin (trừ khi nằm trong 200 ký tự đầu của phản hồi không dùng được). Đường dẫn thật của `%LOCALAPPDATA%` được thay bằng chính chữ `%LOCALAPPDATA%`, vì nó chứa tên đăng nhập Windows.
- **Giữ 5 ngày**
  - Giữ mọi file của hôm nay và của 4 ngày gần nhất có log trước đó, dù các ngày đó cách nhau bao lâu; ngày không mở app thì không tính.
  - File của các ngày cũ hơn bị xoá lúc mở app và mỗi lần sang file mới.
  - Chỉ xoá file có tên đúng dạng ở "Chỗ lưu", không đụng file khác trong thư mục.
- **Tổng tối đa 50 MB**: tổng các file log không vượt 50 MB (50 × 1024 × 1024 byte) khi chỉ mở một cửa sổ app. Sắp vượt thì xoá file cũ nhất trước, kể cả file còn trong 5 ngày; không xoá file đang ghi.
- **Không làm hỏng app**: không tạo được thư mục, không ghi hay không xoá được file, không có biến `LOCALAPPDATA`, hoặc việc ghi bị treo thì app vẫn mở, tải giá, lưu và hiện mọi thứ như khi không có log; không hiện lỗi nào. Lần ghi sau vẫn được thử lại.
- **Giao diện**
  - F15 không đổi gì; bảng cài đặt thuộc F16.
  - Người dùng vẫn chỉ thấy các câu của F5.
  - USER_MANUAL có cách tìm file log, và lời nhắc xem lại nội dung trước khi gửi cho người khác.

F15 đổi dòng đã duyệt sau. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| REQUIREMENTS mục 3, Bảo mật | Chỉ lưu loại tiền đã chọn, giá và thời điểm tải | Thêm log chẩn đoán theo F15; log chỉ nằm trên máy, app không tự gửi đi |

Cố ý không làm:

- Màn hình xem log.
- Tự gửi log đi.
- Cho người dùng đổi các con số 10 MB, 50 MB, 5 ngày.
- Ghi lại việc app bị Windows tắt đột ngột hoặc lỗi trong phần native.

## F16 — Bảng cài đặt và chọn mức log

Mockup người dùng đã chọn ngày 2026-12-28: [HTML](../design/mockups/F16-settings.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](../design/mockups/F16-settings.png). Mockup chỉ minh họa; chỗ nào lệch thì các tiêu chí dưới là chuẩn. Phần `Theme` trong mockup thuộc F14. Nền phía sau bảng và màu câu mô tả mức log theo F18, mockup chưa có.

- **Nút cài đặt**
  - Nút tròn hình bánh răng ở góc trên bên phải, phía trên các thẻ, chú thích `Settings` khi rê chuột.
  - Luôn thấy và bấm được ở mọi trạng thái, kể cả đang tải và đang có lỗi.
  - Ở 350 × 470 với cỡ chữ Windows 100%, nút này, ba thẻ, thanh đáy, và cả thông báo lỗi khi có, nằm trọn trong cửa sổ, không cần cuộn, không phần nào che phần nào.
- **Bảng `Settings`**
  - Bảng kính ở giữa cửa sổ, đè lên giá.
  - Đóng bằng nút ✕, Esc hoặc bấm ra ngoài; bấm ra ngoài chỉ đóng bảng, không kích hoạt thứ nằm dưới.
  - Ở 350 × 470 với cỡ chữ Windows 100%, cả bảng nằm trọn trong cửa sổ, không cần cuộn, kể cả lúc không ghi được log; cỡ chữ lớn hơn thì cuộn được trong bảng.
- **Chọn mức log**: năm ngăn `Debug`, `Info`, `Warning`, `Error`, `Off`; ngăn đang chọn được tô nền, có một câu mô tả mức đó ngay dưới. Bấm một ngăn là có hiệu lực ngay, không cần nút xác nhận hay mở lại app.
- **Mỗi mức ghi gì**: mỗi mức ghi các dòng của mức đó và của mọi mức nặng hơn, theo cách chia ở F15: `Debug` ghi tất cả; `Info` ghi `INFO`, `WARNING`, `ERROR`; `Warning` ghi `WARNING`, `ERROR`; `Error` chỉ ghi `ERROR`. Dòng đầu file của F15 và dòng đổi mức được ghi ở mọi mức trừ `Off`.
- **Dòng đổi mức**
  - Mỗi lần đổi mức ghi một dòng gồm mức cũ và mức mới.
  - Chuyển sang `Off` thì dòng này là dòng cuối trước khi ngừng ghi.
  - Mở app khi đang ở `Off` thì không tạo file log; chọn lại mức khác thì ghi tiếp, chưa có file thì tạo.
  - Quy tắc giữ 5 ngày của F15 vẫn chạy khi ở `Off`.
- **Nhớ mức**
  - Mở lại app thì dùng mức lần trước, áp dụng từ dòng log đầu tiên.
  - Chưa từng chọn, hoặc giá trị đã lưu không đọc được hay không phải một trong năm mức, thì dùng `Info`.
  - Ổ đĩa treo khi đọc `local_store.json` lúc mở app: đợi tối đa 5 giây rồi mở với `USD` và mức `Info`, không ghi đè lựa chọn đã lưu (người dùng chốt 2026-12-28).
  - Lưu thất bại thì mức vẫn đổi cho tới khi đóng app, không hiện lỗi.
  - Loại tiền và giá đã lưu còn nguyên.
- **Console, chỉ ở bản chạy từ mã nguồn** (`fvm flutter run`, bản debug)
  - Các dòng log được in ra console, cùng nội dung như trong file, có màu theo mức như ở F17, theo một mức riêng, độc lập với mức của file. Dòng `App … started` và dòng đổi mức của file là `INFO` bình thường ở console: mức `Warning`, `Error` không in chúng (người dùng chốt 2026-12-28).
  - Không ghi được file thì console vẫn in.
  - Lỗi không ai bắt luôn hiện ở console đúng một lần, kể cả ở `Off`, theo dạng Flutter tự in, không theo dạng dòng log (người dùng chốt 2026-12-28).
  - Bản release không in gì ra console.
- **Bảng mức log của console, chỉ ở bản chạy từ mã nguồn**
  - `Ctrl + Shift + L` mở một bảng kính nhỏ tên `Console log level`, có năm ngăn và câu mô tả như phần mức log của `Settings`; nhấn lại `Ctrl + Shift + L`, nút ✕, Esc hoặc bấm ra ngoài thì đóng.
  - Phím tắt chạy được ở mọi trạng thái của app; đang mở bảng khác thì bảng đó đóng lại, mỗi lúc chỉ có một bảng.
  - Chọn là có hiệu lực ngay, không ghi dòng đổi mức vào file; dòng đổi state của F15 thì vẫn có.
  - Quy tắc nhớ mức và mức mặc định `Info` như của file, lưu riêng.
  - Ở bản release, phím tắt không làm gì.
  - Trong giao diện không có gì nhắc tới bảng này.
- **Thông tin**: `Version` (phiên bản app), `Log file` (tên file đang ghi; `None` khi ở `Off` hoặc không ghi được), `Folder` (viết `%LOCALAPPDATA%\bitcoin_ticker\logs`, không viết đường dẫn thật), `Size` (tổng dung lượng các file log trên mức tối đa, dạng `3.2 MB of 50 MB`, tính lúc mở bảng).
- **Nút `Open log folder`**: mở thư mục log bằng File Explorer; thư mục chưa có thì tạo rồi mở. File Explorer không chạy được thì màn hình không báo gì, chỉ ghi một dòng `WARNING` vào log (người dùng chốt 2026-12-29).
- **Không ghi được log**: lần ghi gần nhất bị lỗi hoặc không tạo được thư mục thì bảng hiện `Cannot write to the log folder` kèm hình tam giác, `Size` là `Unknown`, nút `Open log folder` bị khóa. Ngoài bảng này không chỗ nào khác báo.
- **Bàn phím và trình đọc màn hình**
  - Tab tới nút bánh răng, Enter hoặc Space mở.
  - Khi bảng mở, Tab chỉ đi trong bảng; phím mũi tên di chuyển giữa các ngăn, Enter hoặc Space chọn, chỉ di chuyển thì chưa đổi.
  - Đóng bảng thì về lại nút bánh răng.
  - Luôn thấy rõ đang đứng ở đâu.
  - Trình đọc màn hình biết tên nút, tên từng ngăn và ngăn nào đang chọn.
- **Độc lập với việc tải giá**: mở, đóng bảng hay đổi mức log không gửi request, không đếm lại 60 giây của F8, không ẩn thông báo lỗi, không đổi giá và nhãn giờ. App tự làm mới trong lúc bảng mở thì bảng vẫn mở.

F16 đổi các dòng đã duyệt sau, người dùng duyệt ngày 2026-12-28. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| F11 | Ba thẻ giá và thanh đáy nằm trọn trong cửa sổ | Thêm nút cài đặt; con số 350 × 470 không đổi |
| F13, Kính | Chỉ thanh đáy, bảng chọn và thông báo lỗi là kính | Thêm bảng `Settings` và bảng `Console log level` |
| REQUIREMENTS mục 3, Bảo mật | Chỉ lưu loại tiền đã chọn, giá và thời điểm tải | Thêm mức log đã chọn của file và của console |

Cố ý không làm:

- Phím tắt để mở bảng `Settings`.
- Xem nội dung log trong app.
- Mật khẩu hay chế độ riêng cho engineer.
- Nút xoá log.

## F17 — Log ghi vị trí trong mã nguồn, console có màu theo mức

Vì sao: đọc một dòng log thì chưa biết nó đến từ đâu trong code, và trên console các mức trông giống nhau. Người dùng chốt ngày 2026-12-28.

- **Vị trí**
  - Ngay sau mức, trước nội dung, dạng `[<tên file>:<số dòng> <hàm>]`, ví dụ `2026-12-28 23:13:05.412 +07:00 INFO [coin_rates_cubit.dart:141 CoinRatesCubit.fetchRates] Loaded USD in 412 ms`.
  - Có ở cả bốn mức, trong file lẫn trên console, ở bản release cũng như bản chạy từ mã nguồn.
  - Chỉ ghi tên file, không ghi thư mục. Hàm thuộc một lớp thì ghi `Lớp.hàm`; code nằm trong hàm không tên thì ghi hàm bao ngoài nó.
- **Trỏ vào đâu**
  - Vào hàm thật sự làm việc được ghi, không vào hàm chung chỉ để ghi log hộ: dòng đổi state trỏ vào hàm đã đổi state, dòng đọc, ghi `local_store.json` trỏ vào hàm đọc, ghi.
  - Dòng tải giá bị lỗi trỏ vào hàm tải giá; nơi lỗi phát sinh vẫn nằm trong stack trace ngay dưới như F15.
  - Lỗi không ai bắt trỏ vào dòng đầu tiên thuộc code của app trong stack trace; không có dòng nào của app thì lấy dòng đầu của stack trace.
- **Không có vị trí**
  - Dòng đầu file (`App … started` và `App …, continued from …`) không ghi vị trí. Dòng đổi mức vẫn có.
  - Không lấy được vị trí (ví dụ lỗi không có stack trace) thì bỏ cả cặp ngoặc vuông, sự kiện vẫn được ghi.
- **Màu trên console**, chỉ ở bản chạy từ mã nguồn
  - Tô cả sự kiện, gồm cả stack trace: `DEBUG` xám, `INFO` xanh lá, `WARNING` vàng, `ERROR` đỏ. Dòng `App … started` là `INFO` nên cũng xanh lá.
  - Hết mỗi sự kiện thì màu trở lại bình thường, không lem sang chữ do Flutter in.
  - Bỏ phần màu đi thì nội dung giống hệt trong file. File log không chứa mã màu.
- Mọi tiêu chí khác của F15 và F16 giữ nguyên, kể cả 10 MB, 50 MB, việc thay `%LOCALAPPDATA%`, và việc không ghi giá.

F17 đổi các dòng đã duyệt sau. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| F15, Dạng dòng | Mỗi sự kiện bắt đầu bằng ngày, giờ, độ lệch GMT và mức | Thêm vị trí ngay sau mức, theo F17 |
| F16, Console | In ra console cùng nội dung như trong file | Thêm màu theo mức ở console, theo F17 |

Cố ý không làm:

- Tô màu lỗi không ai bắt trên console: Flutter tự in lỗi đó, như F16.
- Tắt màu hoặc đổi màu. Chuyển output của `flutter run` vào một file thì file đó có mã màu.
- Bấm vào vị trí để mở file trong editor.

## F18 — Tối nền phía sau bảng `Settings` và `Console log level`

Vì sao: khi bảng mở, giá và ký hiệu coin phía sau vẫn sáng, bị cắt ngang ở mép bảng nên rối mắt, và trông như vẫn bấm được dù đang bị chặn. Câu mô tả mức log cùng màu với các giá trị ngay dưới nên khó tách. Người dùng chốt ngày 2026-12-29.

- **Nền phía sau**
  - Khi một trong hai bảng mở, mọi thứ ngoài bảng trong cửa sổ được phủ màu `#191A21` 60%: các thẻ, nút bánh răng, thanh đáy, và cả thanh tiến trình, thông báo lỗi khi có. Thanh tiêu đề Windows không đổi.
  - Bảng nằm trên lớp phủ: chữ, nút và ngăn chọn trong bảng không bị phủ.
  - Như nhau ở mọi trạng thái (bình thường, đang tải, lỗi, chưa có dữ liệu, dữ liệu cũ) và ở mọi cỡ cửa sổ từ 350 × 470; đổi cỡ cửa sổ lúc bảng mở thì lớp phủ vẫn kín cửa sổ.
  - Tối đi và sáng lại tức thì, cùng lúc bảng hiện và mất, không có hiệu ứng.
  - Từ bảng này chuyển sang bảng kia thì vẫn chỉ một lớp phủ, không đậm hơn.
- **Câu mô tả mức log** có màu theo mức đang chọn, gần giống màu trên console của F17. Người dùng chốt ngày 2026-12-29 sau khi thử bản cả năm mức cùng màu `#CECFCC` (B60) và không thấy khác; B61 đổi.
  - `Info` xanh lá `#50FA7B`, `Warning` cam `#FFB86C`, `Error` đỏ pha sáng từ `#FF5555`, `Debug` và `Off` xám nhạt `#CECFCC` như các nhãn. Đỏ gốc chỉ đạt 3,94:1 nên mã đỏ do `ui-designer` đo và chốt ở B61.
  - Tô cả câu, ở cả hai bảng. Đổi mức thì màu đổi tức thì cùng lúc với câu.
  - Chỉ câu mô tả có màu: năm ngăn, các nhãn và các giá trị bên dưới (`#F8F8F2`) giữ nguyên. Cảnh báo không ghi được log vẫn màu cam kèm hình, nên phân biệt được với câu của `Warning`.
- **Tương phản**: mọi chữ trong hai bảng vẫn từ 4,5:1 trở lên như F13. Chữ bị lớp phủ che ở phía sau không tính, vì lúc đó không dùng được.
- **Bản Sáng của F14**: nền phía sau cũng tối đi; câu mô tả cũng có màu theo mức, `Debug` và `Off` dùng màu của nhãn. Màu câu mô tả, màu và độ đậm lớp phủ do `ui-designer` đo và chốt ở B49, sao cho mọi chữ trong bảng vẫn từ 4,5:1 trở lên.
- Mọi tiêu chí khác của F16 giữ nguyên, gồm cách mở, đóng, bấm ra ngoài, bàn phím, trình đọc màn hình và việc bảng nằm trọn trong cửa sổ 350 × 470.

F18 đổi các dòng đã duyệt sau. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| F14, Bản Tối | Mọi màu giữ nguyên như F13 ở 1.3.0; chỉ thêm công tắc trong bảng `Settings` | Thêm lớp phủ phía sau hai bảng, theo F18 |
| F14, Bản Sáng | Chưa nói tới nền phía sau bảng | Nền phía sau hai bảng cũng tối đi, theo F18 |

Cố ý không làm:

- Tối nền khi mở bảng chọn loại tiền: bảng đó gắn với thanh đáy, và nút loại tiền trên thanh vẫn bấm được để đóng.
- Hiệu ứng mờ dần.
- Đổi màu trên console cho trùng hẳn: console giữ vàng cho `WARNING` như F17.
- Tô màu ngăn đang chọn theo mức: ngăn giữ màu tím như mọi thứ đang chọn trong app.
- Đổi cỡ chữ, đệm hay khe của hai bảng: chỗ trống đang dành cho phần `Theme` của F14.
