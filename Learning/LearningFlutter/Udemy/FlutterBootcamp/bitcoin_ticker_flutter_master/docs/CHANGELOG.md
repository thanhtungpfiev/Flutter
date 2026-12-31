# Nhật ký thay đổi — bitcoin_ticker

Ghi những gì **người dùng nhìn thấy** đổi qua từng phiên bản, và cần chạy lại ca nào của [MANUAL_TEST.md](MANUAL_TEST.md). Thay đổi nội bộ (tái cấu trúc, test, công cụ) không ghi ở đây; chúng nằm trong lịch sử git.

Quy tắc:

- Mỗi thay đổi một dòng, viết theo góc nhìn người dùng, kèm mã yêu cầu `F..` hoặc mã debug log.
- Nhóm theo: **Thêm**, **Đổi**, **Sửa**, **Bỏ**, **Giới hạn đã biết**.
- Thay đổi vừa làm xong ghi vào mục "Chưa phát hành", trong cùng commit với code. `/release` chuyển mục đó thành phiên bản mới.
- Số phiên bản `A.B.C`: tính năng mới tăng `B`; chỉ sửa lỗi tăng `C`; thay đổi làm mất dữ liệu đã lưu hoặc bỏ tính năng tăng `A`.

## Chưa phát hành

## 1.4.0 — 2026-12-31

Smoke test: đạt 43/43 ca đang áp dụng của MANUAL_TEST.md (23 Cao, 19 Trung bình, 1 Thấp).

### Thêm

- Ứng dụng ghi file log chẩn đoán trong `%LOCALAPPDATA%\bitcoin_ticker\logs`: lần mở ứng dụng, từng lần tải giá kèm nguyên nhân kỹ thuật khi lỗi, lỗi đọc ghi dữ liệu đã lưu và những lỗi không lường trước; chỉ nằm trên máy, giữ 5 ngày có log, tối đa 50 MB (F15).
- Mỗi sự kiện trong file log ghi kèm tên file mã nguồn, số dòng và hàm đã sinh ra nó, để tìm nguyên nhân lỗi nhanh hơn (F17).
- Nút bánh răng ở góc trên bên phải mở bảng `Settings`: chọn mức ghi log (`Off` tới `Debug`, được nhớ cho lần mở sau), xem phiên bản, tên, thư mục và dung lượng file log, và nút **Open log folder** để mở thư mục đó. Khi bảng mở, phần còn lại của cửa sổ tối đi và sáng lại khi đóng bảng (F16, F18).
- Câu mô tả dưới năm mức log có màu theo mức đang chọn, đổi ngay khi đổi mức: `Info` xanh lá, `Warning` cam, `Error` đỏ, `Debug` và `Off` xám (F18).
- Phần `Theme` trên cùng trong bảng `Settings` với ba lựa chọn `System`, `Light`, `Dark`: thêm bản Sáng (bảng màu Alucard Classic), đổi là đổi ngay và được nhớ cho lần mở sau, thanh tiêu đề Windows sáng, tối theo ứng dụng (F14).

### Đổi

- Ứng dụng mặc định theo chế độ sáng, tối của Windows: máy đang để chế độ sáng sẽ thấy nền sáng; muốn như bản trước thì chọn `Dark` trong bảng `Settings` (F14).
- Ổ đĩa không trả lời quá 5 giây lúc mở ứng dụng thì ứng dụng mở bằng `USD` thay vì chờ tiếp; loại tiền đã chọn vẫn còn, mở lại khi ổ đĩa bình thường là có lại (F6, F16).

### Sửa

- CoinGecko trả về dữ liệu không giải mã được thì ứng dụng báo `Unexpected response from CoinGecko` thay vì `Failed to load coin rates` (F5).

### Giới hạn đã biết

- Đặt cỡ chữ Windows (Settings > Accessibility > Text size) từ khoảng 120% thì ở kích thước cửa sổ nhỏ nhất có thể phải cuộn mới thấy đủ ba thẻ. Kéo cửa sổ to ra thì hết (F11, F13).

## 1.3.0 — 2026-12-27

Smoke test: đạt 26/26 ca đang áp dụng của MANUAL_TEST.md (17 Cao, 9 Trung bình).

### Thêm

- Khi có thông báo lỗi, ứng dụng gửi câu lỗi tới trình đọc màn hình của Windows để đọc ngay; lần tự tải lại bị lỗi thì không gửi (F5, F8).

### Đổi

- Giao diện chuyển sang nền tối theo bảng màu Dracula; mỗi thẻ giá hiện tên coin, mã, giá (chữ lớn nhất) và loại tiền tách riêng, mỗi coin một màu và một ký hiệu hiện trọn trong thẻ; nhãn giờ của giá cũ đổi từ vàng hổ phách sang cam nhạt (F13).
- Cửa sổ rộng thì ba thẻ xếp ba cột, hẹp thì ba hàng; giá luôn một dòng, dài quá thì thu nhỏ chứ không xuống dòng (F13).
- Bỏ thanh tiêu đề bên trong cửa sổ: nút loại tiền, nhãn giờ, **Refresh** và thanh tiến trình nằm trên một thanh kính nổi ở đáy; nhãn giờ của giá cũ có thêm hình tam giác (F13).
- Thông báo lỗi là một thanh kính ngay trên thanh đáy, không che giá trên thẻ (F13).
- Danh sách loại tiền phải cuộn được thay bằng một bảng kính mở ngay trên thanh đáy, hiện đủ 21 mã cùng lúc; đóng bằng cách bấm ra ngoài, bấm lại nút hoặc Esc, và dùng được chỉ bằng bàn phím (F13).
- Ứng dụng tự tải lại giá lúc bảng chọn đang mở thì bảng ở lại, các mã mờ đi cho tới khi tải xong; lựa chọn không còn bị bỏ mà không báo (F8, F9).
- Tên ở thanh tiêu đề Windows đổi từ `bitcoin_ticker` thành `Coin Ticker` (F13).

### Giới hạn đã biết

- Đặt cỡ chữ Windows (Settings > Accessibility > Text size) từ khoảng 120% thì ở kích thước cửa sổ nhỏ nhất có thể phải cuộn mới thấy đủ ba thẻ. Kéo cửa sổ to ra thì hết (F11, F13).
- Chỉ có giao diện nền tối, không theo chế độ sáng của Windows (F13).

## 1.2.0 — 2026-12-25

Smoke test: đạt 22/22 ca đang áp dụng của MANUAL_TEST.md (15 Cao, 7 Trung bình).

### Thêm

- Ứng dụng nhớ loại tiền đã chọn và dùng lại khi mở lần sau (F6).
- Giá tải được gần nhất của từng loại tiền được lưu và hiện ngay khi mở ứng dụng hoặc đổi loại tiền, kèm nhãn `Prices from <ngày>, <giờ> GMT<độ lệch>` cạnh nút **Refresh**; mất mạng hay tải lỗi vẫn xem được giá đó (F7).
- Giá tự tải lại mỗi 60 giây khi ứng dụng đang mở; lần tự tải bị lỗi thì không bật thông báo, giá cũ ở lại, nhãn giờ đổi sang màu vàng hổ phách (F8).
- Hễ có giá là thanh tiêu đề có nhãn cho biết giá được tải lúc nào, tới giây và kèm múi giờ, ví dụ `Prices from 24 Dec, 14:05:32 GMT+7`; nhãn màu vàng hổ phách khi giá lấy từ bản lưu hoặc lần tải gần nhất bị lỗi; cửa sổ hẹp thì nhãn tách hai dòng (F12).

### Đổi

- Thanh thông báo lỗi đang hiện cũng biến mất khi ứng dụng tự tải lại, không chỉ khi bạn bấm Retry, Refresh hay đổi loại tiền (F8, F10).

### Giới hạn đã biết

- Để danh sách loại tiền mở quá 60 giây thì ứng dụng vẫn tự tải lại; loại tiền chọn đúng lúc đang tải bị bỏ qua, không báo. Đợi tải xong rồi chọn lại (F8).
- Đặt cỡ chữ Windows (Settings > Accessibility > Text size) từ khoảng 120% thì ở kích thước cửa sổ nhỏ nhất, hễ có giá là tên ứng dụng bị rút gọn bằng `…` để nhường chỗ cho nhãn giờ; nhãn vẫn đọc trọn. Kéo cửa sổ to ra thì hết (F12).

## 1.1.0 — 2026-12-23

Smoke test: đạt 13/13 ca đang áp dụng của MANUAL_TEST.md (8 Cao, 5 Trung bình).

### Đổi

- Danh sách chọn loại tiền mờ đi và không mở được trong lúc đang tải giá; tải xong, kể cả khi lỗi, thì chọn lại được (F9).
- Thanh thông báo lỗi biến mất ngay khi bắt đầu tải lại (Refresh, Retry hoặc đổi loại tiền), không còn nằm cạnh lần tải mới (F10).
- Cửa sổ không kéo nhỏ được dưới một kích thước tối thiểu; ở kích thước đó vẫn đọc trọn giá của ba coin và chọn được loại tiền mà không phải cuộn (F11).

### Giới hạn đã biết

- Kích thước cửa sổ tối thiểu tính cho cỡ chữ 100% của Windows (Settings > Accessibility > Text size). Đặt cỡ chữ lớn hơn thì ở kích thước đó dòng giá có thể xuống dòng và phải cuộn; kéo cửa sổ to ra thì hết (F11).

## 1.0.0 — 2026-12-21

Phiên bản đầu tiên. Smoke test: đạt 10/10 ca đang áp dụng của MANUAL_TEST.md.

So với bài tập gốc của khoá học, phiên bản này:

### Thêm

- Thanh tiến trình trong lúc tải giá (F3).
- Nút **Refresh** để tải lại giá bất cứ lúc nào (F4).
- Nút **Retry** trên thanh thông báo lỗi (F4).
- Cuộn được khi cửa sổ thấp hơn nội dung; trước đây nội dung bị tràn và không tới được thanh chọn loại tiền (F1).

### Đổi

- Giá hiện đủ phần thập phân, có dấu phẩy hàng nghìn và mã loại tiền: `1 BTC = 46,942.50 USD`. Trước đây giá bị làm tròn thành số nguyên, nên coin giá thấp hiện sai (F1).
- Nguồn giá là CoinGecko, không cần khoá API.
- Giá của cả ba coin được tải trong một lần hỏi, ít bị giới hạn lượt hơn.
- Đổi loại tiền liên tiếp không còn làm giá của loại tiền cũ đè lên loại tiền mới (F2).

### Sửa

- Thông báo lỗi không còn hiện mã lỗi và chữ kỹ thuật như `500 Error: type 'Null' is not a subtype…`; thay bằng câu dễ hiểu cho từng tình huống (F5).

### Giới hạn đã biết

- Giá không tự cập nhật; phải bấm Refresh.
- Không nhớ loại tiền đã chọn và không lưu giá để xem khi mất mạng.
