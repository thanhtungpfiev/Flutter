# B41 — F13: Màu Dracula và thẻ giá mới

Yêu cầu: F13 (đổi cách hiện F1; giữ F2–F12) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: không — đối chiếu WORKFLOW mục 3.2: không thêm hay nâng package, không thêm thư mục con trong một lớp, không sửa `lib/core/`; state, DI, cách xử lý lỗi, dữ liệu lưu giữ nguyên, không có loại hạ tầng mới

## Quyết định đáng chú ý

- Chỉ nói B41. Người dùng thấy: nền tối Dracula, ba thẻ mới có tên coin, mã, giá và loại tiền tách riêng, ba cột hoặc ba hàng tuỳ cửa sổ. Thanh tiêu đề, danh sách loại tiền và thông báo lỗi ở nguyên chỗ, chỉ đổi màu.
- Nhãn giờ khi giá cũ đổi từ vàng hổ phách sang cam nhạt `#FFB86C` ngay ở B41, nên tài liệu ghi "vàng hổ phách" cũng sửa ở mục này, không đợi B42.
- Ô chú thích `Refresh` khi rê chuột mặc định là nền trắng chữ đen, trái tiêu chí "Màu" mà phần Giao diện chưa nói tới. Dùng lại cặp màu của SnackBar: nền `#44475A`, chữ `#F8F8F2`, 8,59:1.
- Mọi mã màu nằm trong một file ở `presentation/widgets/`. Đã loại: `lib/core/theme/` (app chỉ có một feature, CONVENTIONS mục 1); viết mã màu ngay chỗ dùng (B42 và B43 dùng lại gần hết bảng).
- Không thêm package; không đổi cách tải, lưu giá hay cửa sổ tối thiểu. Số đo trong "Giao diện" đã kiểm lại bằng bản thử với font thật, ở cả hai phía của mọi ngưỡng: khớp.

## Giao diện

Phần này quyết cho cả F13. Nhãn **[B41]**, **[B42]**, **[B43]** ghi mục nào cài đặt; B42 và B43 dùng lại, không quyết lại. Đơn vị px logic. `S(x)` là `x` nhân cỡ chữ Windows (`TextScaler.scale`), `W` là bề rộng vùng nội dung.

### Bố cục

**Ba cỡ [B41]**

| Cỡ | Điều kiện | Ở 100% | Thẻ |
| --- | --- | --- | --- |
| Rộng | `W ≥ 212 + S(948)` | từ 1160 | ba cột |
| Vừa | còn lại | 540–1159 | ba hàng |
| Nhỏ | `W < 230 + S(310)` | dưới 540 | ba hàng |

Số đo, Segoe UI thật, engine Windows và widget test ra cùng một số: `99,999,999.99` ở 50 px, đậm 600, giãn chữ −1 rộng 302,2; ở `W` = 1160 mỗi cột có 302,7. `1,406,250,000` (BTC theo `IDR`) rộng 294,3. Cỡ mở app có vùng nội dung khoảng 1264 × 681: ba cột ở cỡ chữ 100%, ba hàng từ 125% (ngưỡng thành 1397).

**Thẻ [B41]**: nền đặc, cắt nội dung theo bo góc, chia đều chỗ có sẵn.

| | Rộng | Vừa | Nhỏ |
| --- | --- | --- | --- |
| Lề màn hình; khe giữa thẻ | 20; 16 | 12; 8 | 12; 8 |
| Bo góc; đệm trong | 28; ngang 30, trên 32 | 22; ngang 18, dọc ít nhất 8 | như Vừa |
| Tên coin / mã (đậm 600) | 24 / 16 | 17 / 13 | 17 / 13 |
| Giá (đậm 600, khoảng dòng 1,1) | **50**, giãn chữ −1 | **36** | **26** |
| Mã loại tiền (thường) | 18 | 13 | 13 |
| Hình ký hiệu `₿` `Ξ` `Ł` (đậm 700, không theo cỡ chữ Windows) | 0,785 × `V`, tối đa 320; mờ 50% | 0,785 × `V`, tối đa 160; mờ 25% | như Vừa |

```
Rộng                                  Vừa và Nhỏ
+------------+ +------------+ +---+   +--------------------------------+
| Bitcoin BTC| | Ethereum   | |   |   | Bitcoin    ₿     46,942.50     |
| 46,942.50  | | 2,481.36   | |   |   | BTC                    USD     |
| USD        | | USD        | |   |   +--------------------------------+
|     ₿      | |     Ξ      | |   |   | Ethereum   Ξ      2,481.36     |
|            | |            | |   |   | ETH                    USD     |
+------------+ +------------+ +---+   +--------------------------------+
```

- Rộng: tên trái, mã phải, cùng đường chân chữ; cách 28 tới giá; cách 4 tới loại tiền. Hình ký hiệu **không bao giờ nằm sau chữ** (trên hình mờ 50% chữ chỉ còn 2,3–5,3:1).
- Vừa và Nhỏ: tên trên mã, sát trái; giá trên loại tiền, sát phải; hai khối canh giữa theo chiều dọc, khe trong khối 2.
- **Hình ký hiệu**: nét của cả ba hình nằm trọn trong thẻ ở mọi cỡ cửa sổ; quy tắc ngay dưới.
- Giá luôn một dòng. Dài hơn chỗ có sẵn thì thu nhỏ cho vừa, không cắt, không xuống dòng; ở 100% chuỗi dài nhất không bị thu.

**Hình ký hiệu [B41, B42]** (sửa ngày 2026-12-26). Cả ba thẻ dùng một cỡ chữ và một đường chân chữ. "Khung nét" là phần từ đỉnh tới đáy nét của `₿`, hình cao nhất; `Ξ` và `Ł` nằm gọn bên trong. Nét thật, Segoe UI đậm 700, khoảng dòng 1, tính theo cỡ chữ, gốc là góc trên trái hộp chữ (dưới theme của app và trong CSS):

| | Trái – phải | Trên – dưới | Rộng × cao |
| --- | --- | --- | --- |
| `₿` | 0,061 – 0,547 | 0,125 – **1,016** (lòi khỏi đáy hộp) | 0,49 × 0,89 |
| `Ξ` | 0,029 – 0,524 | 0,214 – 0,914 | 0,50 × 0,70 |
| `Ł` | 0,001 – 0,497 | 0,214 – 0,914 | 0,50 × 0,70 |

`V` là chiều cao dành cho hình; khung nét chiếm 70% `V`:

| | `V` | Dọc | Ngang (tâm hộp chữ) |
| --- | --- | --- | --- |
| Rộng | từ đáy dòng loại tiền tới đáy thẻ; từ B42 tới mép trên thanh đáy (cách đáy thẻ 88) | đáy khung nét cách đáy `V` 24, hoặc 15% `V` nếu nhỏ hơn; phần dư nằm phía trên, ít nhất 15% `V` | giữa thẻ |
| Vừa, Nhỏ | chiều cao thẻ | khung nét canh giữa thẻ | giữa thẻ, lệch trái 46: vào giữa khoảng trống giữa tên và giá |
| Xếp dọc | chiều cao thẻ | như Vừa | giữa thẻ |

Đo trên ảnh chụp bản thử, vùng nội dung ở cỡ chữ 100%:

| Cửa sổ | Mục | Cỡ chữ | Khung nét cao | Cách dòng loại tiền | Cách đáy thẻ / thanh đáy |
| --- | --- | --- | --- | --- | --- |
| 1160 × 470 | B41 | 35 | 32 | 7 | 7 |
| 1264 × 681 (mở app) | B41 | 201 | 179 | 53 | 24 |
| 1920 × 1010 | B41 | 320 | 285 | 276 | 24 |
| 1160 × 470 | B42 | 131 | 117 | 26 | 24 |
| 1264 × 681 | B42 | 297 | 264 | 90 | 24 |
| 1920 × 1010 | B42 | 320 | 285 | 398 | 24 |
| 350 × 470, thẻ cao 76 | B41 | 60 | 53 | không đè chữ nào | 11 |
| 350 × 470, thẻ cao 119 | B42 | 94 | 84 | không đè chữ nào | 18 |

- Rộng, `V` dưới 35 thì không vẽ hình: dưới mức đó nó chỉ còn là một chấm. Không gặp ở cỡ chữ 100%; ở B41 bắt đầu gặp từ 125% khi cửa sổ thấp hơn khoảng 490.
- Vừa và Nhỏ: ở 350 × 470 và 540 × 470, 100%, hình không đè chữ nào kể cả giá dài nhất. Thẻ cao hơn hoặc chữ lớn hơn thì hình có thể nằm sau **tên coin và giá**, xếp dọc cũng vậy; không bao giờ nằm sau mã coin (chỉ còn 3,71:1) và mã loại tiền.

**Trạng thái trung gian [B41]**: `AppBar` 60, dải dropdown 150 và SnackBar giữ chỗ, cỡ và cách hoạt động cũ. Thẻ chia đều phần giữa; lề trên dưới 20 (Rộng) hoặc 8. Ở cửa sổ cao 470 mỗi thẻ cao 76, không cuộn; chữ và đệm cần 64 ở cỡ Nhỏ, 75 ở cỡ Vừa, nên đừng tăng đệm dọc hay cỡ chữ của cỡ Vừa.

**Thanh đáy [B42]**: cách đáy 44 (Rộng) hoặc 12; cao 64, bo góc 32, đệm 8. Vừa và Rộng: canh giữa, rộng theo nội dung. Nhỏ: rộng hết trừ lề 12.

```
350 × 470, đang lỗi [B42]              350 × 470, bảng mở [B43]
+----------------------------------+   +----------------------------------+
| Bitcoin          99,999,999.99   |   | Bitcoin          99,999,999.99   |
| Ethereum          1,234,567.89   |   | +------------------------------+ |
| Litecoin             45,678.90   |   | | AUD   BRL   CAD   CNY   EUR  | |
| (* Too many requests,... [Retry])|   | | ...        (RUB)             | |
| ([RUB ^] /!\ Prices from..  (R)) |   | | ZAR                          | |
+----------------------------------+   | +------------------------------+ |
                                       | ([RUB v] (o) Prices from..  (R)) |
                                       +----------------------------------+
```

- Nút loại tiền: viên thuốc cao 48, mã 17 đậm 700 (Nhỏ: 15) và mũi tên 18 chỉ lên, chỉ xuống khi bảng mở. Refresh: tròn 48, hình 22.
- Nhãn giờ: 15, một dòng ở Vừa và Rộng; 12, hai dòng ở Nhỏ (tách như F12). Trước nhãn là hình 16: đồng hồ (`Icons.schedule`) lúc bình thường, tam giác (`Icons.warning_amber_rounded`) lúc cảnh báo.
- Tiến trình: vạch cao 3 ở mép dưới, trong bo góc của thanh, không có rãnh, không đổi chiều cao thanh.
- Rộng: thẻ kéo dài tới cách đáy cửa sổ 20 và chui dưới thanh; chữ trên thẻ không bao giờ bị che. Hình ký hiệu đứng trọn trên thanh, cách 24, nên bình thường sau thanh chỉ có nền thẻ và khe giữa hai thẻ, kính gần như một màu (giữa thanh `#222430`); thông báo lỗi và bảng chọn vẫn nằm đè lên hình `Ξ` nên vẫn có màu. Người dùng chọn để vậy, xem Người dùng quyết. Vừa và Nhỏ: thẻ dừng trên thanh 8.
- Không đủ chỗ cho chữ thì cuộn. Khi cuộn, ở mọi cỡ, phần dưới chừa đủ cho thanh đáy và thông báo nếu có: cuộn tới cuối không thẻ nào bị che.

**Thông báo lỗi [B42]**: trên thanh đáy 12 (Rộng) hoặc 8; cao ít nhất 56, bo góc 28; chấm 10, câu lỗi 16 (Nhỏ: 14, được xuống dòng), `Retry` đậm 700 cao 44. Bề rộng theo cùng quy tắc thanh đáy. Ở Vừa và Nhỏ, thẻ **thấp lại** để nhường chỗ, ẩn thì cao trở lại: ở 350 × 470 từ 119 xuống 98, không cuộn.

**Bảng chọn [B43]**: cùng chỗ với thông báo lỗi, canh giữa, bo góc 28, đệm 12, khe 4; chữ 15 đậm 600; ô bo góc 16.

| | Lưới | Ô | Cả bảng |
| --- | --- | --- | --- |
| Vừa, Rộng | 7 cột × 3 hàng | 68 × 48 | 524 × 176 |
| Nhỏ | 5 cột × 5 hàng (`ZAR` một mình) | cao 44, rộng chia đều (57,2 ở 350) | cao 260; rộng hết trừ lề 12, tối đa 524 |

Bảng được che thẻ, không che thanh đáy.

### Trạng thái

| Trạng thái | Thấy gì | Bấm được gì |
| --- | --- | --- |
| Có giá mới | Giá; nhãn màu bình thường, hình đồng hồ | Tất cả |
| Đang tải, có giá | Giá giữ nguyên; tiến trình chạy; nút loại tiền và Refresh mờ, vẫn hiện mã đang tải; màu và hình của nhãn giữ như trước khi tải | Không nút nào |
| Đang tải hoặc lỗi, chưa có giá | `?` đúng chỗ và cỡ của giá, dưới là mã loại tiền; không có nhãn; thanh đáy ngắn lại ở Vừa và Rộng, vẫn rộng hết ở Nhỏ | Đang tải: không; lỗi: tất cả |
| Giá từ bản lưu | Giá; nhãn cảnh báo, tam giác | Theo việc có đang tải không |
| Lỗi do người dùng chủ động | Như trên, thêm thông báo lỗi | `Retry`, Refresh, loại tiền |
| Tự làm mới lỗi | Chỉ nhãn đổi màu và hình | Tất cả |
| Bảng chọn mở | Mã đang dùng nền tím; thông báo lỗi nếu có bị bảng thay chỗ, đóng bảng mà không chọn thì hiện lại; chiều cao thẻ không đổi theo | 21 mã; bấm ra ngoài (kể cả lên Refresh) chỉ đóng bảng |
| Bảng đang mở mà app tự làm mới (sau 60 giây) | Bảng ở lại, các mã mờ | Chỉ đóng; tải xong thì chọn lại được |

Ở B41, "thanh đáy" là `AppBar` và dropdown, "thông báo lỗi" là SnackBar; nhãn cảnh báo chỉ đổi màu, hình thêm ở B42. Không thêm hiệu ứng chuyển động; đổi cỡ cửa sổ thì đổi bố cục ngay.

### Chữ

- [B41] Trên thẻ: `Bitcoin`, `Ethereum`, `Litecoin`; `BTC`, `ETH`, `LTC`; số như F1 không kèm mã; mã loại tiền; `?`. Trình đọc màn hình đọc mỗi thẻ một lượt: `Bitcoin, BTC, 46,942.50, USD`.
- [B42] Nhãn cho trình đọc màn hình: nút loại tiền `Currency USD`; hình tam giác `Not the latest prices`; hình đồng hồ và chấm đỏ bỏ qua. Refresh giữ tooltip `Refresh`. Bỏ dòng `Coin Ticker`. Thông báo lỗi được đọc ngay khi hiện.
- Không đổi: câu lỗi, `Retry`, câu chữ của nhãn giờ.

### Màu

**[B41]** Nền màn hình `#191A21`. Bảng đầy đủ của thẻ, `AppBar`, dropdown, SnackBar nằm ở [UI_GUIDELINES.md](../UI_GUIDELINES.md) mục Màu; trên thẻ, thấp nhất là mã `BTC` trên nền thẻ, 5,90:1. Trên hình ký hiệu mờ 25%, tên coin và giá còn ít nhất 6,85:1 (trên hình của LTC). `AppBar` giữ `#21222C` cả khi nội dung cuộn bên dưới.

**[B42, B43]** Một công thức kính cho cả ba phần: làm mờ phía sau sigma 22, tăng độ đậm màu 1,7 lần, phủ `#21222C` 78%, viền 1 px `#F8F8F2` 20%, bóng `#0F0F14` 45% lệch xuống 18, nhoè 40. Trường hợp xấu nhất là `#F8F8F2` nguyên chất ở phía sau (chữ giá, sáng hơn mọi màu coin): nền thành `#505158`. Cột cuối là khi đứng trên hình ký hiệu mờ 50% của thẻ Rộng, nay chỉ gặp ở thông báo lỗi và bảng chọn; tính lại ngày 2026-12-26, không đổi vì màu và độ mờ giữ nguyên. Ba hàng mờ 25% nên cao hơn (từ 12,7:1).

| Chữ trên kính | Màu | Xấu nhất | Trên hình ký hiệu |
| --- | --- | --- | --- |
| Nhãn giờ, câu lỗi, mã trong bảng | `#F8F8F2` | 7,41:1 | từ 11,0:1 |
| Nhãn giờ cảnh báo | `#FFB86C` | 4,64:1 | từ 6,91:1 |
| `Retry`, nền nút `#F8F8F2` 8% | `#8BE9FD` | 4,67:1 | — |
| `Retry` khi rê chuột, nền 12% | `#F8F8F2` | 5,45:1 | — |
| Nút loại tiền và mã đang dùng, nền đặc `#BD93F9` | `#21222C` | 6,55:1 | như cột trước |

Hình Refresh `#F8F8F2` trên nền nút 8%; tiến trình `#50FA7B`; chấm lỗi `#FF5555` (trang trí, câu lỗi đã đủ nghĩa); nút bị khoá mờ 45%. Đừng hạ lớp phủ dưới 78%: ở 76% nhãn cảnh báo còn 4,34:1.

### Bàn phím

- [B41] Không đổi; thẻ không nhận focus.
- [B42] Tab: `Retry` (nếu có) → nút loại tiền → Refresh. Enter hoặc Space để bấm. Focus là vòng `#8BE9FD` 2 px cách nút 2 px. Thông báo lỗi hiện ra không cướp focus.
- [B42] Nút bị khoá vì đang tải mà đang giữ focus thì tải xong focus trở về nút đó, trừ khi người dùng đã chuyển đi chỗ khác. Mặc định Flutter bỏ mất focus (đã thử), tức là mỗi 60 giây một lần. Bấm `Retry` thì focus về Refresh khi tải xong.
- [B43] Mở bảng: focus ở mã đang dùng. Trái/phải đi theo thứ tự danh sách, sang hàng kế ở cuối hàng; lên/xuống theo cột, xuống hàng cuối thiếu ô thì tới `ZAR`; dừng ở `AUD` và `ZAR`, không quay vòng. Tab không ra khỏi bảng. Enter hoặc Space chọn; chọn lại mã đang dùng vẫn tải lại như dropdown hiện nay. Đóng bằng cách nào thì focus cũng về nút loại tiền.
- [B43] Vòng focus trên ô nằm sát mép ô; ô đang dùng thì phần tím lùi vào 4 px, để vòng cyan không dính nền tím (chỉ 1,74:1).

### Cỡ chữ lớn

Bản thử chạy ở 100–225%, rộng 350–2560, cao 470–1000, có và không có lỗi: không tràn, giá luôn trong thẻ, cuộn tới cuối thì thanh đáy và thông báo không che thẻ nào.

- [B41] `W < 72 + S(238)` (ở 350 px là từ khoảng 117%): thẻ xếp dọc, tên trái và mã phải ở dòng đầu, rồi giá, rồi loại tiền, đều sát trái. Giá đọc trọn; ở 350 px, 225%, chuỗi dài nhất thu còn khoảng 46 px. Màn hình cuộn. Dải dropdown và nhãn trên `AppBar` như hiện nay.
- [B42] Cùng điều kiện đó: thanh đáy thành hai tầng, nhãn giờ trên, hai nút dưới (cao 144 ở 225%). Nhãn giờ và câu lỗi đọc trọn, được xuống dòng.
- [B43] Bảng giữ kích thước, 21 mã luôn thấy đủ; chữ lớn theo Windows tới khi đầy ô rồi dừng (ô 57,2 chứa mã rộng nhất, `MXN`, tới khoảng 160%).

### Ràng buộc cho `designer`

- Không cần package hay state mới. [B42] Phần chừa dưới của vùng cuộn theo chiều cao thật của thanh đáy và thông báo, vì cả hai đổi theo cỡ chữ. [B42] Giữ focus qua lúc khoá phải tự làm.
- Test đo chữ phải nạp thêm `seguisb.ttf` (đậm 600) và `segoeuib.ttf` (đậm 700) vào cùng họ `Segoe UI`; chỉ có `segoeui.ttf` thì chuỗi giá hẹp hơn thật 13 px và test ngưỡng xanh giả.

### Người dùng quyết

**2026-12-26, thanh đáy ở cỡ Nhỏ khi chưa có giá**: luôn rộng hết, hai nút ở hai đầu, để nút không nhảy chỗ khi giá hiện ra. Đã loại: co lại và canh giữa.

**2026-12-26, hình ký hiệu**: xem app thật ở cửa sổ phóng to, người dùng thấy hình bị cụt ở đáy thẻ, trông như lỗi, và chọn "hiện trọn cả ba hình, nhỏ lại, nằm gọn trong thẻ". Đã loại: cắt có chủ ý ở góc phải dưới; giữ như cũ (cỡ 460, thò 96 dưới đáy). Cỡ và vị trí do `ui-designer` quyết; ba hàng làm theo cho nhất quán.

Hình đã trọn thì thanh đáy ở cỡ Rộng không còn mảng màu nào phía sau: người dùng chọn để vậy, không thêm trang trí, 2026-12-26. Đã loại: mỗi thẻ có vệt màu coin mờ dần ở chân thẻ, cao 144, từ 0% tới 30%.

**2026-12-25**: người dùng chọn hướng A trong ba mockup. Chỗ khác mockup, đều do REQUIREMENTS hoặc số đo:

- lớp phủ của thanh đáy 78% thay vì 62% (62%: nhãn cảnh báo chỉ 2,77:1);
- thẻ thấp lại khi có lỗi ở ba hàng; mockup không vẽ, giữ nguyên thì thông báo che giá Litecoin;
- giá 36 ở cỡ Vừa; mockup không vẽ, dùng 26 cho cả dải 540–1159 thì chữ quá nhỏ so với thẻ;
- hình tam giác khi cảnh báo; mockup chỉ đổi màu.

Đã loại: luôn chừa sẵn chỗ cho thông báo lỗi (thẻ nhỏ đi vĩnh viễn vì một trạng thái hiếm); thông báo đè lên thẻ (trái F13); giá 50 ở cỡ Vừa (ở cửa sổ cao 470 phải cuộn).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| presentation | `widgets/dracula_colors.dart` | thêm | Nơi duy nhất có mã màu |
| presentation | `widgets/crypto_card.dart` | viết lại | Thẻ mới, bốn kiểu bố cục; bảng `_coins`: tên, ký hiệu, màu của từng coin; cỡ chữ và khoảng cách trong thẻ |
| presentation | `pages/price_screen.dart` | sửa | `_cardLayout` giữ ba ngưỡng; thân màn hình ba cột / ba hàng; `_priceOf` trả `?` hoặc số, không kèm mã; `Colors.amber` thành `DraculaColors.orange`; màu dải dropdown |
| presentation | `formatters/price_formatter.dart` | sửa | `formatPrice` không nối mã loại tiền nữa |
| app | `main.dart` | sửa | `_draculaTheme()` thay `ThemeData.dark().copyWith(...)` |
| domain, data, cubit, state, DI, `core/`, `windows/` | — | không đổi | |

```dart
abstract final class DraculaColors { // static const Color; no other file holds a colour code
  background, backgroundDark, backgroundDarker, currentLine, foreground; // 282A36, 21222C, 191A21, 44475A, F8F8F2
  purple, pink, cyan, green, orange, red; // BD93F9, FF79C6, 8BE9FD, 50FA7B, FFB86C, FF5555
  mutedForeground; // CECFCC: foreground at 80% on background
}
enum CryptoCardLayout { wide, medium, small, stacked } // Rộng, Vừa, Nhỏ, xếp dọc
const CryptoCard({super.key, required String cryptoCurrency, required String price, required String currency,
    required CryptoCardLayout layout}); // 'BTC', '46,942.50' or '?', 'USD'
const Map<String, ({String name, String symbol, Color color})> _coins; // crypto_card.dart
class _SymbolLayout extends SingleChildLayoutDelegate { const _SymbolLayout(CryptoCardLayout layout); }
CryptoCardLayout _cardLayout(BuildContext context); // price_screen.dart
String formatPrice(double rate, String currency); // '46,942.50', '7,139,729': no code any more
ThemeData _draculaTheme(); // main.dart
```

- **Ngưỡng**: `_cardLayout` so `MediaQuery.sizeOf(context).width` với `212 + S(948)`, `230 + S(310)`, `72 + S(238)`, như `twoLines` đang làm. Comment ghi cách ra số, ví dụ 72 = lề 24 + đệm 36 + khe 12 giữa hai khối; 238 = tên `Ethereum` + giá dài nhất ở cỡ 26.
- **Thân màn hình**: vẫn `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)`. Bên trong là `Column` gồm `Expanded` (lề + một `Flex` ngang hoặc dọc, `spacing`, `stretch`, ba `Expanded(CryptoCard)`) và dải dropdown 150. Không dùng `LayoutBuilder` trong thân: sliver này hỏi chiều cao tự nhiên của con, `LayoutBuilder` ném lỗi.
- **Chữ trên thẻ**: bọc bằng `DefaultTextStyle.merge` với `height: kTextHeightNone`, `letterSpacing: 0`, một dòng, `softWrap: false`. Kiểu chữ mặc định của theme có khoảng dòng 1,43; để nguyên thì thẻ cỡ Vừa cần 77 thay vì 75 và cửa sổ cao 470 bị cuộn 3 px. Giá có `height: 1.1` riêng và nằm trong `FittedBox(fit: BoxFit.scaleDown)`.
- **Hình ký hiệu**: `CustomSingleChildLayout` với `_SymbolLayout`, bên trong là `FittedBox` bọc chữ cỡ 320 (`height: 1`, `TextScaler.noScaling`, độ mờ nằm trong màu chữ để test đọc được). Delegate ép chiều cao hộp bằng cỡ chữ tính từ `V` (chiều cao chỗ được cho), `FittedBox` thu chữ theo; không dùng `LayoutBuilder` vì lý do ở "Thân màn hình". Vị trí đặt theo đỉnh, đáy nét của `₿` (0,125; 1,016 lần cỡ chữ), không theo hộp chữ. Cỡ 0 (Rộng, `V` dưới 35) thì `FittedBox` rỗng và không vẽ gì. Số đo ở "Giao diện".
- **Trình đọc màn hình**: `Semantics(container: true, label: 'Bitcoin, BTC, 46,942.50, USD')` bọc `ExcludeSemantics`.
- **Theme**: `ColorScheme.dark` với `surface` `#191A21`, `onSurface` `#F8F8F2`, `primary` / `secondary` / `error` tím / hồng / đỏ, chữ trên chúng `#21222C`; `inverseSurface`, `onInverseSurface`, `inversePrimary` là ba màu của SnackBar nên không cần `SnackBarThemeData`. Thêm `AppBarTheme`, `ProgressIndicatorThemeData`, `TooltipThemeData` (chữ 12, bo góc 4), `disabledColor` 38%, `hoverColor` 4%, `focusColor`, `highlightColor`, `splashColor` 12% của `#F8F8F2`. Dựng trong `build`, không đặt vào biến `final` cấp file: theme chọn font theo nền lúc dựng, giữ lại thì test chạy với nền Windows mất Segoe UI.
- **Dropdown**: đặt cả `dropdownColor`, `underline`, `iconEnabledColor`, `iconDisabledColor`; mũi tên mặc định là trắng 70% và 10%, ngoài bảng Dracula.

## Luồng

1. State mới, hoặc cửa sổ hay cỡ chữ Windows đổi → `PriceScreen` dựng lại → `_cardLayout` ra kiểu bố cục → chọn chiều, lề, khe, và truyền cùng một `layout` cho cả ba thẻ.
2. Có `snapshot` thì giá là `formatPrice`; không có thì `?` ở đúng chỗ, đúng cỡ. Mã loại tiền luôn là `state.currency`. Giá dài hơn chỗ có sẵn thì `FittedBox` thu nhỏ; nội dung cao hơn cửa sổ thì cả màn hình cuộn như hiện nay.

## Test cần viết

| Tầng · test | Tiêu chí F13 |
| --- | --- |
| Card: `shows the name, code, price and currency as separate texts`; `shows ? where the price goes`; `makes the price the largest text on the card` (bốn kiểu, trừ hình ký hiệu) | Thẻ giá; F1 |
| Card: `reads as one line to a screen reader and skips the symbol` | Thẻ giá |
| Card: `knows the name, symbol and colour of every coin the app shows` (lặp `cryptoList`; ba màu tím, hồng, cyan) | Màu; hai danh sách không lệch nhau |
| Page, theme thật: `draws every colour from the Dracula palette`, ở 1280, 700, 350 × đang tải, có giá, lỗi, danh sách mở, rê chuột lên Refresh | Màu |
| Page, theme thật: `keeps every text at 4.5:1 or more`; `keeps the app bar colour while content scrolls under it` | Màu |
| Page, font thật, cao 470: `lays the cards out in <n> <columns / rows> with the price at <cỡ> px, <rộng> wide, text at <cỡ chữ>`: 1160 / 1159 và 540 / 539 ở 100%; 1397 / 1396 và 370 / 369 ở 125% | Bố cục, hai phía của ngưỡng |
| Page, font thật: `keeps the longest price whole at full size` với `99,999,999.99 RUB` và `1,406,250,000 IDR`, ở 1160, 540, 350 × 470; không cuộn | Bố cục; F11 |
| Page, font thật, nét tính theo bảng ở "Giao diện": `keeps the whole symbol inside each card…` (1160, 1264, 1920, 350, 540; cỡ chữ, khung nét, cách đáy thẻ theo bảng số đo); `never draws the symbol behind text in three columns` (cách dòng loại tiền theo bảng); `draws` / `leaves out the symbol of three columns` (`V` 35 / 34); `centres the symbol left of the middle of a row`; `centres the whole symbol in a stacked card`; `draws the symbol over no text` (350 và 540 × 470, giá dài nhất) | Hình trọn trong thẻ; màu (chỗ chữ kém tương phản) |
| Page, font thật, 350 × 470, 225%: `stacks the card and shrinks the price instead of cutting it`; cuộn tới cuối thấy dropdown | Bố cục, cỡ chữ lớn |
| Formatter: ba bài sẵn có, chuỗi không còn mã | F1 |

- **Nạp font**: `test/helpers/segoe_ui.dart`, `Future<void> loadSegoeUi()`: một `FontLoader('Segoe UI')`, `addFont` lần lượt `segoeui.ttf`, `seguisb.ttf`, `segoeuib.ttf` từ `%WINDIR%\Fonts`, thiếu file nào thì `fail` nêu đường dẫn. Engine tự chọn file theo độ đậm ghi trong font (đã thử). Gọi trong `setUpAll`, test chạy với `TargetPlatformVariant.only(TargetPlatform.windows)`. Bài ở 1160 khẳng định thêm chuỗi giá rộng hơn 300 px: thiếu `seguisb.ttf` nó chỉ khoảng 289 px và bài phải đỏ.
- **Giá "trọn"**: trong `FittedBox`, `RenderParagraph.size` luôn đủ rộng nên không chứng minh gì. So `tester.getRect(chữ).width` (đã tính phần thu nhỏ) với `RenderParagraph.size.width`: bằng nhau là không bị thu; và `getRect` nằm trong thẻ.
- **Tương phản**: `(max(L1, L2) + 0.05) / (min(L1, L2) + 0.05)` với `Color.computeLuminance()`, màu đọc từ `RenderParagraph` và `Material` đang vẽ, dựng bằng `MyApp` như bài `keeps both label colours readable…` (mở rộng bài này). Trên thẻ: tên, mã, giá, loại tiền với nền thẻ; ở ba hàng và xếp dọc thì tên và giá còn với `Color.alphaBlend(màu ký hiệu, nền thẻ)` (thấp nhất 6,85), còn mã coin và mã loại tiền thì không được giao với nét hình. Ngoài thẻ: tên app, nhãn giờ hai màu, loại tiền, danh sách (dòng thường và dòng phủ 12%), SnackBar, `Retry`, chú thích `Refresh`. Bỏ phần tử đang khoá.
- **Bài về bảng màu**: đi hết cây widget, gom màu của `RichText` (gồm cả icon), `Material`, `Container`, `DecoratedBox`; thanh tiến trình kiểm bằng `paints`. Đạt khi phần RGB thuộc 11 màu, ở độ mờ bất kỳ, hoặc là `#CECFCC`. Danh sách mong đợi viết thẳng trong test, không lấy từ `DraculaColors`.
- **Test hiện có sẽ đỏ**: 125 bài, cộng `crypto_card_test.dart` phải viết lại. Thêm `test/helpers/price_card.dart`, `Finder priceCard(String coin, String price, String currency)`, tìm thẻ có đủ ba chữ; thay `find.text('1 BTC = 46,942.50 USD')` bằng `priceCard('BTC', '46,942.50', 'USD')`. Viết bằng **một** `find.byElementPredicate` duyệt chữ trong thẻ, đừng lồng `find.ancestor`: bản lồng nhau chạy cả bộ test hơn 5 phút, bản này 22 giây.

| File | Phải sửa |
| --- | --- |
| `price_screen_test.dart` | 12 bài: dòng 68, 69, 75, 145, 166, 200, 446, 666; màu cảnh báo dòng 153; nạp font dòng 416 |
| `price_formatter_test.dart` | 4 bài; xoá `tells apart currencies that share a symbol` (mã nay là chữ riêng trên thẻ, bài Card phủ) |
| `integration/`: `auto_refresh` (85–87), `cached_prices` (110–112), `price_flow` (56–117), `remember_currency` (107–271), `currency_picker` (197, 211), `stale_error` (128, 167, 222, 241) | Chỉ thay cách tìm giá |
| `integration/price_time_label_flow_test.dart` | 137–139; `= ?` ở 149; màu ở 84 thành `#FFB86C` và chữ `amber` trong tên bài |
| `integration/min_window_size_flow_test.dart` | 107, 209, 222–224, 241, 271; đo cả thẻ mới bằng `loadSegoeUi()` và `getRect`; nhóm `F11 start and maximised layout unchanged` (279–304) thành ba cột đều nhau, dropdown sát đáy, không cuộn |
| `integration_test/app_test.dart` | Biểu thức dòng 28 và câu báo lỗi cuối: trong thẻ `BTC` có một chữ là số, và một chữ thuộc `currenciesList` |

## Tài liệu phải cập nhật

- REQUIREMENTS: F1 thành "Mỗi coin một thẻ gồm tên coin, mã, giá dạng `46,942.50` và mã loại tiền, tách riêng nhau; số thập phân theo từng loại tiền; có phân cách hàng nghìn".
- MANUAL_TEST: dạng `1 BTC = …` ở ST-F1-01 bước 1, 2. Câu "kết thúc bằng `<mã>`" và `? GBP` thành "dưới giá là `<mã>`": ST-F1-02 bước 1, 2; ST-F2-01 bước 2; ST-F9-01 bước 3, 4; ST-F6-01 bước 1, 3. "Vàng hổ phách" thành "cam nhạt": ST-F1-01 bước 1, ST-F7-01 bước 1, ST-F2-01 bước 2, ST-F5-01 bước 5, ST-F7-02 bước 1, ST-F8-02 bước 2, ST-F12-02 bước 1. "Ba thẻ nằm phía trên" thành ba cột kín phần giữa: ST-F1-03 bước 3, ST-F11-01 bước 5. Các ca `ST-F13-*` vẫn chờ B42, B43.
- USER_MANUAL: dòng 22 và 40 (dạng `1 BTC = …`); 35, 36, 44, 54, 62, 78 (màu nhãn: trắng ngà, cam nhạt); 56–58 (ba cột, ba hàng); 92 (cỡ chữ lớn: giá thu nhỏ hoặc thẻ xếp dọc, không còn xuống dòng). CHANGELOG "Chưa phát hành", nhóm Đổi: một dòng cho màu và thẻ, một dòng cho bố cục (F13).
- UI_GUIDELINES: đã ghi đúng giá trị; thêm dòng chú thích `Refresh`, và ghi mã màu nằm ở `dracula_colors.dart`.
- ARCHITECTURE: mục 1 (số test); mục 2 (cây thư mục); mục 3 bước 4; mục 4 (màu nhãn giờ, thân màn hình); mục 7: dòng cửa sổ tối thiểu tính lại (rộng 310 = 24 + 36 + 12 + 238; cao 434 = 60 + 150 + 32 + 3 × 64; giữ 350 × 470), dòng font (ba file), dòng nhãn giờ (tương phản trên `#21222C`); mục 8 "Thêm coin" (cả `_coins`) và "Thêm currency" (chuỗi dài nhất quyết ba ngưỡng); mục 9.
- TESTING: mục 3 (ba file font, đo giá trong `FittedBox`, `test/helpers/`), mục 5 (dạng thẻ). BACKLOG: tick B41. `design/README.md`: trạng thái.

## Ngoài phạm vi

- Kính, thanh đáy, bỏ `AppBar`, hình đồng hồ và tam giác, thông báo lỗi mới, bảng chọn, thẻ chui dưới thanh (B42, B43). Không tạo sẵn hằng số hay widget cho hai mục đó.
- Hiệu ứng chuyển động, giao diện sáng, đổi nhãn giờ hay ngưỡng 420, bóng đổ của danh sách và SnackBar, `windows/`, `tool/`, gom việc nạp font của `price_time_label_flow_test.dart`.

## Rủi ro và câu hỏi mở

- Không có câu hỏi chặn việc cài đặt. F11 còn câu "cách hiển thị khi phóng to (F1) không đổi", nay lệch với tiêu chí "Bố cục" đã duyệt của F13. Đề nghị người điều phối bỏ câu đó khi sửa F11; B42 đã có việc sửa dòng này.
- Bản Segoe UI khác có thể rộng hơn vài phần mười px: ở 1160 chỉ dư 0,4 px mỗi cột. Khi đó giá thu nhỏ dưới 1%, không bị cắt.
