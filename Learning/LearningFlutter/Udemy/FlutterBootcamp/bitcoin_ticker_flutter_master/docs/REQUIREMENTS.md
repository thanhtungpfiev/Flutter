# Yêu cầu — bitcoin_ticker

Tài liệu này chốt app phải làm gì và đạt ngưỡng nào. Kiến trúc nằm ở [ARCHITECTURE.md](ARCHITECTURE.md), việc cần làm nằm ở [BACKLOG.md](BACKLOG.md).

## 1. Mục đích và phạm vi

App desktop một màn hình, hiển thị giá BTC, ETH, LTC theo một loại tiền pháp định do người dùng chọn. Dữ liệu lấy từ CoinGecko `GET /api/v3/simple/price`, không cần API key.

Project này đồng thời là **app mẫu**: quy trình và bộ tài liệu ở đây sẽ được rút thành template cho các app khác trong repo.

| Trong phạm vi | Ngoài phạm vi |
| --- | --- |
| Windows desktop | Android, iOS, macOS, Web |
| Xem giá hiện tại của 3 coin | Biểu đồ, lịch sử giá, cảnh báo giá |
| 21 loại tiền trong `currenciesList` | Người dùng tự thêm coin hoặc loại tiền |
| Giao diện tiếng Anh | Đa ngôn ngữ |
| Lưu cục bộ trên máy | Tài khoản, đồng bộ giữa các máy |

## 2. Yêu cầu chức năng

Mỗi yêu cầu có tiêu chí chấp nhận kiểm được bằng test tự động.

### Đã có

| Mã | Yêu cầu | Tiêu chí chấp nhận |
| --- | --- | --- |
| F1 | Xem giá 3 coin theo loại tiền đang chọn | Mỗi coin một thẻ gồm tên coin, mã, giá dạng `46,942.50` và mã loại tiền, tách riêng nhau; số thập phân theo từng loại tiền; có phân cách hàng nghìn |
| F2 | Đổi loại tiền | Chọn trong bảng chọn loại tiền thì tải lại giá; kết quả của loại tiền cũ về muộn không ghi đè loại tiền mới |
| F3 | Biết app đang tải | Thanh tiến trình trên thanh đáy; nút Refresh bị tắt trong lúc tải |
| F4 | Tải lại thủ công | Nút Refresh trên thanh đáy; nút Retry trên thông báo lỗi |
| F5 | Thông báo lỗi dễ hiểu | Đúng bảng message ở mục 5 của ARCHITECTURE.md; không bao giờ hiện status code hay `e.toString()` |
| F6 | Nhớ loại tiền đã chọn | Mở lại app thì nút loại tiền và giá dùng loại tiền lần trước. Giá trị đã lưu không nằm trong `currenciesList` thì dùng `defaultCurrency`. Lưu thất bại không chặn việc xem giá |
| F7 | Hiện giá đã lưu | Mỗi lần tải thành công thì lưu giá kèm thời điểm, theo từng loại tiền. Mở app hoặc đổi loại tiền: nếu có giá đã lưu thì hiện ngay kèm nhãn giờ (F12), rồi thay bằng giá mới khi tải xong. Tải lỗi thì giữ giá đã lưu và nhãn. Tải lại cùng loại tiền khi đang có giá (Refresh, Retry): giá ở nguyên trên thẻ trong lúc tải. Chưa từng tải được thì hiện `?` như hiện tại. Dữ liệu lưu bị hỏng thì coi như không có |
| F8 | Tự làm mới giá | Tự tải lại mỗi 60 giây khi app đang mở. Không bao giờ có hai request chạy cùng lúc. Bấm Refresh hoặc đổi loại tiền thì đếm lại từ đầu; mở bảng chọn loại tiền cũng đếm lại từ đầu, để app không tự làm mới trong lúc người dùng đang chọn. Lần tự làm mới bị lỗi thì giữ giá đang hiện, **không** bật thông báo lỗi; chỉ lỗi do người dùng chủ động (mở app, Refresh, Retry, đổi loại tiền) mới bật thông báo lỗi. Timer dừng khi Cubit đóng |
| F9 | Khóa chọn loại tiền khi đang tải | Trong lúc tải (thanh tiến trình đang chạy), nút loại tiền bị tắt giống nút Refresh: mờ đi, vẫn hiện loại tiền đang tải, bấm vào không mở bảng chọn. Tải xong, dù thành công hay lỗi, nút bật lại. Tiêu chí của F2 (kết quả của loại tiền cũ về muộn không ghi đè) vẫn giữ |
| F10 | Không còn thông báo lỗi cũ khi tải lại | Ngay khi bắt đầu một lần tải mới (Refresh, Retry, đổi loại tiền hay tự làm mới của F8), thông báo lỗi đang hiện bị ẩn. Khi đang có một request chạy, mọi yêu cầu tải khác bị bỏ qua, không có request thứ hai. Như bản 1.0.0, thông báo lỗi (có nút Retry) không tự ẩn theo thời gian: nó ở lại cho tới khi người dùng bấm Retry hoặc một lần tải mới bắt đầu |
| F11 | Kích thước cửa sổ tối thiểu | Windows không cho kéo cửa sổ nhỏ hơn một kích thước tối thiểu. `architect` đo con số (rộng × cao) trên app thật và ghi vào ARCHITECTURE.md. Ở đúng kích thước đó: ba thẻ giá và thanh đáy nằm trọn trong cửa sổ, không cần cuộn; chuỗi giá dài nhất trong 21 loại tiền (ví dụ BTC theo `RUB`) không bị cắt và không xuống dòng; bảng chọn loại tiền mở được và chọn được. Kích thước lúc mở app (1280 × 720) không đổi. Bố cục được kiểm bằng widget test ở đúng kích thước tối thiểu; giới hạn kéo cửa sổ được kiểm bằng ca thủ công |
| F12 | Luôn hiện giờ của giá | Trên thẻ có giá thì luôn có nhãn ghi giá đó được tải lúc nào, ở mọi trạng thái (tải xong, đang tải, tải lỗi, giá lấy từ bản lưu); thẻ hiện `?` thì không có nhãn. Nhãn nằm trên thanh đáy, cạnh nút Refresh, có ngày, giờ, phút, giây theo giờ của máy (24 giờ) và múi giờ của máy viết theo độ lệch GMT, dạng `Prices from 24 Dec, 14:05:32 GMT+7` (múi giờ lẻ thì `GMT+5:30`); ở kích thước cửa sổ tối thiểu (F11) không vừa thì tách nhãn thành hai dòng (`Prices from 24 Dec,` và `14:05:32 GMT+7`), giữ đủ chữ. Mỗi lần tải thành công (mở app, Refresh, Retry, đổi loại tiền, tự làm mới), nhãn đổi sang giờ của lần tải đó cùng lúc với giá, kể cả khi con số không đổi. Đổi loại tiền thì nhãn theo giá của loại tiền mới. Nhãn có màu bình thường khi giá đến từ lần tải gần nhất; có màu cảnh báo khi giá lấy từ bản lưu hoặc lần tải gần nhất bị lỗi. Trong lúc tải lại cùng loại tiền, giờ và màu của nhãn giữ nguyên tới khi có kết quả. Cả hai màu có độ tương phản với nền kính, kể cả khi phía sau là chỗ sáng nhất, từ 4,5:1 trở lên; màu cảnh báo đi kèm hình tam giác. Nhãn và nút Refresh không bị cắt ở kích thước cửa sổ tối thiểu |
| F13 | Giao diện Dracula + kính | Xem các nhóm tiêu chí ngay dưới bảng |

### Chi tiết F13

Mockup người dùng đã chọn ngày 2026-12-25: [hướng A](design/mockups/F13-dracula-glass.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](design/mockups/F13-dracula-glass.png). Mockup minh họa phong cách; chỗ nào lệch thì các tiêu chí dưới là chuẩn.

Tiêu chí của F13:

- **Màu**: mọi màu lấy từ bảng Dracula (`#282A36`, `#21222C`, `#191A21`, `#44475A`, `#F8F8F2`, `#BD93F9`, `#FF79C6`, `#8BE9FD`, `#50FA7B`, `#FFB86C`, `#FF5555`) hoặc pha từ các màu đó. BTC, ETH, LTC mỗi coin một màu nhận diện: tím, hồng, xanh cyan. Mọi chữ có tương phản từ 4,5:1 trở lên, kể cả chữ trên kính khi phía sau là chỗ sáng nhất có thể; phần tử đang bị khóa không tính.
- **Thẻ giá**: mỗi coin một thẻ, nền đặc, gồm tên coin (`Bitcoin`), mã (`BTC`), giá và mã loại tiền, tách riêng nhau; giá là chữ lớn nhất trên thẻ. Chưa có giá thì chỗ giá hiện `?`. Định dạng số như F1. Có hình ký hiệu coin trang trí, trình đọc màn hình bỏ qua hình này.
- **Bố cục**: ba cột khi chuỗi giá dài nhất của F11 (`99,999,999.99`) nằm trọn một dòng trong cột ở cỡ chữ giá lớn; hẹp hơn thì ba hàng. `ui-designer` đo ngưỡng (ước tính 1160 px) và ghi vào UI_GUIDELINES.md. Mọi tiêu chí của F11 vẫn đúng ở 350 × 470. Nội dung cao hơn cửa sổ thì cuộn được, và cuộn tới cuối thì thanh đáy không che thẻ nào.
- **Thanh đáy**: một thanh kính nổi sát đáy, luôn thấy, gồm nút loại tiền, nhãn giờ của F12 và nút Refresh; thanh tiến trình của F3 nằm trên thanh này. Trong cửa sổ không còn `AppBar` và dòng `Coin Ticker`; tên app chỉ ở thanh tiêu đề Windows. Khi nhãn mang màu cảnh báo thì có thêm một dấu hiệu không phải màu (biểu tượng hoặc hình dạng khác lúc bình thường).
- **Bảng chọn loại tiền**: bấm nút loại tiền thì mở bảng kính ngay trên thanh đáy, hiện đủ 21 mã cùng lúc, không cuộn, kể cả ở 350 × 470; mã đang dùng được tô màu. Đóng khi chọn xong, bấm ra ngoài, bấm lại nút, hoặc Esc; ba cách sau không đổi loại tiền và không tải lại. Bàn phím: Tab tới nút, Enter mở, phím mũi tên di chuyển giữa các mã, Enter chọn; luôn thấy rõ đang đứng ở mã nào. Khóa khi đang tải như F9; mở bảng thì đếm lại 60 giây như F8.
- **Thông báo lỗi**: một thanh kính ngay trên thanh đáy, có câu lỗi và nút `Retry`; không che giá trên thẻ nào và không che thanh đáy, ở mọi cỡ cửa sổ từ 350 × 470. Câu chữ như F5, lúc hiện và lúc ẩn như F8 và F10.
- **Kính**: chỉ thanh đáy, bảng chọn và thông báo lỗi là kính (nền mờ nhìn xuyên thấy màu phía sau, có viền sáng), làm bằng `BackdropFilter` của Flutter. Không thêm package, không mô phỏng khúc xạ.

F13 đổi cách hiển thị của các yêu cầu đã có, người dùng duyệt ngày 2026-12-25. Mục backlog nào đổi hành vi thì sửa dòng tương ứng trong bảng "Đã có" ở cùng commit:

| Yêu cầu | Đang ghi | Thành |
| --- | --- | --- |
| F1 | Thẻ dạng `1 BTC = 46,942.50 USD` | Tên coin, mã, giá, loại tiền tách riêng |
| F2, F9 | Dropdown | Nút loại tiền và bảng chọn; quy tắc khóa giữ nguyên |
| F3, F4 | Thanh tiến trình dưới `AppBar`; Refresh trên `AppBar`; Retry trên SnackBar | Cả hai trên thanh đáy; Retry trên thông báo kính |
| F11 | Ba thẻ và dropdown nằm trọn trong cửa sổ | Ba thẻ và thanh đáy; con số 350 × 470 không đổi |
| F12 | Nhãn trên `AppBar`, tương phản tính với nền `AppBar`, tên app không bị cắt | Nhãn trên thanh đáy, tương phản tính với kính, không còn tên app; câu chữ, cách tách hai dòng và quy tắc đổi màu giữ nguyên |

Cố ý không làm trong F13: giao diện sáng hay chọn theme, biểu đồ, % thay đổi 24 giờ, gõ chữ để nhảy tới loại tiền, đổi cỡ mở app (1280 × 720).

### Chưa làm

| Mã | Yêu cầu | Tiêu chí chấp nhận |
| --- | --- | --- |
| F14 | Chọn giao diện Sáng, Tối hoặc theo hệ thống | Xem các nhóm tiêu chí ngay dưới bảng |
| F15 | Ghi log ra file để chẩn đoán lỗi | Xem các nhóm tiêu chí ở [Chi tiết F15](#chi-tiết-f15) |
| F16 | Bảng cài đặt và chọn mức log | Xem các nhóm tiêu chí ở [Chi tiết F16](#chi-tiết-f16) |

### Chi tiết F14

Mockup người dùng đã chọn ngày 2026-12-27: [hướng B](design/mockups/F14-theme.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](design/mockups/F14-theme.png). Mockup này còn đúng về màu và hiệu ứng; ngày 2026-12-28 người dùng chuyển công tắc vào bảng `Settings`, xem [mockup F16](design/mockups/F16-settings.html). Mockup chỉ minh họa; chỗ nào lệch thì các tiêu chí dưới là chuẩn.

Tiêu chí của F14:

- **Công tắc**: ba ngăn `System`, `Light`, `Dark`, mỗi ngăn có hình và chữ, dưới nhãn `Theme` ở trên cùng trong bảng `Settings` của F16; ngăn đang chọn được tô nền. Bấm một ngăn là đổi ngay, bảng vẫn mở. Thêm phần này thì bảng vẫn nằm trọn trong cửa sổ như tiêu chí của F16.
- **Bàn phím và trình đọc màn hình**: như các ngăn mức log của F16.
- **Theo hệ thống**: chọn `System` thì app theo chế độ ứng dụng của Windows (app mode). Windows đổi chế độ trong lúc app mở thì app đổi theo trong vòng 1 giây, không cần mở lại. Đang chọn `Light` hoặc `Dark` thì Windows đổi gì app cũng giữ nguyên.
- **Nhớ lựa chọn**: mở lại app thì dùng lựa chọn lần trước, đúng ngay từ khung hình đầu tiên, không nháy qua giao diện khác. Chưa từng chọn (cài mới hoặc nâng từ 1.3.0), hoặc giá trị đã lưu không đọc được hay không phải một trong ba lựa chọn, thì dùng `System`. Lưu thất bại thì giao diện vẫn đổi cho tới khi đóng app, không hiện lỗi. Loại tiền và giá đã lưu từ bản trước còn nguyên.
- **Bản Tối**: mọi màu giữ nguyên như F13 ở 1.3.0; chỉ thêm công tắc trong bảng `Settings`.
- **Bản Sáng**: mọi màu lấy từ Alucard Classic, bảng màu sáng chính thức của Dracula ([đặc tả](https://draculatheme.com/spec)): `#FFFBEB`, `#EFEDDC`, `#ECE9DF`, `#DEDCCF`, `#CECCC0`, `#BCBAB3`, `#CFCFDE`, `#1F1F1F`, `#6C664B`, `#644AC9`, `#A3144D`, `#036A96`, `#14710A`, `#A34D14`, `#846E15`, `#CB3A2A`, hoặc pha từ các màu đó. Nền cửa sổ sáng hơn nền thẻ. BTC, ETH, LTC giữ ba màu nhận diện tím, hồng, xanh cyan của bảng này. Mọi chữ có tương phản từ 4,5:1 trở lên, kể cả chữ trên kính khi phía sau là chỗ tối nhất có thể; phần tử đang bị khóa không tính. Bố cục, cỡ chữ và chất kính như bản Tối.
- **Chuyển màu**: đổi giao diện, do bấm công tắc hay do Windows đổi, thì màu trong cửa sổ chuyển dần trong 200 mili giây. Windows tắt hiệu ứng động (Animation effects) thì đổi ngay, không chuyển dần. Lúc mở app không có hiệu ứng này. Thanh tiêu đề không cần chuyển dần.
- **Thanh tiêu đề Windows**: tối khi app đang hiện bản Tối, sáng khi app đang hiện bản Sáng, kể cả khi trái với chế độ của Windows; đúng ngay lúc cửa sổ hiện ra, và đổi trong vòng 1 giây sau khi app đổi. Màu cụ thể là màu sáng, tối chuẩn của Windows.
- **Độc lập với việc tải giá**: đổi được ở mọi trạng thái, kể cả đang tải và đang có lỗi. Đổi giao diện không gửi request, không đếm lại 60 giây của F8, không ẩn thông báo lỗi, không đổi giá và nhãn giờ.

F14 đổi các dòng đã duyệt sau, người dùng duyệt ngày 2026-12-27. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| F12 | Tương phản của nhãn tính khi phía sau kính là chỗ sáng nhất | Bản Sáng tính với chỗ tối nhất |
| F13, Màu | Mọi màu lấy từ bảng Dracula | Chỉ áp dụng cho bản Tối; bản Sáng theo F14 |
| F13, Cố ý không làm | Giao diện sáng hay chọn theme | Bỏ khỏi danh sách |
| Mục 3, Bảo mật | Chỉ lưu loại tiền đã chọn, giá và thời điểm tải | Thêm giao diện đã chọn |

Cố ý không làm trong F14: hẹn giờ đổi sáng, tối; tự chọn màu hoặc thêm bảng màu; phím tắt riêng; hỗ trợ riêng cho chế độ High Contrast của Windows.

### Chi tiết F15

Vì sao: bản release không có console và app bỏ mất lỗi gốc, nên khi người dùng báo "không tải được giá" thì không biết do proxy, DNS, chứng chỉ hay nội dung trả về lạ. Người dùng chốt phạm vi ngày 2026-12-27 và các con số ngày 2026-12-28.

Tiêu chí của F15:

- **Chỗ lưu**: `%LOCALAPPDATA%\bitcoin_ticker\logs\`, file văn bản UTF-8. Mỗi lần mở app là một file mới, tên là ngày giờ của máy lúc tạo file, dạng `YYYY-MM-DD_HHmmss.log`, ví dụ `2026-12-28_140532.log`; trùng tên thì thêm `-2`, `-3`… trước `.log`, không ghi vào file có sẵn. Hai cửa sổ app mở cùng lúc thì mỗi cửa sổ một file. Mở được file bằng Notepad trong lúc app đang chạy.
- **Sang file mới khi app đang mở**: khi file đang ghi sắp vượt 10 MB (10 × 1024 × 1024 byte), hoặc khi qua nửa đêm. Không file nào vượt 10 MB, không file nào chứa dòng của hai ngày, không mất và không cắt đôi sự kiện nào ở chỗ chuyển. Dòng đầu của file tiếp theo ghi tên file trước.
- **Dạng dòng**: mỗi sự kiện bắt đầu bằng ngày, giờ tới mili giây, độ lệch GMT và mức, ví dụ `2026-12-28 14:05:32.123 +07:00 INFO`. Có bốn mức `DEBUG`, `INFO`, `WARNING`, `ERROR`, chia như ở "Ghi những gì". F15 ghi từ mức `INFO` trở lên; chọn mức khác là việc của F16. Nội dung bằng tiếng Anh. Stack trace nằm ở các dòng ngay sau dòng lỗi. Các sự kiện nằm đúng thứ tự xảy ra và có trong file chậm nhất 1 giây sau khi xảy ra, khi ổ đĩa ghi được bình thường.
- **Ghi những gì**:
  - `INFO`, dòng đầu của mọi file: phiên bản app, trùng với `version` trong `pubspec.yaml`, và file bắt đầu do mở app hay do ghi tiếp file trước.
  - Mỗi lần tải giá, kể cả tự làm mới: loại tiền, thời gian tải tính bằng mili giây, và kết quả. Thành công là `INFO`. Lỗi khi mở app hoặc do người dùng bấm (Refresh, Retry, đổi loại tiền) là `ERROR`; lỗi khi tự làm mới là `WARNING`.
  - Tải lỗi: loại và nội dung của lỗi gốc kèm stack trace; có phản hồi HTTP thì thêm status code. Phản hồi không dùng được (status khác 200, hoặc 200 nhưng nội dung sai dạng) thì thêm loại nội dung, độ dài, và 200 ký tự đầu của nội dung, viết gọn trên một dòng.
  - `WARNING`, lỗi đọc, ghi `local_store.json`: lỗi gốc kèm stack trace. Chưa có file thì không phải lỗi.
  - `ERROR`, lỗi không ai bắt, gồm lỗi khi dựng giao diện và lỗi bất đồng bộ: lỗi gốc kèm stack trace.
  - `INFO`, mỗi lần Cubit đổi state: chỉ tên state.
  - `DEBUG`, chỉ có khi chọn mức `Debug` của F16: URL của mỗi request, status code và độ dài của phản hồi thành công, mỗi lần đọc và ghi `local_store.json`.
- **Không ghi**: giá của các coin (trừ khi nằm trong 200 ký tự đầu của phản hồi không dùng được). Đường dẫn thật của `%LOCALAPPDATA%` được thay bằng chính chữ `%LOCALAPPDATA%`, vì nó chứa tên đăng nhập Windows.
- **Giữ 5 ngày**: giữ mọi file của hôm nay và của 4 ngày gần nhất có log trước đó, dù các ngày đó cách nhau bao lâu; ngày không mở app thì không tính. File của các ngày cũ hơn bị xoá lúc mở app và mỗi lần sang file mới. Chỉ xoá file có tên đúng dạng ở "Chỗ lưu", không đụng file khác trong thư mục.
- **Tổng tối đa 50 MB**: tổng các file log không vượt 50 MB (50 × 1024 × 1024 byte) khi chỉ mở một cửa sổ app. Sắp vượt thì xoá file cũ nhất trước, kể cả file còn trong 5 ngày; không xoá file đang ghi.
- **Không làm hỏng app**: không tạo được thư mục, không ghi hay không xoá được file, không có biến `LOCALAPPDATA`, hoặc việc ghi bị treo thì app vẫn mở, tải giá, lưu và hiện mọi thứ như khi không có log; không hiện lỗi nào. Lần ghi sau vẫn được thử lại.
- **Giao diện**: F15 không đổi gì; bảng cài đặt thuộc F16. Người dùng vẫn chỉ thấy các câu của F5. USER_MANUAL có cách tìm file log, và lời nhắc xem lại nội dung trước khi gửi cho người khác.

F15 đổi dòng đã duyệt sau. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| Mục 3, Bảo mật | Chỉ lưu loại tiền đã chọn, giá và thời điểm tải | Thêm log chẩn đoán theo F15; log chỉ nằm trên máy, app không tự gửi đi |

Cố ý không làm trong F15: màn hình xem log; tự gửi log đi; cho người dùng đổi các con số 10 MB, 50 MB, 5 ngày; ghi lại việc app bị Windows tắt đột ngột hoặc lỗi trong phần native.

### Chi tiết F16

Mockup người dùng đã chọn ngày 2026-12-28: [HTML](design/mockups/F16-settings.html), mở bằng trình duyệt để bấm thử, không cần mạng; xem nhanh thì có [ảnh chụp](design/mockups/F16-settings.png). Mockup chỉ minh họa; chỗ nào lệch thì các tiêu chí dưới là chuẩn. Phần `Theme` trong mockup thuộc F14.

Tiêu chí của F16:

- **Nút cài đặt**: nút tròn hình bánh răng ở góc trên bên phải, phía trên các thẻ, chú thích `Settings` khi rê chuột. Luôn thấy và bấm được ở mọi trạng thái, kể cả đang tải và đang có lỗi. Ở 350 × 470 với cỡ chữ Windows 100%, nút này, ba thẻ, thanh đáy, và cả thông báo lỗi khi có, nằm trọn trong cửa sổ, không cần cuộn, không phần nào che phần nào.
- **Bảng `Settings`**: bảng kính ở giữa cửa sổ, đè lên giá. Đóng bằng nút ✕, Esc hoặc bấm ra ngoài; bấm ra ngoài chỉ đóng bảng, không kích hoạt thứ nằm dưới. Ở 350 × 470 với cỡ chữ Windows 100%, cả bảng nằm trọn trong cửa sổ, không cần cuộn, kể cả lúc không ghi được log; cỡ chữ lớn hơn thì cuộn được trong bảng.
- **Chọn mức log**: năm ngăn `Debug`, `Info`, `Warning`, `Error`, `Off`; ngăn đang chọn được tô nền, có một câu mô tả mức đó ngay dưới. Bấm một ngăn là có hiệu lực ngay, không cần nút xác nhận hay mở lại app.
- **Mỗi mức ghi gì**: mỗi mức ghi các dòng của mức đó và của mọi mức nặng hơn, theo cách chia ở F15: `Debug` ghi tất cả; `Info` ghi `INFO`, `WARNING`, `ERROR`; `Warning` ghi `WARNING`, `ERROR`; `Error` chỉ ghi `ERROR`. Dòng đầu file của F15 và dòng đổi mức được ghi ở mọi mức trừ `Off`.
- **Dòng đổi mức**: mỗi lần đổi mức ghi một dòng gồm mức cũ và mức mới. Chuyển sang `Off` thì dòng này là dòng cuối trước khi ngừng ghi. Mở app khi đang ở `Off` thì không tạo file log; chọn lại mức khác thì ghi tiếp, chưa có file thì tạo. Quy tắc giữ 5 ngày của F15 vẫn chạy khi ở `Off`.
- **Nhớ mức**: mở lại app thì dùng mức lần trước, áp dụng từ dòng log đầu tiên. Chưa từng chọn, hoặc giá trị đã lưu không đọc được hay không phải một trong năm mức, thì dùng `Info`. Lưu thất bại thì mức vẫn đổi cho tới khi đóng app, không hiện lỗi. Loại tiền và giá đã lưu còn nguyên.
- **Console, chỉ ở bản chạy từ mã nguồn** (`fvm flutter run`, bản debug): các dòng log được in ra console, cùng nội dung như trong file, theo một mức riêng, độc lập với mức của file. Không ghi được file thì console vẫn in. Lỗi không ai bắt luôn hiện ở console đúng một lần, kể cả ở `Off`. Bản release không in gì ra console.
- **Bảng mức log của console, chỉ ở bản chạy từ mã nguồn**: `Ctrl + Shift + L` mở một bảng kính nhỏ tên `Console log level`, có năm ngăn và câu mô tả như phần mức log của `Settings`; nhấn lại `Ctrl + Shift + L`, nút ✕, Esc hoặc bấm ra ngoài thì đóng. Phím tắt chạy được ở mọi trạng thái của app; đang mở bảng khác thì bảng đó đóng lại, mỗi lúc chỉ có một bảng. Chọn là có hiệu lực ngay, không ghi dòng đổi mức vào file. Quy tắc nhớ mức và mức mặc định `Info` như của file, lưu riêng. Ở bản release, phím tắt không làm gì. Trong giao diện không có gì nhắc tới bảng này.
- **Thông tin**: `Version` (phiên bản app), `Log file` (tên file đang ghi; `None` khi ở `Off` hoặc không ghi được), `Folder` (viết `%LOCALAPPDATA%\bitcoin_ticker\logs`, không viết đường dẫn thật), `Size` (tổng dung lượng các file log trên mức tối đa, dạng `3.2 MB of 50 MB`, tính lúc mở bảng).
- **Nút `Open log folder`**: mở thư mục log bằng File Explorer; thư mục chưa có thì tạo rồi mở.
- **Không ghi được log**: lần ghi gần nhất bị lỗi hoặc không tạo được thư mục thì bảng hiện `Cannot write to the log folder` kèm hình tam giác, `Size` là `Unknown`, nút `Open log folder` bị khóa. Ngoài bảng này không chỗ nào khác báo.
- **Bàn phím và trình đọc màn hình**: Tab tới nút bánh răng, Enter hoặc Space mở. Khi bảng mở, Tab chỉ đi trong bảng; phím mũi tên di chuyển giữa các ngăn, Enter hoặc Space chọn, chỉ di chuyển thì chưa đổi. Đóng bảng thì về lại nút bánh răng. Luôn thấy rõ đang đứng ở đâu. Trình đọc màn hình biết tên nút, tên từng ngăn và ngăn nào đang chọn.
- **Độc lập với việc tải giá**: mở, đóng bảng hay đổi mức log không gửi request, không đếm lại 60 giây của F8, không ẩn thông báo lỗi, không đổi giá và nhãn giờ. App tự làm mới trong lúc bảng mở thì bảng vẫn mở.

F16 đổi các dòng đã duyệt sau, người dùng duyệt ngày 2026-12-28. Mục backlog nào đổi hành vi thì sửa dòng tương ứng ở cùng commit:

| Chỗ | Đang ghi | Thành |
| --- | --- | --- |
| F11 | Ba thẻ giá và thanh đáy nằm trọn trong cửa sổ | Thêm nút cài đặt; con số 350 × 470 không đổi |
| F13, Kính | Chỉ thanh đáy, bảng chọn và thông báo lỗi là kính | Thêm bảng `Settings` và bảng `Console log level` |
| Mục 3, Bảo mật | Chỉ lưu loại tiền đã chọn, giá và thời điểm tải | Thêm mức log đã chọn của file và của console |

Cố ý không làm trong F16: phím tắt để mở bảng `Settings`; xem nội dung log trong app; mật khẩu hay chế độ riêng cho engineer; nút xoá log.

## 3. Yêu cầu phi chức năng

### Hiệu năng

- Một lần làm mới = đúng **một** request HTTP cho cả 3 coin.
- Tự làm mới không nhanh hơn 60 giây một lần; không có request chồng nhau.
- Timeout request: 30 giây (lý do ở ARCHITECTURE.md mục 7).
- Không rebuild thừa đo được: chỉ tối ưu (`buildWhen`, `BlocSelector`) khi có số đo.

### Bảo mật

- Chỉ gọi HTTPS. Không có secret, API key hay token trong code và trong git.
- Mọi dữ liệu từ ngoài vào (response API, dữ liệu đã lưu trên máy) phải được kiểm tra kiểu tường minh trước khi dùng, không ép kiểu `as` trực tiếp.
- Message cho người dùng không chứa chi tiết kỹ thuật (stack trace, tên exception, URL, status code).
- Chỉ lưu cục bộ dữ liệu không nhạy cảm: loại tiền đã chọn, giá và thời điểm tải.
- Dependency: không thêm package khi chưa cần; `fvm flutter pub outdated` không có bản major bị bỏ lỡ mà không ghi lý do.

### Dễ kiểm thử

- Mọi dependency (HTTP client, timeout, đồng hồ, timer, kho lưu trữ) được truyền qua constructor, test thay được mà không cần `get_it`.
- Viết test trước khi viết code (đỏ → xanh) cho mọi thay đổi hành vi.
- Độ phủ dòng của `domain` + `data` từ **90%** trở lên. File trong hai thư mục này không xuất hiện trong file lcov của báo cáo được bỏ qua nếu thuần khai báo (interface trừu tượng, hằng số `const`); file vắng mặt khác làm cổng đỏ, bất kể tỉ lệ.
- Mỗi lớp có test; thư mục `test/` mirror `lib/`.

### Dễ bảo trì

- `fvm flutter analyze` không còn bất kỳ thông báo nào (kể cả `info`), với bộ lint nghiêm ở `analysis_options.yaml`.
- `fvm dart format --set-exit-if-changed .` không đổi file nào.
- Phiên bản Flutter được ghim cụ thể trong `.fvmrc`, không dùng channel trôi.
- Thay đổi cấu trúc hoặc hành vi thì cập nhật ARCHITECTURE.md trong cùng commit.

### Dễ mở rộng

- `domain` không import `flutter`, `http`, package lưu trữ, hay bất cứ thứ gì trong `data` và `presentation`.
- Thêm nguồn dữ liệu, cache hay nhà cung cấp giá mới không phải sửa `domain` và `presentation` (trừ khi yêu cầu hiển thị thay đổi).
- Không thêm tầng, interface hay pattern khi chưa có nhu cầu thật (xem nguyên tắc ở AUDIT_CHECKLIST.md).

## 4. Cổng chất lượng

Một lệnh duy nhất, chạy từ thư mục project, phải xanh trước mỗi commit:

```bash
bash tool/check.sh
```

Lệnh này chạy lần lượt: kiểm tra format, `analyze` (coi `info` là lỗi), test unit + widget kèm coverage, test integration kèm coverage, rồi kiểm tra độ phủ dòng của `domain` + `data` theo hai báo cáo: unit + widget ít nhất 90%, integration ít nhất 70%.
