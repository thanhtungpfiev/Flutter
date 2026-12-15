# Audit report — bitcoin_ticker

Audit theo [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md), ngày 2026-12-15.

## Môi trường & kết quả lệnh

FVM `stable` → Flutter 3.50.1. Nền tảng mục tiêu: Windows.

| Lệnh | Kết quả |
| --- | --- |
| `fvm flutter analyze` | 3 `info` `deprecated_member_use`: `package:flutter/material.dart` deprecated từ 3.47 (`main.dart:5`, `price_screen.dart:4`, `crypto_card.dart:1`) |
| `fvm dart format --set-exit-if-changed .` | Pass (0 file thay đổi) |
| `fvm flutter test --coverage` | 18/18 pass. `domain` + `data`: 52/53 dòng (98%); toàn bộ trong `lcov.info`: 89/93 |
| `fvm flutter pub outdated` | `cupertino_icons` 1.0.9 → 2.0.0; còn lại là transitive, không cần làm gì |

Bảng này ghi trạng thái trước khi sửa, giữ nguyên làm bằng chứng audit.

Đã kiểm tra trực tiếp CoinGecko API:

- `GET /simple/supported_vs_currencies`: mọi currency trong `currenciesList` đều có, **trừ `RON`**.
- Nhưng `GET /simple/price` (endpoint app gọi) với cả 21 currency trong `currenciesList`: **đều trả giá, kể cả `RON`** (`{"bitcoin":{"ron":219661}, …}`). Danh sách chính thức lệch với endpoint thật.
- Currency không hỗ trợ (vd. `xyz`) → `200 {"bitcoin":{}}`.
- Coin id không tồn tại → `200`, key của coin đó bị bỏ khỏi response.

Đã tái hiện bằng test tạm với response giả (đã xoá), qua đủ chuỗi data source → repository → cubit. Các kết quả này cho biết app xử lý ra sao *nếu* API trả như vậy:

- Currency không hỗ trợ (`{"bitcoin":{}}`) → `CoinRatesError(…, "500 Error: type 'Null' is not a subtype of type 'num' in type cast")`.
- Thiếu key coin → `"500 Error: type 'Null' is not a subtype of type 'Map<String, dynamic>' in type cast"`.
- Layout `PriceScreen`: 1280×720 OK; 390×844 với text scale 2.0 OK; 500×400 tràn 61px; 300×300 tràn 248px.

## Tổng kết

Tính đến 2026-12-15, mọi phát hiện đã được đóng. Quyết định còn lại là Won't fix (1.3, 4.3, 5.2). Trạng thái cổng hiện tại: 43 test, `analyze` sạch, độ phủ `domain` + `data` 100%.

- **High (1)**: 4.2. Mọi response không đúng format đều hiện lỗi kỹ thuật kèm status `500` giả lên UI.
- **Medium (7)**: 1.4, 4.4, 6.1, 6.2, 6.3, 7.1, 7.2.
- **Low (7)**: 1.3, 3.1, 3.2, 4.3, 8.1, 8.2, 9.1.
- **Won't fix (1)**: 5.2.
- Cả 3 known issues của checklist đã được xác nhận: → 4.2, 1.4, 7.1.

Thứ tự sửa đề xuất (mỗi bước một commit):

1. ~~4.2, kèm sửa test `wraps unexpected response bodies…` (7.2) đang khẳng định hành vi sai (`statusCode: '500'`).~~ **Đã sửa**: response không dùng được → `Unexpected response from CoinGecko`, không status; 6 test thay cho test cũ, phủ luôn hai case còn thiếu của 7.2 (currency không hỗ trợ, body không phải JSON).
2. ~~4.4.~~ **Đã sửa**: Cubit dùng `Failure.message`; bỏ getter `errorMessage`, `statusCode` chỉ còn để debug.
3. ~~1.4.~~ **Đã sửa**: test `knows the CoinGecko id of every coin the app shows` kiểm tra `cryptoList` ⊆ `coinGeckoIds`. Giữ `ServerException` trong `_coinIdOf` (không đổi sang `StateError`): khối `catch` chung sẽ gói `StateError` thành message chung, mất tên coin; mà lệch danh sách giờ đã bị test bắt từ trước khi chạy app.
4. ~~6.1~~ → ~~6.2~~ → ~~6.3~~. 6.3 **đã sửa**: `formatPrice` (`intl` `NumberFormat.currency`) giữ thập phân theo từng loại tiền, có phân cách hàng nghìn. Dùng mã ISO (`46,942.50 USD`) thay vì ký hiệu như đề xuất ban đầu: `simpleCurrency` cho ra `$` với 7 currency, `¥` cho CNY/JPY, `kr` cho NOK/SEK. 6.2 **đã sửa**: body là `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)` — cuộn được khi cửa sổ thấp, vẫn giữ dropdown sát đáy khi đủ cao; widget test ở 500×400, 300×300, 300×200 và 1280×720. 6.1 **đã sửa**: `LinearProgressIndicator` dưới `AppBar` khi loading, nút Refresh trên `AppBar` (tắt khi loading), `SnackBarAction('Retry')` trên SnackBar lỗi; có widget test, nên 7.1 chỉ còn thiếu test cho `CryptoCard` và mapper.
5. ~~7.1, phần còn lại của 7.2.~~ **Đã sửa**: B05 thêm test cho `CryptoCard` và mapper; phần còn lại của 7.2 đã có từ bước 1 và 3.
6. ~~Các mục Low; 3.2 (phần deprecated) làm cùng lúc với 8.2.~~ **Đã sửa**: ghim Flutter (8.2), bỏ `cupertino_icons` (8.1), chuyển sang `material_ui` và bật strict lint (3.2), viết lại README và quy ước (3.1, 9.1).

## Chi tiết

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 1.1 | OK | — | `lib/features/coin_rates/domain/**` | `domain` chỉ import `equatable`, `fpdart`, `core/`. Không có `flutter`, `http` hay model của `data`. |
| 1.2 | OK | — | `injection_container.dart` | Repository, data source và use case đều đi qua interface. Cubit phụ thuộc trực tiếp `GetCoinRates` (class cụ thể) — đúng theo template. |
| 1.3 | Won't fix | Low | `domain/constants/coin_constants.dart:3` | `cryptoList` và `defaultCurrency` là dữ liệu nghiệp vụ. `currenciesList` thì thực chất phụ thuộc nhà cung cấp (xem 4.3), không chỉ là nghiệp vụ. Giữ ở `domain` cũng được, không cần tách file. **Won't fix**: giữ hằng số ở `domain` là chấp nhận được cho app cỡ này. |
| 1.4 | Đã sửa | Medium | `coin_constants.dart:27`, `coin_rate_remote_data_source.dart:30`, `:81-83` | Hai danh sách tách rời và không có gì kiểm tra chúng khớp nhau. Coin thiếu id gây `ServerException`, nhưng đây là lỗi cấu hình. Đề xuất (rẻ nhất): unit test `cryptoList.every(coinGeckoIds.containsKey)`. Có thể đổi `_coinIdOf` sang `StateError`/`ArgumentError` cho đúng bản chất lỗi lập trình. **Đã sửa**: test `knows the CoinGecko id of every coin the app shows` kiểm tra `cryptoList` ⊆ `coinGeckoIds`; giữ `ServerException` để không mất tên coin trong khối `catch` chung. |
| 1.5 | OK | — | `data/mappers/`, `injection_container.dart:17`, `pubspec.yaml` | Đúng template: mapper dạng extension, `_initCoinRates()`, `fpdart`. |
| 1.6 | OK | — | `injection_container.dart`, `main.dart:25` | Repository trả `Either`; `UseCase.call` duy nhất; mapper cô lập format API. Data/domain là lazy singleton, Cubit là factory. `sl()` chỉ được gọi ở composition root. |
| 2.1 | OK | — | `coin_rate_remote_data_source.dart` | Data source (84 dòng) chưa đủ phức tạp để tách. `PriceScreen` không chứa logic nghiệp vụ; phần format số nên chuyển ra ngoài khi sửa 6.3. |
| 2.2 | OK | — | `coin_rate_remote_data_source.dart:18-22` | `http.Client` và `timeout` được inject qua constructor. |
| 2.3 | OK | — | — | Chỉ ghi nhận. Thêm coin: sửa `coin_constants.dart` + `coinGeckoIds`. Thêm currency: chỉ sửa `coin_constants.dart`, nhưng phải gọi thử `/simple/price`. Đổi nhà cung cấp: thêm data source impl mới + DI, không đụng `domain`. Cache/retry: decorator quanh `CoinRateRepository`, không đụng `domain`. |
| 3.1 | Đã sửa | Low | `README.md`, `analysis_options.yaml` | Chưa ghi quy ước ở đâu. Thêm mục Conventions vào README (xem 9.1). **Đã sửa**: quy ước nằm ở CLAUDE.md và `analysis_options.yaml`, README trỏ tới hai file này. |
| 3.2 | Đã sửa | Low | `analysis_options.yaml`; `main.dart:5`, `price_screen.dart:4`, `crypto_card.dart:1` | Chỉ có `flutter_lints`. Đề xuất bật `strict-casts`/`strict-inference`/`strict-raw-types` và các rule trong checklist. Lưu ý: `strict-casts` chỉ bắt cast *ngầm* từ `dynamic`, không bắt các `as` tường minh gây ra 4.2. Ngoài ra `analyze` có 3 info deprecated `package:flutter/material.dart` → `package:material_ui/material_ui.dart` (Flutter ≥ 3.47); phải thêm dependency, nên làm trong commit riêng cùng lúc với 8.2. **Đã sửa**: chuyển sang `material_ui` (B03), bật strict modes và rule (B04). |
| 3.3 | OK | — | — | `dart format` pass. |
| 3.4 | OK | — | — | Đặt tên và hậu tố nhất quán (`*Model`, `*RepositoryImpl`, `*RemoteDataSource`, `*Cubit`, `*State`, `*Screen`). |
| 3.5 | OK | — | — | `lib/` chỉ dùng `package:bitcoin_ticker/...`. Import tương đối `fixtures/fixture_reader.dart` trong `test/` là chấp nhận được. |
| 3.6 | OK | — | `test/` | `test/features/coin_rates/` mirror đúng `lib/features/coin_rates/`. |
| 3.7 | OK | — | — | Comment đều giải thích *tại sao* (proxy, rate limit, id CoinGecko, response lỗi thời). |
| 4.1 | OK | — | `coin_rate_repository_impl.dart:28-31` | `NetworkException` → `NetworkFailure`, `ServerException` → `ServerFailure`, có test. |
| 4.2 | Đã sửa | High | `coin_rate_remote_data_source.dart:59,63,76-77`, `coin_rate_model.dart:20` | **Known issue, đã xác nhận.** Thiếu key coin/currency, giá trị không phải số hoặc body không phải JSON đều rơi vào `catch (e)` chung → `ServerException(e.toString(), '500')`. UI hiện `500 Error: type 'Null' is not a subtype…`. Đề xuất: validate rõ ràng (`json[id]` là `Map`, giá trị là `num`) và ném `ServerException(message: 'Unexpected response from CoinGecko')` không kèm status code giả. Thêm `on FormatException`. Không đưa `e.toString()` ra UI. Ghi chú độ bền: `PriceScreen._rateOf` (`price_screen.dart:63`) dùng `firstWhere` không có `orElse` — hiện contract repository (một rate cho mỗi coin) đảm bảo được, nhưng nếu contract đổi thì UI crash (`StateError`). **Đã sửa**: JSON không hợp lệ giờ ném `Unexpected response from CoinGecko`, không kèm status; 6 test thay test cũ. |
| 4.3 | Won't fix | Low | `coin_constants.dart:19` | Cả 21 currency đều có giá qua `/simple/price`, kể cả `RON`. Nhưng `RON` không có trong `supported_vs_currencies`, nên có thể ngừng hoạt động bất cứ lúc nào mà không báo trước. Khi đó app rơi vào 4.2. Đề xuất: sau khi sửa 4.2 thì giữ `RON` cũng được (lỗi sẽ dễ hiểu); hoặc bỏ `RON` để chỉ dùng currency được hỗ trợ chính thức. **Won't fix**: giữ `RON`; nếu CoinGecko ngừng trả giá cho RON, người dùng thấy `Unexpected response from CoinGecko`. |
| 4.4 | Đã sửa | Medium | `failures.dart:10-11` | `errorMessage` gắn tiền tố `"429 Error: "` / `"503 Error: "` vào message cho người dùng. Đề xuất: UI chỉ dùng `message`; giữ `statusCode` cho log/debug. **Đã sửa**: Cubit chỉ hiện `Failure.message`; bỏ getter `errorMessage`. |
| 4.5 | OK | — | `coin_rate_remote_data_source.dart:52-53` | Có message riêng cho 429. Retry/backoff tự động chưa đáng làm với app 1 request/lần chọn; chỉ cần nút retry ở 6.1. |
| 5.1 | OK | — | `coin_rates_state.dart` | Có đủ `sealed` Initial/Loading/Loaded/Error; state `final`, `Equatable`. |
| 5.2 | Won't fix | Low | `coin_rates_cubit.dart:22` | A → B → A nhanh: cả hai response A đều được emit. Cả hai đều là dữ liệu đúng của A; tệ nhất là giá cũ hơn vài giây đè lên giá mới. Không đáng xử lý; nếu cần thì dùng request id tăng dần. |
| 5.3 | OK | — | `coin_rates_cubit.dart:22` | Đã kiểm tra `isClosed` sau `await`. |
| 6.1 | Đã sửa | Medium | `price_screen.dart:15-20,61-65` | Initial, loading và error đều hiện `?`. Không có indicator loading. Lỗi chỉ hiện ở SnackBar, không có nút retry/refresh; muốn retry phải chọn lại đúng currency, khó phát hiện. Đề xuất: `CircularProgressIndicator` (hoặc `LinearProgressIndicator`) khi loading; `SnackBarAction('Retry')` hoặc nút refresh trên `AppBar` gọi `fetchRates(state.currency)`. **Đã sửa**: `LinearProgressIndicator` khi loading, nút refresh trên `AppBar`, `SnackBarAction('Retry')` trên SnackBar lỗi. |
| 6.2 | Đã sửa | Medium | `price_screen.dart:22-56` | `Column` + `Container(height: 150)` không cuộn được: tràn 61px ở 500×400 và 248px ở 300×300. Kích thước mặc định 1280×720 vẫn OK. Đề xuất: bọc danh sách card trong `Expanded(child: ListView(...))`, hoặc set kích thước cửa sổ tối thiểu. **Đã sửa**: `CustomScrollView` với `SliverFillRemaining(hasScrollBody: false)`; widget test ở bốn kích thước cửa sổ. |
| 6.3 | Đã sửa | Medium | `price_screen.dart:63`, `crypto_card.dart:28` | `rate.round()` làm mất phần thập phân (LTC 39.36 → `39`; coin < 1 sẽ thành `0`). Không có dấu phân cách hàng nghìn (`JPY 7000000`), không có ký hiệu tiền tệ. Đề xuất: `intl` `NumberFormat.simpleCurrency(name: currency)` hoặc `decimalPattern` với 2 chữ số thập phân. **Đã sửa**: `formatPrice` (`intl`) giữ thập phân theo loại tiền, có dấu phân cách nghìn, dùng mã ISO (`46,942.50 USD`). |
| 6.4 | OK | — | — | `const` dùng đúng chỗ. Chỉ có 1 `BlocConsumer`, không đo được rebuild thừa đáng kể. |
| 6.5 | OK | — | — | Text scale 2.0 ở 390×844 không vỡ layout. Text dùng widget chuẩn nên có semantics mặc định. |
| 7.1 | Đã sửa | Medium | `test/features/coin_rates/` | **Known issue, đã xác nhận.** Chưa có test cho `coin_rate_mapper.dart` (1 dòng, giá trị thấp — có thể giữ như hiện tại vì repository test đã phủ), `PriceScreen` và `CryptoCard`. Ưu tiên widget test `PriceScreen`: hiện giá khi Loaded, hiện SnackBar khi Error, đổi dropdown thì gọi `fetchRates`. **Đã sửa**: widget test `PriceScreen` (bước 4); B05 thêm test cho `CryptoCard` và mapper. |
| 7.2 | Đã sửa | Medium | `coin_rate_remote_data_source_test.dart:98-107` | Đã có test cho 429, timeout, mất mạng, coin không hỗ trợ. Còn thiếu: currency không hỗ trợ (`{"bitcoin":{}}`) và body không phải JSON. Test JSON thiếu key đang khẳng định hành vi sai (`statusCode: '500'`), phải sửa cùng 4.2. Thêm test đồng bộ `cryptoList`/`coinGeckoIds` (1.4). **Đã sửa**: case thiếu key và body không phải JSON ở bước 1; test đồng bộ ở bước 3. |
| 7.3 | OK | — | `coverage/lcov.info` | `domain` + `data` đạt 98% (≥ 80%). Lưu ý: `lcov.info` không chứa file chưa được test nào import (`price_screen.dart`, `crypto_card.dart`, `main.dart`, `injection_container.dart`), nên 89/93 cao hơn coverage thật. |
| 7.4 | OK | — | `test/fixtures/coin_rates_usd.json` | Fixture có cùng cấu trúc với response thật `{"bitcoin":{"usd":44256}}`. |
| 8.1 | Đã sửa | Low | `pubspec.yaml` | `cupertino_icons` không được dùng (0 tham chiếu, chỉ build Windows) → xoá. Các package khác đã mới nhất có thể resolve. **Đã sửa**: B02 xoá `cupertino_icons`. |
| 8.2 | Đã sửa | Low | `.fvmrc` | `sdk: ^3.10.0` được `stable` (3.50.1) thoả, nhưng `"flutter": "stable"` là channel trôi, nên kết quả analyze/format thay đổi theo thời gian (vd. phần deprecated ở 3.2). Đề xuất: pin version cụ thể (`fvm use 3.50.1`). **Đã sửa**: `.fvmrc` ghim `3.50.1` (B01). |
| 8.3 | OK | — | — | Không có secret: endpoint public của CoinGecko không cần key. |
| 8.4 | N/A | — | — | Chỉ build Windows. |
| 9.1 | Đã sửa | Low | `README.md` | Vẫn là README gốc của khoá học (nói về Cupertino và UI theo platform, những thứ không còn trong code). Đề xuất: viết lại ngắn gọn gồm cách chạy (`fvm flutter run -d windows`), API CoinGecko, link tới `ARCHITECTURE.md` (đã có kiến trúc và các quyết định có chủ đích), cách chạy test/coverage và quy ước (3.1). **Đã sửa**: README viết lại; quy ước nằm ở CLAUDE.md và `analysis_options.yaml`. |
