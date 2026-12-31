# Hướng dẫn sử dụng — Coin Ticker

Áp dụng cho phiên bản **1.4.0**. Những gì mới ở phiên bản này nằm ở `RELEASE_NOTES.md`, cạnh file này trong gói cài đặt.

Coin Ticker là ứng dụng Windows hiển thị giá hiện tại của Bitcoin (BTC), Ethereum (ETH) và Litecoin (LTC) theo loại tiền bạn chọn. Giá lấy từ CoinGecko. Ứng dụng chỉ để xem giá; không mua bán, không cần tài khoản.

## 1. Cài đặt và chạy

1. Giải nén file `bitcoin_ticker-<phiên bản>-windows.zip` vào một thư mục bất kỳ.
2. Chạy `bitcoin_ticker.exe`. Giữ nguyên các file và thư mục `data` nằm cạnh nó; thiếu chúng thì ứng dụng không mở được.
3. Máy cần có kết nối Internet. Không cần cài thêm gì.

Gỡ bỏ: đóng ứng dụng rồi xoá thư mục đã giải nén. Muốn xoá cả loại tiền, giao diện, mức log ứng dụng đã nhớ, giá đã lưu và các file log thì xoá thêm thư mục `%LOCALAPPDATA%\bitcoin_ticker`.

## 2. Màn hình

Thanh tiêu đề Windows ghi `Coin Ticker`. Giao diện bằng tiếng Anh, có bản Sáng (bảng màu Alucard Classic) và bản Tối (bảng màu Dracula); mặc định ứng dụng theo chế độ sáng, tối của Windows, và đổi được trong `Settings` (mục 3). Từ trên xuống:

| Vùng | Nội dung |
| --- | --- |
| Nút cài đặt | Nút bánh răng ở góc trên bên phải, mở bảng `Settings` (mục 3) |
| Ba thẻ giá | Mỗi thẻ một coin: tên (`Bitcoin`, `Ethereum`, `Litecoin`), mã (`BTC`, `ETH`, `LTC`), giá ở cỡ chữ lớn nhất và mã loại tiền bên dưới. Mỗi coin một màu (Bitcoin tím, Ethereum hồng, Litecoin xanh cyan) và một ký hiệu trang trí (`₿`, `Ξ`, `Ł`). Giá luôn nằm trên một dòng, dài quá chỗ thì chữ thu nhỏ lại. Cửa sổ rộng (từ 1160 px ở cỡ chữ 100%) thì ba thẻ xếp ba cột; hẹp hơn thì ba hàng, tên và mã bên trái, giá và loại tiền bên phải |
| Thanh đáy | Một thanh mờ như kính nổi sát đáy cửa sổ, luôn thấy. Bên trái là nút loại tiền (mở bảng chọn 21 loại tiền), bên phải là nút **Refresh** (mũi tên tròn). Hễ thẻ có giá thì ở giữa có nhãn `Prices from <ngày>, <giờ> GMT<độ lệch>`; cửa sổ hẹp thì nhãn tách thành hai dòng. Khi đang tải, thanh tiến trình chạy ở mép dưới và hai nút mờ đi |

## 3. Cách dùng

### Xem giá

Mở ứng dụng là giá được tải ngay, theo loại tiền bạn chọn lần trước; lần đầu mở là đô la Mỹ (USD). Trong lúc tải, thẻ hiện giá đã lưu của loại tiền đó nếu có; chưa từng tải được thì hiện `?`.

Nhãn `Prices from 24 Dec, 14:05:32 GMT+7` cho biết giá trên thẻ được tải lúc nào: ngày, giờ, phút, giây theo giờ của máy, kiểu 24 giờ, kèm múi giờ của máy viết theo độ lệch so với GMT (múi giờ lẻ thì như `GMT+5:30`). Nhãn đổi sang giờ mới sau mỗi lần tải thành công, kể cả khi giá không đổi. Thẻ hiện `?` thì không có nhãn.

Màu của nhãn:

- **Trắng ngà** (bản Sáng: gần đen), trước nhãn là hình đồng hồ: giá đến từ lần tải gần nhất.
- **Cam nhạt** (bản Sáng: nâu cam), trước nhãn là hình tam giác; dưới đây gọi là màu cảnh báo: giá lấy từ bản đã lưu, hoặc lần tải gần nhất bị lỗi.

Trong lúc tải lại cùng loại tiền, giờ và màu giữ nguyên cho tới khi có kết quả.

Cách đọc giá: thẻ Bitcoin ghi `46,942.50` và `USD` nghĩa là một Bitcoin đổi được 46.942,50 đô la Mỹ. Dấu phẩy ngăn hàng nghìn, dấu chấm ngăn phần thập phân. Loại tiền không dùng số lẻ (yên Nhật, rupiah Indonesia) thì giá không có phần thập phân.

### Đổi loại tiền

Bấm nút loại tiền ở thanh đáy thì một bảng mở ngay trên thanh, hiện đủ 21 mã; mã đang dùng được tô tím. Bấm vào một mã để chọn. Giá được tải lại theo loại tiền đó, kể cả khi bạn chọn lại đúng mã đang dùng; trong lúc chờ, thẻ hiện giá đã lưu của loại tiền đó (kèm nhãn giờ màu cảnh báo) hoặc `?`. Lần mở sau, ứng dụng dùng lại loại tiền bạn chọn.

Đóng bảng mà không đổi loại tiền: bấm ra ngoài bảng, bấm lại nút loại tiền, hoặc nhấn **Esc**. Cú bấm ra ngoài chỉ đóng bảng, kể cả khi bấm lên nút **Refresh**.

Dùng bàn phím: nhấn **Tab** tới nút loại tiền, **Enter** hoặc **Space** để mở bảng, phím mũi tên để đi giữa các mã, **Enter** hoặc **Space** để chọn. Mã đang đứng có viền xanh.

Trong lúc đang tải (thanh tiến trình chạy), nút loại tiền mờ đi và không mở được bảng, giống nút **Refresh**. Tải xong, kể cả khi lỗi, thì chọn lại được. Ứng dụng tự tải lại đúng lúc bảng đang mở thì bảng ở lại, các mã mờ đi; tải xong thì chọn tiếp được. Thanh thông báo lỗi, nếu đang hiện, tạm ẩn trong lúc bảng mở.

Các loại tiền: AUD, BRL, CAD, CNY, EUR, GBP, HKD, IDR, ILS, INR, JPY, MXN, NOK, NZD, PLN, RON, RUB, SEK, SGD, USD, ZAR.

### Cập nhật giá

Khi đang mở, kể cả lúc thu nhỏ, ứng dụng tự tải lại giá mỗi 60 giây. Muốn có giá mới ngay thì bấm nút **Refresh**. Mở ứng dụng, bấm **Refresh** hay **Retry**, đổi loại tiền hoặc mở bảng chọn loại tiền đều đếm lại 60 giây từ đầu.

Trong lúc đang tải, dù là tự tải hay do bạn bấm, thanh tiến trình chạy, nút **Refresh** và nút loại tiền mờ đi. Giá đang hiện ở nguyên trên thẻ cho tới khi có giá mới. Nếu lần tải đó lỗi, nhãn `Prices from …` giữ giờ của lần tải trước và đổi sang màu cảnh báo. Lần tự tải bị lỗi thì không có thông báo; ứng dụng thử lại sau 60 giây.

### Cài đặt

Bấm nút bánh răng ở góc trên bên phải thì bảng `Settings` mở ra giữa cửa sổ, phần còn lại của cửa sổ tối đi cho tới khi đóng bảng. Đóng bằng nút **✕**, phím **Esc** hoặc bấm ra ngoài bảng. Dùng bàn phím: nhấn **Tab** tới nút bánh răng rồi **Enter** hoặc **Space**; trong bảng, **Tab** đi giữa các nhóm, phím mũi tên đi giữa các ngăn, **Enter** hoặc **Space** để chọn.

**Theme** chọn giao diện: `System` (theo chế độ sáng, tối của Windows, kể cả khi Windows đổi lúc ứng dụng đang mở), `Light` hoặc `Dark`. Bấm là đổi ngay, bảng vẫn mở, và lựa chọn được nhớ cho lần mở sau. Chưa chọn lần nào, hoặc không đọc được lựa chọn đã lưu, thì là `System`. Thanh tiêu đề Windows cũng sáng, tối theo ứng dụng; nếu Windows đang bật "Show accent color on title bars and windows borders" thì thanh của cửa sổ đang dùng mang màu nhấn của Windows.

**Log level** quyết định file log (mục 4) ghi nhiều hay ít. Mức mới có hiệu lực ngay và được nhớ cho lần mở sau. Ngay dưới năm mức là một câu nói mức đang chọn ghi những gì; cả câu có màu theo mức: `Info` xanh lá, `Warning` cam (bản Sáng: nâu cam), `Error` đỏ (bản Sáng: đỏ sẫm), `Debug` và `Off` xám nhạt (bản Sáng: xám nâu).

| Mức | File log ghi |
| --- | --- |
| `Off` | Không ghi gì |
| `Error` | Chỉ các lỗi |
| `Warning` | Các lỗi, và những sự cố ứng dụng tự vượt qua được |
| `Info` (mặc định) | Lần mở ứng dụng, các lần tải giá và mọi sự cố |
| `Debug` | Mọi thứ, gồm cả từng request và từng lần đọc, ghi file |

Bên dưới là:

- `Version`: phiên bản của ứng dụng.
- `Log file`: tên file log đang được ghi; `None` khi đang để `Off` hoặc không ghi được.
- `Folder`: thư mục chứa các file log.
- `Size`: tổng dung lượng các file log trên mức tối đa 50 MB; `Unknown` khi không đo được.

Nút **Open log folder** mở thư mục đó trong File Explorer. Khi ứng dụng không ghi được vào thư mục log, bảng hiện `Cannot write to the log folder` và nút này bị khoá.

### Đổi kích thước cửa sổ

Cửa sổ kéo to tuỳ ý. Kéo nhỏ thì cửa sổ dừng ở một kích thước tối thiểu; ở đó, với cỡ chữ Windows 100%, vẫn thấy trọn ba thẻ giá và thanh đáy, không cần cuộn. Đặt cỡ chữ từ khoảng 120% thì ở kích thước đó có thể phải cuộn; kéo cửa sổ to ra thì hết. Khi phải cuộn, cuộn tới cuối thì không thẻ nào bị thanh đáy che. Kéo đổi cỡ thì bố cục đổi ngay giữa ba cột và ba hàng.

## 4. Khi có lỗi

Lần tải lúc mở ứng dụng hoặc do bạn yêu cầu (Refresh, Retry, đổi loại tiền) mà lỗi thì có một thanh thông báo ngay trên thanh đáy, kèm nút **Retry** để thử lại; thanh này không che giá trên thẻ, và câu lỗi được gửi tới trình đọc màn hình của Windows. Thanh thông báo biến mất ngay khi một lần tải mới bắt đầu: khi bạn bấm Retry, Refresh, đổi loại tiền, hoặc khi ứng dụng tự tải lại (thường trong vòng một phút). Giá đã có vẫn ở trên thẻ, kèm nhãn `Prices from …` màu cảnh báo cho biết thời điểm tải; loại tiền chưa từng tải được thì thẻ hiện `?`.

| Thông báo | Ý nghĩa | Nên làm gì |
| --- | --- | --- |
| `No internet connection` | Không kết nối được tới CoinGecko | Kiểm tra mạng, rồi bấm Retry |
| `Request timed out` | Chờ quá 30 giây không có trả lời | Mạng chậm hoặc bị chặn; thử lại sau |
| `Too many requests, try again in a minute` | CoinGecko giới hạn số lần hỏi giá | Đợi khoảng một phút, ứng dụng tự tải lại; đừng bấm Refresh liên tục |
| `Failed to load coin rates` | CoinGecko báo lỗi | Thử lại sau vài phút |
| `Unexpected response from CoinGecko` | CoinGecko trả dữ liệu ứng dụng không đọc được, hoặc đã ngừng hỗ trợ loại tiền đang chọn | Chọn loại tiền khác; nếu loại nào cũng lỗi thì thử lại sau |

### File log để tìm nguyên nhân lỗi

Ứng dụng ghi một file log chẩn đoán, chỉ nằm trên máy của bạn. Ở mức mặc định `Info` (đổi được trong `Settings`, mục 3), log ghi:

- lần mở ứng dụng, kèm số phiên bản;
- mỗi lần tải giá, kể cả tự làm mới: loại tiền, thời gian tải và kết quả; tải lỗi thì thêm nguyên nhân kỹ thuật, còn màn hình vẫn chỉ hiện câu báo lỗi ngắn như trước;
- lỗi đọc, ghi file lưu loại tiền và giá;
- mỗi lần màn hình hay bảng `Settings` đổi trạng thái (ví dụ đang tải, đã có giá, lỗi): chỉ tên trạng thái;
- những lỗi không lường trước của chính ứng dụng.

Giá các coin không được ghi vào log, trừ khi nằm trong đoạn đầu của một phản hồi không dùng được.

Ngay sau mức (`INFO`, `ERROR`…) của mỗi dòng là vị trí trong mã nguồn của ứng dụng, dạng `[<tên file>:<số dòng> <hàm>]`, ví dụ `INFO [coin_rates_cubit.dart:99 CoinRatesCubit.fetchRates] Loaded USD in 412 ms`. Phần này dành cho người sửa lỗi; dòng đầu file không có.

Khi cần báo lỗi:

1. Mở `Settings`, chọn `Debug`.
2. Làm lại thao tác gây lỗi.
3. Mở `Settings`, xem tên file ở `Log file`, bấm **Open log folder** và gửi file đó.
4. Chọn lại `Info`.

Cách tìm không qua ứng dụng (ví dụ khi ứng dụng không mở được): dán `%LOCALAPPDATA%\bitcoin_ticker\logs` vào thanh địa chỉ của File Explorer rồi nhấn Enter. Mỗi lần mở ứng dụng là một file mới, tên là ngày giờ mở, ví dụ `2026-12-28_140532.log`; mở bằng Notepad được, kể cả khi ứng dụng đang chạy. Để ứng dụng mở qua nửa đêm, hoặc file sắp quá 10 MB, thì ghi tiếp sang file mới. Ứng dụng giữ log của hôm nay và của 4 ngày gần nhất có log trước đó, tổng cộng tối đa 50 MB (mở hai cửa sổ cùng lúc thì có thể hơn); cũ hơn thì tự xoá.

Trước khi gửi file log cho người khác, hãy mở ra xem lại nội dung. Đường dẫn `%LOCALAPPDATA%` (có tên đăng nhập Windows của bạn) đã được thay bằng chính chữ `%LOCALAPPDATA%`, nhưng đường dẫn khác có thể xuất hiện trong nội dung lỗi thì không được thay. Khi máy chủ hay proxy trả về thứ không dùng được, log còn chứa đoạn đầu (tối đa 200 ký tự) của trang đó.

Không ghi được log (ví dụ ổ đĩa đầy hay không có quyền) thì ứng dụng vẫn chạy như thường; chỉ bảng `Settings` cho biết, bằng dòng `Cannot write to the log folder`.

## 5. Câu hỏi thường gặp

**Giá lệch so với sàn tôi đang dùng?** Giá là mức tổng hợp của CoinGecko từ nhiều sàn, nên lệch nhẹ so với từng sàn là bình thường.

**Mở lại ứng dụng thì loại tiền quay về USD?** Bình thường thì không: ứng dụng nhớ loại tiền bạn chọn lần cuối. Nó quay về USD, không báo lỗi, khi không đọc được lựa chọn đã lưu: file `%LOCALAPPDATA%\bitcoin_ticker\local_store.json` bị xoá, bị sửa hỏng, hoặc không ghi được. Chọn lại loại tiền là file được ghi lại. Đóng ứng dụng ngay sau khi chọn thì lựa chọn đó có thể chưa kịp lưu. Ứng dụng cũng mở bằng USD, giao diện theo `System`, mức log `Info`, khi ổ đĩa không trả lời quá 5 giây lúc mở; lần này lựa chọn cũ vẫn còn nguyên trong file, đóng rồi mở lại khi ổ đĩa đã bình thường là có lại.

**Không có mạng thì có xem được giá cũ không?** Có. Ứng dụng lưu giá tải được gần nhất của từng loại tiền. Mở ứng dụng hoặc chọn loại tiền đó là thấy giá, kèm nhãn `Prices from <ngày>, <giờ> GMT<độ lệch>` màu cảnh báo. Loại tiền chưa từng tải được trên máy này thì hiện `?`. Nếu file lưu bị xoá hoặc bị sửa hỏng thì coi như chưa lưu gì, không báo lỗi.

**Ứng dụng có lưu hay gửi dữ liệu gì của tôi không?** Ứng dụng chỉ lưu loại tiền đã chọn, giao diện đã chọn, mức log đã chọn, giá tải được gần nhất của từng loại tiền và thời điểm tải, cùng các file log chẩn đoán (mục 4), trong `%LOCALAPPDATA%\bitcoin_ticker\`. Ứng dụng không tự gửi log đi đâu. Thứ duy nhất gửi đi là yêu cầu hỏi giá tới CoinGecko, gồm mã ba coin và mã loại tiền đang chọn.

## 6. Giới hạn đã biết

- Chỉ chạy trên Windows.
- Chỉ ba coin BTC, ETH, LTC; không thêm bớt được.
- Dùng gói miễn phí của CoinGecko nên có lúc bị giới hạn lượt hỏi giá.
- Loại tiền, giao diện, mức log đã chọn và giá đã lưu gắn với tài khoản Windows trên máy này, không theo thư mục giải nén: mọi bản giải nén trên cùng máy dùng chung. Chúng không đi theo sang máy khác.
- Giá đã lưu không có hạn dùng: để lâu không tải được thì vẫn hiện giá cũ. Xem ngày, giờ và màu của nhãn.
- Chu kỳ tự cập nhật là 60 giây, không đổi và không tắt được.
- Đóng ứng dụng ngay khi giá vừa hiện, hoặc mở hai cửa sổ ứng dụng cùng lúc, thì có thể mất một lần lưu.
- Kích thước cửa sổ tối thiểu tính cho cỡ chữ 100% của Windows (Settings > Accessibility > Text size). Đặt cỡ chữ lớn hơn thì giá không xuống dòng: giá dài hơn chỗ có sẵn được thu nhỏ cho vừa, cửa sổ hẹp thì thẻ xếp dọc (tên và mã, giá, loại tiền), thanh đáy thành hai tầng (nhãn giờ ở trên, hai nút ở dưới) và có thể phải cuộn. Kéo cửa sổ to ra thì hết.
