# Đặc tả kiểm thử thủ công — bitcoin_ticker

Bộ ca kiểm thử do **người dùng** tự tay chạy. Cấu trúc ca theo ISO/IEC/IEEE 29119-3: mỗi ca có mã, mục tiêu, truy vết về yêu cầu, độ ưu tiên, điều kiện trước, thao tác và kết quả mong đợi. File này chỉ chứa ca; kết quả smoke test ghi ở [test-runs/](test-runs/README.md).

Cùng một bộ ca, chạy theo hai cách:

| | **Sanity test** | **Smoke test** |
| --- | --- | --- |
| Khi nào | Ngay sau khi một mục backlog hoặc một bug được làm xong | Khi có một bản release (`/release` đã tạo file zip) |
| Trả lời câu hỏi | Thay đổi vừa làm có chạy đúng không | Bản build này có đủ ổn để phát hành không |
| Chạy ca nào | **Vài ca** do phiên chính gợi ý: các ca của yêu cầu vừa đổi và ca của phần code dùng chung bị đụng tới | **Toàn bộ** ca đang `Áp dụng` |
| Chạy trên | Bản chạy từ mã nguồn: `fvm flutter run -d windows` | Bản giải nén từ file zip trong `dist/` |
| Ghi kết quả | Tick dòng `Sanity` của mục trong [BACKLOG.md](BACKLOG.md) | Một file trong `test-runs/` |
| Không đạt thì | `/fix-bug <mã ca>` | Theo mục 4: ca Cao chặn phát hành |
| Bắt buộc | Không. Bỏ qua thì smoke test của bản phát hành vẫn chạy các ca đó, chỉ là bug lộ ra muộn hơn | Có. Không có smoke đạt thì không gắn tag |

## 1. Phạm vi

- **Kiểm**: mọi yêu cầu chức năng `F..` trong [REQUIREMENTS.md](REQUIREMENTS.md) trên Windows, qua thao tác của người dùng thật.
- **Không kiểm**: chi tiết đã có test tự động phủ (từng kiểu response hỏng của API, từng loại tiền), hiệu năng đo bằng công cụ, mã nguồn.
- Hành vi đúng được mô tả ở [USER_MANUAL.md](USER_MANUAL.md); cái gì mới ở bản này xem release note của bản đó trong [release-notes/](release-notes/).

## 2. Điều kiện bắt đầu

**Sanity test**: mục backlog đã commit và cổng chất lượng xanh; máy có mạng. Chạy app bằng `fvm flutter run -d windows` trong thư mục project. Ca `ST-NF-01` (cài từ file zip) không chạy được theo cách này và không bao giờ nằm trong gợi ý sanity.

**Smoke test**: chỉ chạy khi đủ cả bốn điều:

1. Có file `dist/bitcoin_ticker-<phiên bản>-windows.zip` do `/release` tạo; cổng chất lượng và audit của bản đó đã qua.
2. File zip đã được giải nén ra một thư mục **ngoài** project. Chạy `bitcoin_ticker.exe` từ thư mục đó, không chạy bản trong `build/`.
3. Máy Windows có mạng, và có cách ngắt mạng nhanh (tắt Wi-Fi hoặc rút cáp).
4. Đã có file kết quả của lần chạy này trong `docs/test-runs/` (`/release` tạo sẵn).

## 3. Cách chạy và ghi kết quả

Chung cho cả hai cách:

- Mỗi ca tự đủ: làm đúng "Điều kiện trước" là chạy được, không phụ thuộc ca khác.
- Một ca `Đạt` khi **mọi** dòng kết quả mong đợi đều đúng. Chỉ cần một dòng sai là `Không đạt`: ghi số thao tác bị sai và nguyên văn thứ đã thấy.
- Gặp `Too many requests, try again in a minute` trong lúc chạy: đó là giới hạn của CoinGecko, không phải lỗi của ca đang chạy. Đợi một phút rồi làm lại thao tác đó. (Trừ khi ca đang kiểm chính thông báo lỗi.)
- App tự tải lại giá mỗi 60 giây, nên thanh thông báo lỗi có thể biến mất trước khi kịp đọc hoặc bấm `Retry` (ST-F5-01, ST-F10-01, ST-F4-02). Gặp vậy thì làm lại từ thao tác 1; với ST-F4-02 thì tắt mạng lại trước đã, vì thao tác 2 của ca đó đã bật mạng.

Sanity test:

- Chạy các ca phiên chính đã gợi ý ở cuối `/next-item` hoặc `/fix-bug` (cũng là các ca ghi trên dòng `Sanity` của mục trong BACKLOG).
- Báo lại trong hội thoại: đạt, hoặc ca nào sai ở thao tác nào. Phiên chính tick dòng `Sanity` kèm ngày và commit; ca không đạt thì mở `/fix-bug <mã ca>`.

Smoke test:

- Chạy các ca có trạng thái **Áp dụng** theo thứ tự trong bảng ở mục 5.
- Với mỗi ca, ghi vào file kết quả một trong ba giá trị: `Đạt`, `Không đạt`, `Không chạy được` (kèm lý do).
- Thấy điều bất thường ngoài các ca: ghi vào mục "Quan sát khác" của file kết quả.

## 4. Điều kiện đạt của smoke test

| Ưu tiên | Ý nghĩa | Khi không đạt |
| --- | --- | --- |
| **Cao** | Chức năng chính hoặc sai dữ liệu | Không phát hành. Mỗi ca là một bug (`/fix-bug <mã ca>`), sửa xong build lại và chạy lại **toàn bộ** |
| **Trung bình** | Trải nghiệm kém nhưng vẫn dùng được | Người dùng quyết định: sửa trước, hoặc phát hành và ghi vào "Giới hạn đã biết" của CHANGELOG |
| **Thấp** | Trình bày | Phát hành được; thành mục backlog |

Bản phát hành **đạt** khi mọi ca Cao đều `Đạt` và người dùng đã quyết định về từng ca Trung bình không đạt.

Sanity test không có ngưỡng riêng: ca nào không đạt cũng là một bug cần sửa trước khi làm mục kế tiếp, vì mục sau xây trên mục này.

## 5. Danh sách ca

Bảng xếp theo thứ tự chạy smoke test, gom theo trạng thái mạng, không theo mã ca (mã không đổi, không dùng lại). Cột **Mạng** là trạng thái mạng khi bắt đầu ca: `có` hoặc `tắt`. Các ca tắt mạng chạy liền nhau để ít phải tắt, bật mạng.

| Mã | Tên | Yêu cầu | Ưu tiên | Mạng | Trạng thái |
| --- | --- | --- | --- | --- | --- |
| ST-NF-01 | Cài từ file zip và khởi động | Phạm vi | Cao | có | Áp dụng |
| ST-F1-01 | Xem giá ba coin khi mở app | F1, F3 | Cao | có | Áp dụng |
| ST-F7-01 | Hiện giá đã lưu khi mở app | F7 | Cao | có | Áp dụng |
| ST-F1-02 | Định dạng giá theo loại tiền | F1 | Cao | có | Áp dụng |
| ST-F2-01 | Đổi loại tiền | F2 | Cao | có | Áp dụng |
| ST-F2-02 | Đổi loại tiền liên tiếp | F2 | Trung bình | có | Đã bỏ: F9 không còn cho đổi liên tiếp; tiêu chí F2 về kết quả cũ vẫn được test cubit giữ |
| ST-F9-01 | Nút loại tiền bị khóa khi đang tải | F9 | Trung bình | có | Áp dụng |
| ST-F4-01 | Tải lại bằng nút Refresh | F3, F4 | Cao | có | Áp dụng |
| ST-F8-01 | Tự làm mới giá | F8 | Cao | có | Áp dụng |
| ST-F12-01 | Nhãn giờ luôn hiện và đổi sau mỗi lần tải | F12 | Cao | có | Áp dụng |
| ST-F5-01 | Báo lỗi dễ hiểu khi mất mạng | F5 | Cao | có | Áp dụng |
| ST-F9-02 | Nút loại tiền mở lại sau khi tải lỗi | F9 | Cao | tắt | Áp dụng |
| ST-F7-02 | Giữ giá đã lưu khi mất mạng | F7 | Cao | tắt | Áp dụng |
| ST-F10-01 | Tải lại thì ẩn thông báo lỗi cũ | F10 | Trung bình | tắt | Áp dụng |
| ST-F7-03 | Loại tiền chưa từng tải khi mất mạng | F7 | Trung bình | tắt | Áp dụng |
| ST-F4-02 | Thử lại sau lỗi bằng Retry | F4 | Cao | tắt | Áp dụng |
| ST-F8-02 | Tự làm mới bị lỗi thì im lặng | F8 | Cao | có | Áp dụng |
| ST-F8-03 | Lỗi do người dùng bấm vẫn được báo | F8 | Trung bình | tắt | Áp dụng |
| ST-F12-02 | Nhãn đổi màu khi giá cũ | F12 | Cao | có | Áp dụng |
| ST-F13-04 | Thông báo lỗi không che giá | F13 | Cao | có | Áp dụng |
| ST-F1-03 | Đổi kích thước cửa sổ | F1 | Trung bình | có | Áp dụng |
| ST-F11-01 | Kích thước cửa sổ tối thiểu | F11 | Trung bình | có | Áp dụng |
| ST-F13-01 | Giao diện mới khi có giá | F13 | Trung bình | có | Áp dụng |
| ST-F13-02 | Bố cục theo cỡ cửa sổ | F13 | Trung bình | có | Áp dụng |
| ST-F13-03 | Bảng chọn loại tiền | F13 | Cao | có | Áp dụng |
| ST-F15-01 | Log ghi lần mở app và lần tải giá | F15 | Trung bình | có | Áp dụng |
| ST-F15-02 | Log ghi lỗi gốc khi mất mạng | F15 | Trung bình | có | Áp dụng |
| ST-F17-01 | Log ghi vị trí trong mã nguồn | F17 | Trung bình | có | Áp dụng |
| ST-F17-02 | Màu theo mức trên console | F17 | Thấp | có | Áp dụng |
| ST-F16-01 | Mở và đóng bảng Settings | F16 | Cao | có | Áp dụng |
| ST-F16-02 | Đổi mức log có hiệu lực ngay | F16 | Cao | có | Áp dụng |
| ST-F16-03 | Nhớ mức log đã chọn | F16 | Trung bình | có | Áp dụng |
| ST-F16-04 | Bảng Settings ở cửa sổ nhỏ nhất và khi không ghi được log | F16 | Trung bình | có | Áp dụng |
| ST-F16-05 | Mức log của console chỉ dành cho dev | F16 | Trung bình | có | Áp dụng |
| ST-F18-01 | Nền tối đi khi mở bảng Settings | F18 | Trung bình | có | Áp dụng |
| ST-F18-02 | Câu mô tả có màu theo mức log | F18 | Trung bình | có | Áp dụng |
| ST-F14-01 | Đổi giao diện bằng công tắc | F14 | Cao | có | Chờ B51 |
| ST-F14-02 | Nhớ giao diện đã chọn | F14 | Cao | có | Chờ B51 |
| ST-F14-03 | Theo chế độ của Windows | F14 | Cao | có | Chờ B51 |
| ST-F14-04 | Bản Sáng đọc được ở mọi trạng thái | F14 | Trung bình | có | Áp dụng |
| ST-F14-05 | Hiệu ứng chuyển màu | F14 | Thấp | có | Chờ B51 |
| ST-F6-01 | Nhớ loại tiền đã chọn | F6 | Cao | có | Áp dụng |
| ST-F15-03 | Chỉ giữ log của 5 ngày | F15 | Trung bình | có | Áp dụng |
| ST-F15-04 | Không ghi được log thì app vẫn chạy | F15 | Cao | có | Áp dụng |
| ST-NF-02 | Đóng app | Phạm vi | Trung bình | có | Áp dụng |

Quy tắc giữ danh sách:

- Mã ca `ST-<mã yêu cầu>-<số>` không bao giờ đổi và không dùng lại. Ca bị bỏ thì ghi trạng thái `Đã bỏ` kèm lý do, không xoá dòng.
- Ca mới được viết cùng lúc với yêu cầu (`/requirement`), ở trạng thái `Chờ <mã mục backlog>`. Người cài đặt chuyển thành `Áp dụng` trong cùng commit làm xong tính năng.
- Hành vi đổi thì sửa ca trong cùng commit đổi hành vi.
- Mọi yêu cầu `F..` phải có ít nhất một ca. Bug đã tới tay người dùng thì thêm hoặc siết một ca.

## 6. Các ca đang áp dụng

### ST-NF-01 — Cài từ file zip và khởi động

| | |
| --- | --- |
| Mục tiêu | Bản đóng gói tự đủ để chạy trên máy không có môi trường phát triển |
| Yêu cầu | REQUIREMENTS mục 1 (Windows desktop) |
| Ưu tiên | Cao |
| Điều kiện trước | File zip đã giải nén ra thư mục ngoài project. App chưa chạy |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở thư mục vừa giải nén | Có `bitcoin_ticker.exe`, thư mục `data`, `USER_MANUAL.md`, `RELEASE_NOTES.md` |
| 2 | Chạy `bitcoin_ticker.exe` | Cửa sổ app mở ra trong vòng 5 giây, đáy cửa sổ app có một thanh nổi gồm nút loại tiền và nút Refresh; tên `Coin Ticker` chỉ ở thanh tiêu đề Windows. Không có hộp thoại báo thiếu file `.dll` |
| 3 | Mở `RELEASE_NOTES.md` trong thư mục đó | Có phần tiếng Anh và phần tiếng Việt, cùng nội dung; nói về đúng số phiên bản trong tên file zip; không có mã nội bộ (`F..`, `B..`, `ST-..`) |

### ST-F1-01 — Xem giá ba coin khi mở app

| | |
| --- | --- |
| Mục tiêu | Mở app là thấy giá hiện tại của BTC, ETH, LTC theo USD, và biết app đang tải |
| Yêu cầu | F1, F3 |
| Ưu tiên | Cao |
| Điều kiện trước | Máy có mạng. App chưa chạy; lần trước đóng app khi đang chọn `USD`, hoặc chưa mở lần nào |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Chạy `bitcoin_ticker.exe` và nhìn ngay vào cửa sổ | Trong lúc tải: thanh tiến trình chạy ở mép dưới thanh nổi ở đáy cửa sổ. Chưa có giá `USD` đã lưu thì ba thẻ hiện `?` ở chỗ giá, dưới là `USD`; đã có thì ba thẻ hiện giá đó kèm nhãn `Prices from <ngày>, <giờ:phút:giây> GMT<độ lệch>` cạnh nút Refresh, màu cảnh báo (cam nhạt; bản Sáng là nâu cam) |
| 2 | Đợi tối đa 35 giây | Thanh tiến trình biến mất. Mỗi thẻ hiện tên coin, mã (`Bitcoin` `BTC`, `Ethereum` `ETH`, `Litecoin` `LTC`) và giá dạng `46,942.50`: có dấu phẩy hàng nghìn, đúng hai chữ số thập phân; dưới giá là `USD` |
| 3 | Nhìn nút loại tiền trên thanh đáy | Đang hiện `USD` |
| 4 | Mở coingecko.com, so giá Bitcoin theo USD | Giá trong app lệch không quá 2% |

### ST-F7-01 — Hiện giá đã lưu khi mở app

| | |
| --- | --- |
| Mục tiêu | Mở app là thấy ngay giá lần trước, có ghi rõ thời điểm, rồi được thay bằng giá mới |
| Yêu cầu | F7 |
| Ưu tiên | Cao |
| Điều kiện trước | Đã từng tải giá `USD` thành công ở lần chạy trước, và lần đó đóng app khi đang chọn `USD`. Máy có mạng. App đang mở, đang chọn `USD`: bấm Refresh, đợi tải xong, đọc ngày và giờ (tới giây) trên nhãn ngay trước khi đóng app, ghi lại, rồi đóng app |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Chạy app và nhìn ngay vào ba thẻ | Ba thẻ hiện giá (không phải `?`) kèm nhãn cạnh nút Refresh, dạng `Prices from 24 Dec, 14:05:32 GMT+7`, màu cảnh báo (cam nhạt; bản Sáng là nâu cam), đúng ngày và giờ đã ghi, tới giây. Thanh tiến trình đang chạy |
| 2 | Đợi tải xong | Nhãn đổi sang giờ của lần tải vừa xong, màu bình thường. Giá có thể đã đổi |

Nếu tải xong trước khi kịp nhìn ở thao tác 1: ghi lại ngày và giờ mới (lúc tải vừa xong), đóng app rồi làm lại. Thử ba lần vẫn không kịp thì ghi `Không chạy được` kèm lý do.

### ST-F1-02 — Định dạng giá theo loại tiền

| | |
| --- | --- |
| Mục tiêu | Giá hiện đúng số chữ số thập phân của từng loại tiền và luôn kèm mã loại tiền |
| Yêu cầu | F1 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở và đang hiện giá |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Chọn `JPY` | Trên ba thẻ, dưới giá là `JPY`. Giá **không** có phần thập phân, có dấu phẩy hàng nghìn, ví dụ `7,139,729` |
| 2 | Chọn `EUR` | Trên ba thẻ, dưới giá là `EUR`. Giá có đúng hai chữ số thập phân |
| 3 | Nhìn thẻ LTC | Giá LTC có phần thập phân khác `.00` ở phần lớn thời điểm, tức là không bị làm tròn thành số nguyên |

### ST-F2-01 — Đổi loại tiền

| | |
| --- | --- |
| Mục tiêu | Chọn loại tiền khác thì giá được tải lại theo loại tiền đó |
| Yêu cầu | F2 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang hiện giá theo `USD` |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút loại tiền trên thanh đáy | Bảng chọn mở ngay trên thanh đáy, hiện đủ 21 mã loại tiền từ `AUD` đến `ZAR` cùng lúc, không phải cuộn |
| 2 | Chọn `GBP` | Bảng đóng lại, nút hiện `GBP`. Thanh tiến trình chạy. Ba thẻ đổi sang `?`, dưới là `GBP` (đã có giá `GBP` lưu sẵn thì sang giá đó kèm nhãn `Prices from <ngày>, <giờ:phút:giây> GMT<độ lệch>`, màu cảnh báo (cam nhạt; bản Sáng là nâu cam)) rồi sang giá mới, dưới giá là `GBP`, nhãn mang giờ của lần tải này, màu bình thường |
| 3 | So con số của BTC với lúc còn là USD | Con số khác đi (giá theo bảng Anh thấp hơn theo đô la Mỹ) |

### ST-F9-01 — Nút loại tiền bị khóa khi đang tải

| | |
| --- | --- |
| Mục tiêu | Không đổi được loại tiền khi lần tải trước chưa xong, và người dùng thấy rõ điều đó |
| Yêu cầu | F9 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang hiện giá theo `USD`, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút loại tiền, chọn `EUR` | Thanh tiến trình chạy; nút loại tiền mờ đi và hiện `EUR` |
| 2 | Trong lúc thanh tiến trình còn chạy, bấm nút loại tiền | Bảng chọn không mở ra |
| 3 | Đợi tối đa 35 giây cho tới khi thanh tiến trình biến mất | Trên ba thẻ, dưới giá là `EUR`; nút loại tiền hết mờ |
| 4 | Bấm nút loại tiền, chọn `USD` | Bảng mở ra và chọn được; sau khi tải xong, trên ba thẻ dưới giá là `USD` |

Nếu tải xong trước khi kịp bấm ở thao tác 2: làm lại từ thao tác 1 với một loại tiền khác. Thử ba lần vẫn không kịp thì ghi `Không chạy được` kèm lý do.

### ST-F4-01 — Tải lại bằng nút Refresh

| | |
| --- | --- |
| Mục tiêu | Người dùng chủ động lấy được giá mới và thấy app đang tải |
| Yêu cầu | F3, F4 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang hiện giá, không đang tải. Máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Di chuột lên nút mũi tên tròn ở bên phải thanh đáy | Hiện chú thích `Refresh` |
| 2 | Bấm nút đó | Thanh tiến trình chạy. Nút mờ đi và bấm không có tác dụng trong lúc tải |
| 3 | Đợi tối đa 35 giây | Thanh tiến trình biến mất, nút sáng lại, ba thẻ hiện giá theo đúng loại tiền đang chọn |

### ST-F8-01 — Tự làm mới giá

| | |
| --- | --- |
| Mục tiêu | Giá tự cập nhật mỗi 60 giây mà người dùng không phải bấm gì |
| Yêu cầu | F8 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang hiện giá, máy có mạng. Có đồng hồ bấm giây |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Không chạm vào app trong 3 phút, bấm giờ mỗi lần thanh tiến trình tự hiện | Thanh tiến trình tự hiện ít nhất 2 lần; hai lần liên tiếp cách nhau từ 55 đến 70 giây |
| 2 | Sau một lần tự làm mới, đợi khoảng 40 giây rồi bấm Refresh, và bấm giờ tới lần tự làm mới kế tiếp | Lần kế tiếp đến khoảng 60 giây sau lúc bấm Refresh, không phải khoảng 20 giây |

### ST-F12-01 — Nhãn giờ luôn hiện và đổi sau mỗi lần tải

| | |
| --- | --- |
| Mục tiêu | Lúc nào cũng biết giá trên thẻ được tải lúc nào |
| Yêu cầu | F12 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang hiện giá, máy có mạng. Đồng hồ Windows hiện được giây (bấm vào đồng hồ trên thanh tác vụ) |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm Refresh, đợi tải xong rồi nhìn cạnh nút Refresh | Có nhãn ghi ngày, giờ, phút, giây và múi giờ, ví dụ `Prices from 24 Dec, 14:05:32 GMT+7`. Giờ khớp đồng hồ của máy lúc tải xong (lệch tối đa 5 giây); múi giờ khớp cài đặt của Windows (Việt Nam là `GMT+7`). Nhãn không biến mất |
| 2 | Đợi khoảng 5 giây, bấm Refresh lần nữa, đợi tải xong | Trong lúc tải, nhãn giữ giờ cũ. Tải xong thì nhãn đổi sang giờ mới |
| 3 | Không chạm vào app trong 70 giây | Sau lần tự làm mới, nhãn tự đổi sang giờ mới, muộn hơn giờ ở thao tác 2 khoảng 60 giây |
| 4 | Chọn loại tiền khác, đợi tải xong | Nhãn hiện giờ của lần tải loại tiền mới, màu bình thường |
| 5 | Kéo cửa sổ về kích thước nhỏ nhất | Nhãn tách thành hai dòng, vẫn đủ chữ `Prices from`, ngày, giờ, phút, giây và múi giờ. Cả hai dòng của nhãn, nút loại tiền và nút Refresh đều hiện đủ trên thanh đáy, không bị cắt |

### ST-F5-01 — Báo lỗi dễ hiểu khi mất mạng

| | |
| --- | --- |
| Mục tiêu | Khi không có mạng, app báo bằng câu người dùng hiểu được và cho thử lại |
| Yêu cầu | F5 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang hiện giá theo `USD`. Máy đang có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Ngắt mạng (tắt Wi-Fi hoặc rút cáp) | Giá trên ba thẻ chưa đổi |
| 2 | Bấm nút Refresh | Thanh tiến trình chạy |
| 3 | Đợi tối đa 35 giây | Thanh thông báo ngay trên thanh đáy hiện đúng một trong hai câu `No internet connection` hoặc `Request timed out`, kèm nút `Retry` |
| 4 | Đọc kỹ thanh thông báo | Không có con số mã lỗi; không có các chữ `Exception`, `Error:`, `null`, `type`; không có địa chỉ web |
| 5 | Nhìn ba thẻ, nút Refresh và nút loại tiền trên thanh đáy | Ba thẻ giữ nguyên giá `USD`; nhãn `Prices from <ngày>, <giờ:phút:giây> GMT<độ lệch>` cạnh nút Refresh giữ nguyên giờ và đổi sang màu cảnh báo (cam nhạt; bản Sáng là nâu cam), hình đồng hồ trước nhãn đổi thành hình tam giác. Nút loại tiền vẫn hiện `USD` |

Sau ca này: khi chạy smoke thì giữ mạng tắt cho ca kế tiếp (`ST-F9-02`); khi chạy riêng (sanity) thì bật mạng lại.

### ST-F9-02 — Nút loại tiền mở lại sau khi tải lỗi

| | |
| --- | --- |
| Mục tiêu | Một lần tải lỗi không khóa nút loại tiền vĩnh viễn |
| Yêu cầu | F9 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang chọn `USD` (thẻ hiện giá hoặc `?` đều được). Máy **không** có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút loại tiền, chọn `GBP`, đợi tối đa 35 giây cho tới khi thanh thông báo lỗi hiện | Có thanh thông báo lỗi mạng; nút loại tiền hết mờ và hiện `GBP` |
| 2 | Bấm nút loại tiền, chọn `USD` | Bảng mở ra và chọn được; thanh tiến trình chạy |

Sau ca này: đợi thanh thông báo lỗi hiện (tối đa 35 giây, lúc đó Refresh và nút loại tiền mở lại); khi chạy smoke thì giữ mạng tắt cho ca kế tiếp (`ST-F7-02`); khi chạy riêng (sanity) thì bật mạng lại.

Phần "không có request thứ hai" của F10 không nhìn thấy được trên giao diện, nên chỉ được kiểm bằng test tự động, không có ca thủ công.

### ST-F7-02 — Giữ giá đã lưu khi mất mạng

| | |
| --- | --- |
| Mục tiêu | Mất mạng vẫn xem được giá lần trước và biết nó cũ |
| Yêu cầu | F7 |
| Ưu tiên | Cao |
| Điều kiện trước | Đã từng tải giá `USD` thành công, và lần cuối đang chọn `USD`. App đang đóng (đang mở thì đóng). Máy **không** có mạng. Biết ngày và giờ (tới giây) của lần tải `USD` thành công gần nhất, đọc trên nhãn ngay trước khi đóng app: khi chạy smoke, app đang mất mạng nên nhãn vẫn ghi giờ của lần tải đó; khi chạy riêng (sanity) thì trước khi ngắt mạng bấm Refresh ở `USD`, đợi tải xong, rồi ngắt mạng, đọc nhãn và đóng app |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Chạy app | Ba thẻ hiện giá lần trước kèm nhãn `Prices from <ngày>, <giờ:phút:giây> GMT<độ lệch>`, màu cảnh báo (cam nhạt; bản Sáng là nâu cam), đúng ngày và giờ của lần tải `USD` thành công gần nhất, tới giây |
| 2 | Đợi tối đa 35 giây | Có thanh thông báo lỗi mạng. Ba thẻ **vẫn** hiện giá và nhãn; không thẻ nào đổi thành `?` |

Sau ca này: khi chạy smoke thì giữ mạng tắt cho ca kế tiếp (`ST-F10-01`); khi chạy riêng (sanity) thì bật mạng lại.

### ST-F10-01 — Tải lại thì ẩn thông báo lỗi cũ

| | |
| --- | --- |
| Mục tiêu | Không bao giờ thấy thông báo lỗi của một lần tải đã qua bên cạnh lần tải đang chạy |
| Yêu cầu | F10 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang chọn `USD` (thẻ hiện giá hoặc `?` đều được). Máy **không** có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm Refresh, đợi tối đa 35 giây cho tới khi thanh thông báo lỗi hiện | Có thanh thông báo lỗi mạng kèm nút `Retry` |
| 2 | Trong lúc thanh thông báo còn hiện, bấm Refresh | Thanh thông báo cũ biến mất ngay khi bấm; thanh tiến trình chạy |
| 3 | Đợi tối đa 35 giây cho tới khi thanh thông báo lỗi hiện lại | Có thanh thông báo lỗi mạng mới |
| 4 | Trong lúc thanh thông báo còn hiện, bấm nút loại tiền và chọn `EUR` | Thanh thông báo cũ biến mất ngay khi chọn; thanh tiến trình chạy |

Sau ca này: đợi thanh thông báo lỗi hiện (tối đa 35 giây, lúc đó Refresh và nút loại tiền mở lại); khi chạy smoke thì giữ mạng tắt cho ca kế tiếp (`ST-F7-03`); khi chạy riêng (sanity) thì bật mạng lại.

### ST-F7-03 — Loại tiền chưa từng tải khi mất mạng

| | |
| --- | --- |
| Mục tiêu | Không có giá đã lưu thì app nói thật là chưa có, không hiện giá của loại tiền khác |
| Yêu cầu | F7 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở. Máy **không** có mạng. Đã nghĩ sẵn một loại tiền chưa từng tải được giá trên máy này (ví dụ `ILS`), chưa chọn nó trong app |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Chọn loại tiền đó, đợi tối đa 35 giây | Ba thẻ hiện `?` kèm mã loại tiền vừa chọn. Không có nhãn giờ cạnh nút Refresh. Có thanh thông báo lỗi mạng |

Sau ca này: chọn lại `USD` và đợi thanh thông báo lỗi hiện; khi chạy smoke thì giữ mạng tắt cho ca kế tiếp (`ST-F4-02`); khi chạy riêng (sanity) thì bật mạng lại.

### ST-F4-02 — Thử lại sau lỗi bằng Retry

| | |
| --- | --- |
| Mục tiêu | Sau lỗi, người dùng phục hồi được mà không phải mở lại app |
| Yêu cầu | F4 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở. Máy đang **không** có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút Refresh, đợi thanh thông báo lỗi hiện | Có thanh thông báo kèm nút `Retry` |
| 2 | Bật mạng lại, đợi Windows báo đã kết nối | — |
| 3 | Bấm `Retry` trên thanh thông báo | Thanh tiến trình chạy, rồi ba thẻ hiện giá mới; nhãn đổi sang giờ mới, màu bình thường |
| 4 | Nhìn đáy cửa sổ | Không còn thanh thông báo lỗi |

### ST-F8-02 — Tự làm mới bị lỗi thì im lặng

| | |
| --- | --- |
| Mục tiêu | Mất mạng trong lúc để app mở không làm bật thông báo lỗi lặp đi lặp lại |
| Yêu cầu | F8 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang hiện giá vừa tải. Máy đang có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Ngắt mạng. Không chạm vào app trong 3 phút | **Không** có thanh thông báo lỗi nào bật lên |
| 2 | Nhìn ba thẻ | Vẫn hiện giá cũ, kèm nhãn `Prices from <ngày>, <giờ:phút:giây> GMT<độ lệch>`, màu cảnh báo (cam nhạt; bản Sáng là nâu cam) |

Sau ca này: khi chạy smoke thì giữ mạng tắt cho ca kế tiếp (`ST-F8-03`); khi chạy riêng (sanity) thì bật mạng lại.

### ST-F8-03 — Lỗi do người dùng bấm vẫn được báo

| | |
| --- | --- |
| Mục tiêu | Việc im lặng ở ST-F8-02 không nuốt mất lỗi của thao tác người dùng chủ động làm |
| Yêu cầu | F8 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang hiện giá. Máy **không** có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm Refresh, đợi tối đa 35 giây | Có thanh thông báo lỗi mạng kèm nút `Retry` |

Sau ca này: bật mạng lại.

### ST-F12-02 — Nhãn đổi màu khi giá cũ

| | |
| --- | --- |
| Mục tiêu | Nhìn nhãn là biết app không cập nhật được giá |
| Yêu cầu | F12 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở. Máy có mạng. Bấm Refresh, đợi tải xong, ghi lại giờ trên nhãn |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Ngắt mạng, bấm Refresh, đợi tối đa 35 giây | Có thanh thông báo lỗi mạng. Nhãn vẫn ghi giờ đã ghi lại, đổi sang màu cảnh báo (cam nhạt; bản Sáng là nâu cam), hình đồng hồ trước nhãn đổi thành hình tam giác |
| 2 | Bật mạng lại, đợi Windows báo đã kết nối, bấm Refresh, đợi tải xong | Nhãn đổi sang giờ mới, trở về màu bình thường và hình đồng hồ |

### ST-F13-04 — Thông báo lỗi không che giá

| | |
| --- | --- |
| Mục tiêu | Khi lỗi vẫn đọc được giá cũ và biết cách thử lại |
| Yêu cầu | F13 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở ở cỡ nhỏ nhất, đang chọn `USD`, đang hiện giá. Máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Ngắt mạng, bấm Refresh, đợi tối đa 35 giây | Ngay trên thanh đáy hiện thông báo `No internet connection` hoặc `Request timed out`, có nút `Retry`. Nút bánh răng, cả ba giá và thanh đáy vẫn thấy đủ, không bị che. Nhãn giờ đổi màu và có thêm dấu hiệu khác lúc bình thường, không chỉ là màu |
| 2 | Phóng to toàn màn hình | Thông báo vẫn ngay trên thanh đáy, không che giá |
| 3 | Bật mạng lại, đợi Windows báo đã kết nối, bấm `Retry` | Thông báo biến mất ngay; thanh tiến trình chạy; tải xong thì nhãn đổi sang giờ mới và trở về màu bình thường |

Nếu thông báo biến mất trước thao tác 3 vì app tự làm mới: tắt mạng lại rồi làm lại từ thao tác 1.

### ST-F1-03 — Đổi kích thước cửa sổ

| | |
| --- | --- |
| Mục tiêu | Mọi phần của màn hình luôn tới được ở mọi kích thước cửa sổ |
| Yêu cầu | F1 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang hiện giá |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Kéo góc cửa sổ cho nhỏ hết mức Windows cho phép, theo cả hai chiều | Không có dải sọc vàng đen báo tràn ở bất kỳ cạnh nào |
| 2 | Không cuộn, bấm nút loại tiền trên thanh đáy và chọn một loại tiền | Nút bánh răng và thanh đáy nằm trọn trong cửa sổ; màn hình không có thanh cuộn. Bảng chọn mở ra, không có thanh cuộn, và chọn được |
| 3 | Phóng to cửa sổ toàn màn hình | Ba thẻ xếp ba cột đều nhau, kín cửa sổ và chạy xuống dưới thanh đáy; thanh đáy nổi sát đáy cửa sổ; không có sọc báo tràn |

### ST-F11-01 — Kích thước cửa sổ tối thiểu

| | |
| --- | --- |
| Mục tiêu | Ở mọi kích thước cửa sổ, mọi thành phần đều đọc rõ và dùng được |
| Yêu cầu | F11 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang hiện giá, máy có mạng. Biết kích thước tối thiểu ghi trong ARCHITECTURE.md |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Kéo góc dưới bên phải của cửa sổ vào trong hết mức có thể, theo cả hai chiều | Cửa sổ dừng ở kích thước tối thiểu, không nhỏ hơn |
| 2 | Nhìn toàn bộ cửa sổ | Thấy trọn nút bánh răng, ba thẻ giá và thanh đáy, không phần nào che phần nào; không có thanh cuộn, không có dải sọc vàng đen; không chuỗi giá nào bị cắt hay xuống dòng |
| 3 | Bấm nút loại tiền, chọn `RUB`, đợi tối đa 35 giây | Ba thẻ hiện giá theo `RUB`, mỗi chuỗi nằm trọn trên một dòng |
| 4 | Kéo cạnh trái, rồi cạnh trên của cửa sổ vào trong hết mức | Cửa sổ cũng dừng ở đúng chiều rộng và chiều cao tối thiểu |
| 5 | Phóng to cửa sổ toàn màn hình | Ba thẻ xếp ba cột đều nhau, kín cửa sổ và chạy xuống dưới thanh đáy; thanh đáy nổi sát đáy cửa sổ |

### ST-F13-01 — Giao diện mới khi có giá

| | |
| --- | --- |
| Mục tiêu | Nhìn là đọc được giá ngay, và mọi nút điều khiển nằm một chỗ |
| Yêu cầu | F13 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở ở cỡ lúc mới mở (1280 × 720), đang chọn `USD`, đang hiện giá, máy có mạng, đang chọn `Dark` ở phần `Theme` của bảng `Settings` |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Nhìn toàn bộ cửa sổ | Nền tối. Ba thẻ xếp ba cột: Bitcoin tím, Ethereum hồng, Litecoin xanh cyan. Trên mỗi thẻ có tên coin, mã, giá và `USD`; giá là chữ lớn nhất. Góc trên bên phải, phía trên các thẻ, có nút tròn hình bánh răng. Không còn dòng `Coin Ticker` bên trong cửa sổ |
| 2 | Nhìn đáy cửa sổ | Một thanh nổi có nút `USD`, nhãn `Prices from <ngày>, <giờ:phút:giây> GMT<độ lệch>` (trước nhãn là hình đồng hồ) và nút Refresh. Nền thanh mờ, có viền sáng; ba thẻ chạy xuống dưới thanh |
| 3 | Bấm Refresh | Thanh tiến trình chạy trên thanh đáy, tối đa 35 giây; nút `USD` và Refresh mờ đi trong lúc đó. Giá vẫn hiện trên thẻ. Tải xong thì nhãn đổi sang giờ mới |

### ST-F13-02 — Bố cục theo cỡ cửa sổ

| | |
| --- | --- |
| Mục tiêu | Kéo cửa sổ tới cỡ nào cũng đọc được đủ ba giá |
| Yêu cầu | F13 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, máy có mạng. Chọn `RUB` (giá dài nhất), đợi tải xong |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Kéo hẹp cửa sổ từ từ, từ cỡ lúc mới mở tới nhỏ nhất | Tới một lúc ba cột chuyển thành ba hàng. Ở mọi cỡ, mỗi giá nằm trọn trên một dòng, không bị cắt; không có sọc vàng đen báo tràn |
| 2 | Ở cỡ nhỏ nhất, nhìn toàn bộ cửa sổ | Thấy trọn nút bánh răng, ba thẻ và thanh đáy, không cần cuộn, không phần nào che phần nào |
| 3 | Phóng to toàn màn hình | Ba thẻ trở lại ba cột; thanh đáy vẫn sát đáy cửa sổ |

Sau ca này: chọn lại `USD`.

### ST-F13-03 — Bảng chọn loại tiền

| | |
| --- | --- |
| Mục tiêu | Đổi loại tiền nhanh bằng chuột hoặc chỉ bằng bàn phím |
| Yêu cầu | F13 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, đang chọn `USD`, đang hiện giá, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút `USD` ở thanh đáy | Bảng mở ngay trên thanh, hiện đủ 21 mã từ `AUD` đến `ZAR`, không có thanh cuộn; `USD` được tô màu |
| 2 | Bấm ra ngoài bảng. Mở lại rồi bấm nút `USD`. Mở lại rồi bấm Esc | Cả ba lần bảng đều đóng; vẫn là `USD`, thanh tiến trình không chạy vì việc đóng |
| 3 | Mở bảng, bấm `JPY` | Bảng đóng, nút hiện `JPY`, thanh tiến trình chạy; trong 35 giây ba thẻ hiện giá theo `JPY` |
| 4 | Không dùng chuột: Tab tới nút loại tiền, Enter, dùng phím mũi tên tới `USD`, Enter | Luôn thấy rõ đang đứng ở nút nào, mã nào. Bảng đóng, ba thẻ hiện giá theo `USD` trong 35 giây |
| 5 | Kéo cửa sổ về nhỏ nhất, mở bảng | Vẫn thấy đủ 21 mã, không phải cuộn; bấm được `ZAR` |

Sau ca này: chọn lại `USD`.

### ST-F6-01 — Nhớ loại tiền đã chọn

| | |
| --- | --- |
| Mục tiêu | Mở lại app thì dùng loại tiền của lần trước |
| Yêu cầu | F6 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Chọn `GBP`, đợi giá hiện | Trên ba thẻ, dưới giá là `GBP` |
| 2 | Đóng app, rồi chạy lại `bitcoin_ticker.exe` | Nút loại tiền hiện `GBP` ngay từ đầu, không hiện `USD` lúc nào |
| 3 | Đợi tải xong | Ba thẻ hiện giá, dưới giá là `GBP` |

Sau ca này: chọn lại `USD`, để lần mở app sau (kể cả ST-F1-01 của lần chạy kế tiếp) bắt đầu bằng `USD`.

### ST-F15-01 — Log ghi lần mở app và lần tải giá

| | |
| --- | --- |
| Mục tiêu | Mở file log là biết app phiên bản nào, đã tải giá lúc nào và kết quả ra sao |
| Yêu cầu | F15 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang đóng, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở app, đợi giá hiện, ghi lại giờ trên thanh đáy | Ngoài nút bánh răng, màn hình không có thông báo nào về log |
| 2 | Giữ app mở. Dán `%LOCALAPPDATA%\bitcoin_ticker\logs` vào thanh địa chỉ của File Explorer, nhấn Enter | File mới nhất có tên là ngày giờ lúc mở app, dạng `2026-12-28_140532.log` |
| 3 | Mở file đó bằng Notepad | Mở được dù app đang chạy. Dòng đầu là `INFO`, ghi phiên bản app. Bên dưới có dòng `INFO` ghi lần tải thành công kèm loại tiền và số mili giây; giờ của dòng này lệch giờ trên thanh đáy không quá 1 giây |
| 4 | Trong Notepad, tìm (Ctrl+F) giá Bitcoin đang hiện trên thẻ, bỏ dấu phẩy và phần sau dấu chấm | Không tìm thấy |
| 5 | Đóng app, mở lại, đợi giá hiện, rồi xem lại thư mục `logs` | Có thêm một file mới mang giờ vừa mở; file ở thao tác 3 vẫn còn |

### ST-F15-02 — Log ghi lỗi gốc khi mất mạng

| | |
| --- | --- |
| Mục tiêu | Log có chi tiết kỹ thuật để tìm nguyên nhân, còn giao diện thì không |
| Yêu cầu | F15 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang hiện giá, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Ngắt mạng, bấm Refresh, đợi tối đa 35 giây | Hiện `No internet connection` hoặc `Request timed out` cùng nút `Retry`, không có chi tiết kỹ thuật nào khác |
| 2 | Mở file log mới nhất trong `%LOCALAPPDATA%\bitcoin_ticker\logs` bằng Notepad, xem các dòng cuối | Có dòng `ERROR` đúng lúc vừa lỗi, ghi loại tiền, số mili giây và tên lỗi gốc (có chữ `Exception`); các dòng ngay dưới là stack trace |
| 3 | Tìm (Ctrl+F) tên đăng nhập Windows của bạn trong file | Không tìm thấy |

Sau ca này: bật mạng lại.

### ST-F17-01 — Log ghi vị trí trong mã nguồn

| | |
| --- | --- |
| Mục tiêu | Đọc một dòng log là biết nó đến từ file, dòng và hàm nào |
| Yêu cầu | F17 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang đóng, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở app, đợi giá hiện, rồi mở file log mới nhất trong `%LOCALAPPDATA%\bitcoin_ticker\logs` bằng Notepad | Dòng đầu ghi phiên bản app, không có vị trí. Mọi dòng `INFO` bên dưới có vị trí ngay sau chữ `INFO`, dạng `[coin_rates_cubit.dart:<số> CoinRatesCubit.<tên hàm>]` |
| 2 | Xem các dòng `State changed to …` | Không dòng nào ghi hàm `onChange` |
| 3 | Đóng Notepad. Ngắt mạng, bấm Refresh trong app, đợi tối đa 35 giây tới khi hiện thông báo lỗi, rồi mở lại file log đó, xem các dòng cuối | Dòng `ERROR` cũng có vị trí ngay sau chữ `ERROR`; các dòng ngay dưới là stack trace |
| 4 | Tìm (Ctrl+F) `[0m` trong file | Không tìm thấy (file không chứa mã màu) |

Sau ca này: bật mạng lại.

### ST-F17-02 — Màu theo mức trên console

| | |
| --- | --- |
| Mục tiêu | Dev nhìn màu là biết mức của dòng log; bản release không in gì |
| Yêu cầu | F17 |
| Ưu tiên | Thấp |
| Điều kiện trước | App đang đóng, máy có mạng. Bản giải nén từ file zip: chỉ làm thao tác 1. Bản chạy từ mã nguồn: chỉ làm thao tác 2 tới 4, trong terminal nền tối |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bản từ file zip: mở PowerShell trong thư mục đã giải nén, chạy `.\bitcoin_ticker.exe`, đợi giá hiện | PowerShell không in dòng log nào |
| 2 | Bản chạy từ mã nguồn: chạy `fvm flutter run -d windows`, đợi giá hiện | Các dòng `INFO` xanh lá cả dòng, có vị trí như trong file log; chữ do Flutter in vẫn màu bình thường |
| 3 | Ngắt mạng, bấm Refresh, đợi tối đa 35 giây | Có dòng `ERROR` đỏ cả dòng, stack trace ngay dưới cũng đỏ |
| 4 | Không bấm gì, đợi tối đa 95 giây | Có dòng `WARNING` vàng (app tự làm mới bị lỗi), stack trace ngay dưới cũng vàng |

Sau ca này: bật mạng lại.

### ST-F16-01 — Mở và đóng bảng Settings

| | |
| --- | --- |
| Mục tiêu | Mở, đóng được bảng bằng chuột và bàn phím, không ảnh hưởng giá đang xem |
| Yêu cầu | F16 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở ở cỡ lúc mới mở (1280 × 720), đang hiện giá, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Ghi lại nhãn giờ trên thanh đáy, rồi bấm nút bánh răng ở góc trên bên phải | Bảng `Settings` hiện giữa cửa sổ, có phần `Theme` với ba ngăn `System`, `Light`, `Dark` ở trên năm mức `Debug`, `Info`, `Warning`, `Error`, `Off`; dưới đó là phiên bản app, tên file log, thư mục và dung lượng dạng `… MB of 50 MB` |
| 2 | Bấm `Open log folder` | File Explorer mở thư mục `logs`; trong đó có file mang tên ghi ở dòng `Log file` |
| 3 | Quay lại app, nhấn Esc | Bảng đóng. Mở, đóng bảng không làm thanh tiến trình chạy (app vẫn tự tải lại mỗi 60 giây) |
| 4 | Mở lại bảng, rồi bấm ra ngoài bảng, đúng vào nút Refresh | Bảng đóng, giá không tải lại |
| 5 | Không dùng chuột: nhấn Tab tới nút bánh răng, nhấn Enter, dùng Tab và phím mũi tên đi trong bảng, rồi nhấn Esc | Luôn thấy rõ đang đứng ở đâu, không đi ra khỏi bảng, giao diện và mức log không đổi khi chỉ di chuyển; Esc đóng bảng và về lại nút bánh răng |

### ST-F16-02 — Đổi mức log có hiệu lực ngay

| | |
| --- | --- |
| Mục tiêu | Bật được log chi tiết và tắt được log mà không cần mở lại app |
| Yêu cầu | F16 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, mức log là `Info`, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút bánh răng, chọn `Debug`, đóng bảng, bấm Refresh, đợi giá hiện | Ngăn `Debug` được tô nền và câu mô tả đổi theo. Giá tải như thường |
| 2 | Mở file log mới nhất trong `%LOCALAPPDATA%\bitcoin_ticker\logs` bằng Notepad, xem các dòng cuối | Có một dòng ghi mức đổi từ `Info` sang `Debug`, sau đó có các dòng `DEBUG`, trong đó một dòng có `api.coingecko.com` |
| 3 | Đóng Notepad. Trong app chọn `Off`, xem dòng `Log file`, đóng bảng, bấm Refresh, đợi giá hiện, rồi mở lại file log đó | Dòng `Log file` là `None`. Dòng cuối của file ghi mức đổi từ `Debug` sang `Off`; không có dòng nào của lần tải vừa rồi |

Sau ca này: chọn lại `Info`.

### ST-F16-03 — Nhớ mức log đã chọn

| | |
| --- | --- |
| Mục tiêu | Mở lại app thì dùng mức của lần trước |
| Yêu cầu | F16 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút bánh răng, chọn `Debug`, đóng app, chạy lại app, đợi giá hiện, rồi bấm nút bánh răng | Ngăn `Debug` được tô nền |
| 2 | Mở file log mới nhất trong `%LOCALAPPDATA%\bitcoin_ticker\logs` bằng Notepad | File của lần mở này có các dòng `DEBUG` ngay từ lúc khởi động |

Sau ca này: chọn lại `Info`.

### ST-F16-04 — Bảng Settings ở cửa sổ nhỏ nhất và khi không ghi được log

| | |
| --- | --- |
| Mục tiêu | Bảng dùng được ở cửa sổ nhỏ nhất, và nói rõ khi không ghi được log |
| Yêu cầu | F16 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang đóng, máy có mạng. Trong `%LOCALAPPDATA%\bitcoin_ticker`, thư mục `logs` (nếu có) đã được đổi tên thành `logs.bak` |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở PowerShell, chạy `New-Item -Force "$env:LOCALAPPDATA\bitcoin_ticker\logs" -ItemType File`, mở app, đợi giá hiện, rồi kéo cửa sổ về nhỏ nhất | Thấy trọn nút bánh răng, ba thẻ và thanh đáy, không có thanh cuộn, không phần nào che phần nào |
| 2 | Bấm nút bánh răng | Thấy trọn cả bảng, không cần cuộn. Có hình tam giác và câu `Cannot write to the log folder`; `Log file` là `None`, `Size` là `Unknown`; nút `Open log folder` mờ, bấm không có gì xảy ra |

Sau ca này: đóng app, xoá file `logs`, đổi `logs.bak` (nếu có) về tên `logs`.

### ST-F16-05 — Mức log của console chỉ dành cho dev

| | |
| --- | --- |
| Mục tiêu | Người dùng bản release không thấy bảng của dev; dev chỉnh được mức log của console |
| Yêu cầu | F16 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, không bảng nào đang mở, máy có mạng. Bản giải nén từ file zip: chỉ làm thao tác 1. Bản chạy bằng `fvm flutter run -d windows`: chỉ làm thao tác 2 tới 4, để terminal cạnh app |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bản từ file zip: nhấn `Ctrl + Shift + L` | Không có gì hiện ra |
| 2 | Bản chạy từ mã nguồn: nhấn `Ctrl + Shift + L` hai lần | Lần đầu bảng `Console log level` hiện ra với năm mức và phần ngoài bảng tối đi; lần sau bảng ẩn đi và mọi thứ sáng lại |
| 3 | Nhấn `Ctrl + Shift + L`, chọn `Debug`, nhấn lại để ẩn, bấm Refresh | Terminal in thêm các dòng `DEBUG` màu xám, trong đó một dòng có `api.coingecko.com` |
| 4 | Bấm nút bánh răng, xem mức log | Mức log của file không đổi theo |

Sau ca này: nhấn `Ctrl + Shift + L`, chọn lại `Info`.

### ST-F18-01 — Nền tối đi khi mở bảng Settings

| | |
| --- | --- |
| Mục tiêu | Mở bảng thì mắt chỉ còn để ý tới bảng, đóng bảng thì giá sáng lại ngay |
| Yêu cầu | F18 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở ở cỡ lúc mới mở (1280 × 720), đang chọn `Dark` ở phần `Theme` của bảng `Settings`, đang hiện giá, mức log là `Info`, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút bánh răng, nhìn phần ngoài bảng | Ba thẻ, nút bánh răng và thanh đáy đều tối đi ngay, không mờ dần; giá chuyển từ trắng sang xám nhưng vẫn đọc được. Thanh tiêu đề Windows không đổi. Bảng không bị tối |
| 2 | Kéo cửa sổ về nhỏ nhất, rồi phóng to toàn màn hình | Ở cả hai cỡ, phần ngoài bảng tối đều tới sát mép cửa sổ, không có dải sáng |
| 3 | Nhấn Esc | Bảng mất, mọi thứ sáng lại ngay như trước khi mở |
| 4 | Bấm nút loại tiền ở thanh đáy, nhìn các thẻ, rồi nhấn Esc | Bảng chọn loại tiền mở ra, các thẻ và thanh đáy không tối đi |

### ST-F18-02 — Câu mô tả có màu theo mức log

| | |
| --- | --- |
| Mục tiêu | Đổi mức log thì thấy ngay câu mô tả đổi màu, không lẫn với thông tin phiên bản ở dưới |
| Yêu cầu | F18 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở ở cỡ lúc mới mở (1280 × 720), đang chọn `Dark` ở phần `Theme` của bảng `Settings`, đang hiện giá, mức log là `Info`, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút bánh răng, nhìn câu ngay dưới năm mức log | Cả câu màu xanh lá. Số phiên bản và thông tin file log ở dưới vẫn trắng, các nhãn vẫn xám nhạt |
| 2 | Bấm lần lượt `Warning`, `Error`, `Off`, `Debug` | Câu đổi màu ngay khi bấm: cam, đỏ, xám nhạt, xám nhạt. Chữ đỏ đọc rõ. Ngăn đang chọn luôn có nền tím |
| 3 | Bấm lại `Info`, nhấn Esc, rồi mở lại bảng | Câu lại màu xanh lá, kể cả sau khi mở lại |

### ST-F14-04 — Bản Sáng đọc được ở mọi trạng thái

| | |
| --- | --- |
| Mục tiêu | Bản Sáng dễ đọc như bản Tối, kể cả lúc lỗi và ở cửa sổ nhỏ nhất |
| Yêu cầu | F14 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở, đang chọn `Light` và `RUB`, đang hiện giá, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Kéo cửa sổ về nhỏ nhất, nhìn toàn bộ | Thấy trọn nút bánh răng, ba thẻ và thanh đáy, không có thanh cuộn, không phần nào che phần nào; đọc rõ mọi chữ |
| 2 | Bấm nút `RUB` | Bảng hiện đủ 21 mã, đọc rõ từng mã; `RUB` được tô màu. Nhấn Esc thì bảng đóng |
| 3 | Ngắt mạng, bấm Refresh, đợi tối đa 35 giây | Hiện `No internet connection` hoặc `Request timed out` cùng nút `Retry`, đọc rõ; nhãn giờ đổi màu và có hình tam giác. Vẫn thấy trọn nút bánh răng, ba giá và thanh đáy |
| 4 | Bấm nút bánh răng ngay khi thông báo lỗi còn hiện | Thấy trọn bảng `Settings`, đọc rõ mọi chữ |
| 5 | Bấm `Dark`, đóng bảng | Giao diện chuyển sang tối; thông báo lỗi và nhãn giờ vẫn còn, không đổi chữ |

Nếu thông báo biến mất trước thao tác 5 vì app tự làm mới: chọn lại `Light` và làm lại thao tác 3. Sau ca này: bật mạng lại, chọn lại `USD`.

### ST-F15-03 — Chỉ giữ log của 5 ngày

| | |
| --- | --- |
| Mục tiêu | Log cũ tự bị xoá, file khác thì không |
| Yêu cầu | F15 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang đóng. Trong `%LOCALAPPDATA%\bitcoin_ticker`, thư mục `logs` (nếu có) đã được đổi tên thành `logs.bak` |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở PowerShell, chạy `foreach ($d in 1..6) { New-Item -Force "$env:LOCALAPPDATA\bitcoin_ticker\logs\2026-01-0${d}_080000.log", "$env:LOCALAPPDATA\bitcoin_ticker\logs\2026-01-0${d}_090000.log" }`, rồi chạy `New-Item "$env:LOCALAPPDATA\bitcoin_ticker\logs\note.txt"` | Thư mục `logs` có 12 file log, mỗi ngày từ `2026-01-01` tới `2026-01-06` hai file, và file `note.txt` |
| 2 | Mở app, đợi giá hiện, rồi xem lại thư mục `logs` | Còn đúng 9 file log: 8 file của các ngày `2026-01-03` tới `2026-01-06` và một file của hôm nay. `note.txt` vẫn còn |

Sau ca này: đóng app, xoá thư mục `logs`, đổi `logs.bak` (nếu có) về tên `logs`.

### ST-F15-04 — Không ghi được log thì app vẫn chạy

| | |
| --- | --- |
| Mục tiêu | Lỗi của phần ghi log không ảnh hưởng tới việc xem giá |
| Yêu cầu | F15 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang đóng, máy có mạng. Trong `%LOCALAPPDATA%\bitcoin_ticker`, thư mục `logs` (nếu có) đã được đổi tên thành `logs.bak` |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở PowerShell, chạy `New-Item -Force "$env:LOCALAPPDATA\bitcoin_ticker\logs" -ItemType File` | Có một file (không phải thư mục) tên `logs`, nên app không tạo được thư mục log |
| 2 | Mở app, đợi tối đa 35 giây | Ba thẻ hiện giá, không có thông báo lỗi nào |
| 3 | Chọn `EUR`, đợi giá hiện, rồi bấm Refresh | Cả hai lần đều tải được giá, dưới giá là `EUR`; không có thông báo lỗi nào |

Sau ca này: chọn lại `USD`, đóng app, xoá file `logs`, đổi `logs.bak` (nếu có) về tên `logs`.

### ST-NF-02 — Đóng app

| | |
| --- | --- |
| Mục tiêu | App thoát sạch, không để lại tiến trình |
| Yêu cầu | REQUIREMENTS mục 1 |
| Ưu tiên | Trung bình |
| Điều kiện trước | App đang mở |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút X của cửa sổ | Cửa sổ đóng ngay |
| 2 | Mở Task Manager, tab Details, tìm `bitcoin_ticker.exe` | Không còn tiến trình nào tên đó |

## 7. Các ca chờ tính năng

Các ca của F14, viết cùng lúc với yêu cầu. Mục làm xong tính năng thì chuyển ca sang `Áp dụng` và dời lên mục 6.

### ST-F14-01 — Đổi giao diện bằng công tắc

| | |
| --- | --- |
| Mục tiêu | Đổi được giao diện trong bảng `Settings`, không ảnh hưởng giá đang xem |
| Yêu cầu | F14 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở ở cỡ lúc mới mở (1280 × 720), đang hiện giá, máy có mạng |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút bánh răng, bấm `Dark` ở phần `Theme` | Bảng vẫn mở, ngăn `Dark` được tô nền. Nền cửa sổ gần đen, thẻ xám đen, chữ trắng. Thanh tiêu đề Windows chuyển sang tối trong vòng 1 giây |
| 2 | Ghi lại nhãn giờ trên thanh đáy, rồi bấm `Light` ngay | Ngăn `Light` được tô nền. Nền cửa sổ màu kem, thẻ đậm hơn nền một chút, chữ gần đen; Bitcoin tím, Ethereum hồng, Litecoin xanh. Thanh tiêu đề chuyển sang sáng trong vòng 1 giây |
| 3 | Đóng bảng, nhìn thanh đáy và ba giá ngay | Giá và nhãn giờ như vừa ghi; thanh tiến trình không chạy vì việc đổi giao diện (app vẫn tự tải lại mỗi 60 giây) |
| 4 | Không dùng chuột: nhấn Tab tới nút bánh răng, nhấn Enter, nhấn Tab tới phần `Theme`, dùng phím mũi tên tới `Dark`, nhấn Enter | Luôn thấy rõ đang đứng ở ngăn nào. Giao diện chỉ đổi sang tối khi nhấn Enter |

### ST-F14-02 — Nhớ giao diện đã chọn

| | |
| --- | --- |
| Mục tiêu | Mở lại app thì dùng giao diện của lần trước |
| Yêu cầu | F14 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở. Windows đang ở chế độ sáng (Settings > Personalization > Colors > Choose your mode: `Light`) |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm nút bánh răng, chọn `Dark`, đóng app, chạy lại app, rồi bấm nút bánh răng | Cửa sổ và thanh tiêu đề tối ngay từ lúc hiện ra, không nháy sang màu kem lúc nào; trong bảng, ngăn `Dark` được tô nền |
| 2 | Đổi Windows sang chế độ tối, chọn `Light` trong app, đóng app, chạy lại, rồi bấm nút bánh răng | Cửa sổ và thanh tiêu đề sáng ngay từ lúc hiện ra, không nháy sang tối; ngăn `Light` được tô nền |
| 3 | Đóng app. Trong `%LOCALAPPDATA%\bitcoin_ticker`, đổi tên `local_store.json` thành `local_store.bak`. Chạy lại app, bấm nút bánh răng | Ngăn `System` được tô nền; app và thanh tiêu đề tối, theo Windows |

Sau ca này: đóng app, xoá `local_store.json` mới sinh ra và đổi `local_store.bak` về tên cũ; đưa Windows về chế độ ban đầu.

### ST-F14-03 — Theo chế độ của Windows

| | |
| --- | --- |
| Mục tiêu | Chọn `System` thì app đổi cùng Windows |
| Yêu cầu | F14 |
| Ưu tiên | Cao |
| Điều kiện trước | App đang mở, bảng `Settings` đang mở, đang chọn `System`. Windows đang ở chế độ sáng. Cửa sổ Settings > Personalization > Colors mở cạnh app |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Trong Settings của Windows, đổi Choose your mode sang `Dark` | Trong vòng 1 giây, app và thanh tiêu đề của app cùng chuyển sang tối; ngăn `System` vẫn được tô nền |
| 2 | Đổi Choose your mode về `Light` | Trong vòng 1 giây, app và thanh tiêu đề cùng chuyển sang sáng |
| 3 | Trong app chọn `Light`, rồi đổi Windows sang `Dark`, đợi 5 giây | App và thanh tiêu đề của app vẫn sáng |

Sau ca này: chọn lại `System` và đưa Windows về chế độ ban đầu.

### ST-F14-05 — Hiệu ứng chuyển màu

| | |
| --- | --- |
| Mục tiêu | Màu chuyển êm, và tắt được bằng thiết lập của Windows |
| Yêu cầu | F14 |
| Ưu tiên | Thấp |
| Điều kiện trước | App đang mở, bảng `Settings` đang mở, đang chọn `Light`. Windows đang bật Settings > Accessibility > Visual effects > Animation effects |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Bấm `Dark`, rồi `Light`, vài lần | Mỗi lần, màu chuyển dần rất nhanh (0,2 giây), không chớp trắng hay đen, chữ và thẻ không nhảy chỗ |
| 2 | Tắt Animation effects trong Windows, quay lại app, bấm `Dark` | Màu đổi ngay lập tức, không chuyển dần |

Sau ca này: bật lại Animation effects.
