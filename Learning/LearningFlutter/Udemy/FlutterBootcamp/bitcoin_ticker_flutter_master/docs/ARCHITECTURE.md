# Kiến trúc — bitcoin_ticker

Tài liệu mô tả kiến trúc hiện tại của app `bitcoin_ticker`: các layer, luồng dữ liệu, xử lý lỗi, DI và các quyết định thiết kế. Template chung của repo nằm ở `docs/flutter-clean-architecture-template.md` ở gốc repo; tài liệu này chỉ ghi phần riêng của app.

## 1. Tổng quan

App một màn hình hiển thị giá của **BTC, ETH, LTC** theo một loại tiền pháp định chọn từ dropdown (21 loại, mặc định `USD`).

| Thành phần | Lựa chọn |
| --- | --- |
| Nền tảng | Windows desktop |
| Nguồn dữ liệu | CoinGecko `GET /api/v3/simple/price` (không cần API key) |
| Kiến trúc | Clean Architecture, feature-first (`lib/features/coin_rates`) |
| State management | Một `Cubit`, state sealed |
| Kết quả có lỗi | `Either<Failure, T>` |
| DI | Service locator `sl`, composition root ở `injection_container.dart` |
| Test | 83 test trong cổng `tool/check.sh` (56 unit + widget cho data, domain, cubit, page, widget, formatter; 27 integration); 1 test end-to-end ngoài cổng (`integration_test/`) |

### Tech stack

Phiên bản lấy từ `.fvmrc` và `pubspec.lock`; hai file đó là chuẩn, bảng này phải khớp với chúng. Thêm, bỏ hay nâng major một dòng là quyết định kiến trúc (xem [WORKFLOW.md](WORKFLOW.md) mục 3.2) và phải có một dòng trong mục 7.

| Tầng | Công nghệ | Phiên bản | Dùng để | Dùng ở lớp |
| --- | --- | --- | --- | --- |
| Ngôn ngữ, SDK | Dart / Flutter (qua FVM) | Dart 3.14.0 / Flutter 3.50.1 | Toàn bộ app | — |
| Nền tảng đích | Windows desktop (runner C++/CMake do Flutter sinh; `windows/runner/flutter_window.cpp` thêm giới hạn cửa sổ tối thiểu `350 × 470` qua `WM_GETMINMAXINFO`, F11) | — | Chạy app | `windows/` |
| UI | `material_ui` | 1.14.0 | Widget Material; thay `package:flutter/material.dart` đã deprecated từ Flutter 3.47 | presentation |
| State | `flutter_bloc` (`bloc`) | 9.1.3 (9.2.3) | `Cubit`, `BlocProvider`, `BlocConsumer` | presentation |
| So sánh giá trị | `equatable` | 3.0.0 | Entity, state, failure so sánh theo giá trị | domain, presentation, core |
| Kết quả có lỗi | `fpdart` | 1.2.0 | `Either<Failure, T>` | domain, data, core |
| DI | `get_it` | 9.3.0 | Service locator `sl` | `injection_container.dart`, `main.dart` |
| HTTP | `http` | 1.7.0 | Gọi CoinGecko; `MockClient` trong test | data |
| Định dạng số | `intl` | 0.20.3 | `NumberFormat.currency` cho giá | presentation |
| Lưu trữ cục bộ | Chưa có | — | Sẽ cần cho F6, F7 | data |
| Logging | Chưa có (quyết định có chủ đích, mục 7) | — | — | — |
| Test | `flutter_test` (SDK), `integration_test` (SDK), `bloc_test`, `mocktail` | SDK, SDK, 10.0.2, 1.0.5 | Unit, widget, cubit, mock; end-to-end trên Windows | `test/`, `integration_test/` |
| Lint | `flutter_lints` + chế độ strict của analyzer | 6.0.0 | Phân tích tĩnh | `analysis_options.yaml` |
| Cổng chất lượng | `tool/check.sh`, `tool/check_coverage.dart` | — | Format, analyze, test, độ phủ domain + data ≥ 90% (unit + widget) và ≥ 70% (integration) | `tool/` |
| Đóng gói bản phát hành | `tool/release.sh <phiên bản>` | — | Dừng trước khi build nếu phiên bản lệch `version:` của `pubspec.yaml` hoặc đã có tag `bitcoin_ticker-v<phiên bản>` (bản đã phát hành thì zip không được đổi). Xoá `build/windows/x64/runner/Release/` rồi `flutter build windows --release`, nén thành `dist/bitcoin_ticker-<phiên bản>-windows.zip`, kèm `USER_MANUAL.md` và `RELEASE_NOTES.md` ở gốc; nén bằng `tar.exe` có sẵn của Windows ra file `.partial` rồi mới đổi sang tên thật, nên nén lỗi không để lại zip dở và không mất zip cũ. Không sửa `pubspec.yaml`, không commit, không gắn tag | `tool/` |
| Dịch vụ ngoài | CoinGecko API v3, gói miễn phí | — | Nguồn giá; có giới hạn lượt gọi (HTTP 429) | data |

## 2. Các layer và hướng phụ thuộc

```mermaid
flowchart LR
  subgraph presentation
    PS[PriceScreen] --> CC[CryptoCard]
    PS --> CU[CoinRatesCubit]
  end
  subgraph domain
    UC[GetCoinRates] --> RI{{CoinRateRepository}}
    E[CoinRate]
    K[coin_constants]
  end
  subgraph data
    RP[CoinRateRepositoryImpl] --> DS{{CoinRateRemoteDataSource}}
    DSI[CoinRateRemoteDataSourceImpl] --> M[CoinRateModel]
    MP[mapper toEntity]
  end
  CU --> UC
  RP -. implements .-> RI
  DSI -. implements .-> DS
  DSI --> API[(CoinGecko)]
```

- `presentation → domain ← data`. `domain` không import `flutter`, `http`, hay bất kỳ thứ gì trong `data`.
- Các khối `{{…}}` là interface (`abstract interface class`). Cubit chỉ biết use case; use case chỉ biết interface repository.
- `core/` dùng chung cho mọi layer: `Failure`/exception, `UseCase<T, Params>`, typedef `ResultFuture<T>` và `DataMap`.

### Cấu trúc thư mục

```text
lib/
├── main.dart                         # init DI, BlocProvider, MaterialApp
├── injection_container.dart          # get_it: _initCoinRates()
├── core/
│   ├── error/exceptions.dart         # ServerException, NetworkException
│   ├── error/failures.dart           # sealed Failure: ServerFailure, NetworkFailure
│   ├── usecase/usecase.dart          # UseCase<T, Params>, NoParams
│   └── utils/typedefs.dart           # ResultFuture, ResultVoid, DataMap
└── features/coin_rates/
    ├── domain/
    │   ├── constants/coin_constants.dart   # cryptoList, currenciesList, defaultCurrency
    │   ├── entities/coin_rate.dart
    │   ├── repositories/coin_rate_repository.dart
    │   └── usecases/get_coin_rates.dart
    ├── data/
    │   ├── datasources/coin_rate_remote_data_source.dart
    │   ├── models/coin_rate_model.dart
    │   ├── mappers/coin_rate_mapper.dart    # extension CoinRateModelX.toEntity()
    │   └── repositories/coin_rate_repository_impl.dart
    └── presentation/
        ├── cubit/coin_rates_cubit.dart (+ coin_rates_state.dart)
        ├── formatters/price_formatter.dart  # formatPrice: 46,942.50 USD
        ├── pages/price_screen.dart
        └── widgets/crypto_card.dart
```

`test/` mirror đúng cấu trúc trên; fixture JSON ở `test/fixtures/`.

## 3. Luồng dữ liệu

```mermaid
sequenceDiagram
  actor U as User
  participant PS as PriceScreen
  participant C as CoinRatesCubit
  participant UC as GetCoinRates
  participant R as CoinRateRepositoryImpl
  participant DS as RemoteDataSourceImpl
  participant API as CoinGecko

  U->>PS: chọn currency (vd. EUR)
  PS->>C: fetchRates("EUR")
  C-->>PS: CoinRatesLoading(EUR)
  C->>UC: call(cryptos: [BTC, ETH, LTC], currency: EUR)
  UC->>R: getCoinRates(...)
  R->>DS: getCoinRates(...)
  DS->>API: GET /simple/price?ids=bitcoin,ethereum,litecoin&vs_currencies=eur
  API-->>DS: {"bitcoin":{"eur":…}, …}
  DS-->>R: List<CoinRateModel>
  R-->>UC: Right(List<CoinRate>)
  UC-->>C: Right(...)
  C-->>PS: CoinRatesLoaded(EUR, rates)
```

1. Khi app khởi động, `main.dart` tạo Cubit và gọi ngay `fetchRates(defaultCurrency)`.
2. Data source đổi ticker (`BTC`) sang id của CoinGecko (`bitcoin`) qua map `coinGeckoIds`, rồi gửi **một request duy nhất** cho cả ba coin.
3. Response được parse theo đúng thứ tự `cryptos`; repository map model → entity bằng extension `toEntity()`.
4. `PriceScreen` hiển thị giá qua `formatPrice` (`1 BTC = 46,942.50 USD`): giữ số thập phân theo từng loại tiền (JPY, IDR không có), có dấu phân cách hàng nghìn, kết thúc bằng mã ISO thay vì ký hiệu vì nhiều currency trùng ký hiệu (`$`, `¥`, `kr`). Khi chưa có dữ liệu (initial / loading / error) hiển thị `? EUR`. Khi đang tải, `AppBar` có thanh tiến trình, nút Refresh và dropdown loại tiền bị tắt (cùng một điều kiện `state is CoinRatesLoading`); dropdown tắt vẫn hiện loại tiền đang tải. Bắt đầu tải thì SnackBar lỗi đang hiện bị ẩn.

## 4. State

```mermaid
stateDiagram-v2
  [*] --> Initial
  Initial --> Loading: fetchRates
  Loading --> Loaded: Right
  Loading --> Error: Left
  Loaded --> Loading: fetchRates
  Error --> Loading: fetchRates
```

- Mọi state mang `currency` đang chọn, nên dropdown luôn hiển thị đúng giá trị kể cả khi lỗi.
- **Một lần tải một lúc (F10)**: dòng đầu của `fetchRates` bỏ qua lời gọi khi `state is CoinRatesLoading` (không request, không emit). Mọi lần tải (mở app, Refresh, Retry, đổi loại tiền, sau này timer của F8 ở B10) phải đi qua `fetchRates`, nên chỉ có một cơ chế chặn. Nhờ đó kết quả cũ không thể về sau một lựa chọn mới (F2). Câu kiểm sau `await` (đã `close`, hoặc `state.currency` khác currency của request) vẫn giữ theo CONVENTIONS, làm lưới an toàn.
- `CoinRatesError` được hiển thị bằng `SnackBar` có nút **Retry** (trong `listener` của `BlocConsumer`), không thay thế layout. Thanh có action nên không tự ẩn theo thời gian (`SnackBar.persist` mặc định); khi state sang `CoinRatesLoading`, `listener` gọi `clearSnackBars()` để ẩn thanh đang hiện và bỏ thanh đang xếp hàng. Retry và nút **Refresh** trên `AppBar` đều gọi lại `fetchRates` với currency đang chọn.
- `BlocConsumer` bọc cả `Scaffold`, để `AppBar` (thanh tiến trình, nút Refresh) cũng đọc được state.
- Body là `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)`: cửa sổ đủ cao thì dropdown nằm sát đáy như thiết kế gốc; cửa sổ thấp hơn nội dung thì cả màn hình cuộn được thay vì tràn. Cửa sổ không kéo nhỏ hơn `350 × 470` được (F11, runner), nên ở đó không có gì để cuộn. Màn hình nhỏ hơn cỡ đó thì Windows vẫn giữ cửa sổ ở mức tối thiểu và cửa sổ vượt ra ngoài màn hình, cuộn không giúp gì. Cuộn được giữ cho các cỡ nhỏ trong widget test và cho cỡ chữ Windows lớn hơn 100% (ngoài F11, xem mục 7).

## 5. Xử lý lỗi

Data source ném exception; repository bắt và đổi thành `Failure`; Cubit đưa `Failure.message` vào `CoinRatesError`. `Failure.statusCode` chỉ để debug, không bao giờ xuất hiện trong message cho người dùng.

| Tình huống | Data source ném | Repository trả | Message hiển thị |
| --- | --- | --- | --- |
| HTTP 429 | `ServerException('429')` | `ServerFailure` | `Too many requests, try again in a minute` |
| HTTP ≠ 200 khác | `ServerException(code)` | `ServerFailure` | `Failed to load coin rates` |
| `ClientException`, `SocketException` | `NetworkException` | `NetworkFailure` | `No internet connection` |
| Quá timeout (30s) | `NetworkException` | `NetworkFailure` | `Request timed out` |
| Coin không có trong `coinGeckoIds` | `ServerException` (không status) | `ServerFailure` | `Unsupported coin: …` |
| Response 200 nhưng không dùng được (không phải JSON, thiếu coin, thiếu currency, giá không phải số) | `ServerException` (không status) | `ServerFailure` | `Unexpected response from CoinGecko` |
| Lỗi không lường trước (bug) | `ServerException` (không status) | `ServerFailure` | `Failed to load coin rates` |

Response được kiểm tra tường minh (`_decodeObject`, `_coinEntry`) chứ không dựa vào ép kiểu `as`. Khối `catch` chung cuối cùng chỉ là lớp chặn an toàn: nó giữ cho Cubit không kẹt ở Loading và không đưa chi tiết lỗi ra UI. Đổi lại, bug ở đây không hiện trong console. Người dùng thấy cùng một câu `Failed to load coin rates` cho cả HTTP lỗi lẫn bug; khi debug, phân biệt bằng `Failure.statusCode`: có giá trị là lỗi HTTP, `null` là bug trong data source.

## 6. Dependency injection

`init()` trong `injection_container.dart` được `await` trong `main()` trước `runApp`.

| Đăng ký | Kiểu | Lý do |
| --- | --- | --- |
| `http.Client` | lazy singleton | dùng chung một connection pool |
| `CoinRateRemoteDataSource` → `Impl` | lazy singleton | không có state |
| `CoinRateRepository` → `Impl` | lazy singleton | không có state |
| `GetCoinRates` | lazy singleton | không có state |
| `CoinRatesCubit` | factory | mỗi `BlocProvider` một instance, `BlocProvider` tự `close` |

`sl()` chỉ được gọi ở `injection_container.dart` và `main.dart`. Mọi class khác nhận dependency qua constructor, nên test thay bằng mock mà không cần `get_it`.

## 7. Quyết định thiết kế

| Quyết định | Lý do | Phương án đã loại |
| --- | --- | --- |
| CoinGecko thay CoinAPI | Key CoinAPI hết credit (403); CoinGecko không cần key | — |
| Một request cho mọi coin | Nằm trong rate limit của gói free | Mỗi coin một request: dễ dính 429 |
| Không kiểm tra kết nối trước (`ConnectionChecker`) | Sau proxy công ty, `internet_connection_checker_plus` báo offline sai. Lỗi mạng được nhận ra từ chính request | Probe URL riêng: vẫn bị proxy chặn |
| Timeout 30s | Request đầu tiên qua proxy có thể > 10s | 10s: báo timeout sai |
| `fpdart` thay `dartz` | Theo template repo: `dartz` gần như không còn bảo trì | — |
| Mapper bằng extension | Theo template repo: model không phụ thuộc entity | `Model extends Entity` |
| Không có logging service | App một màn hình, chưa có nhu cầu | `LoggingService` như các app lớn |
| Import `package:material_ui/material_ui.dart` thay `package:flutter/material.dart` | `material.dart` bị deprecate từ Flutter 3.47, analyzer và `flutter create` của bản đã ghim đều trỏ sang `material_ui`; đổi bằng `dart fix --code=migrate_design_widgets`. Icon vẫn dùng font `MaterialIcons` do `uses-material-design: true` đóng gói, nên giữ nguyên dòng đó. Không dependency nào khác của app import `material.dart`, nên không cần `MaterialUiCompatibilityBridge` | Tắt `deprecated_member_use`: chỉ hoãn việc phải làm |
| End-to-end bằng `integration_test`, ngoài `tool/check.sh` | Bài end-to-end cần mạng thật qua proxy và có thể bị CoinGecko trả 429, nên có thể đỏ dù app đúng | Chạy trong cổng: đỏ ngẫu nhiên, chặn commit |
| Cửa sổ tối thiểu `350 × 470` (vùng nội dung, pixel logic), F11 | Đo bằng Segoe UI 20 px, font app vẽ trên Windows: mọi chữ số rộng 11,03 px, `,` và `.` rộng 4,59 px. **Cao** 465 = AppBar 60 (`kToolbarHeight` 56 + thanh tiến trình 4) + 3 thẻ × 85 (18 + 4 + 15 + dòng chữ 29 + 15 + 4; `TextPainter` làm tròn 28,6 lên 29) + thanh chọn 150. **Rộng** = chuỗi giá dài nhất + 100 (2 × 18 + 2 × 4 + 2 × 28). Chuỗi đo: với mỗi loại tiền, lấy giá BTC thật ngày 2026-12-23 (BTC luôn là giá lớn nhất của ba coin), thêm một chữ số và viết toàn số 9. Dài nhất là `1 BTC = 99,999,999.99 RUB`, rộng 243,1 px, nên rộng tối thiểu là 344. Thêm một chữ số để giá theo mọi loại tiền còn tăng được hơn 10 lần mà không phải đo lại. Làm tròn lên bội số 10 để chừa khoảng 6 px cho khác biệt giữa các bản Segoe UI. Đã kiểm trên app thật ở 125% DPI: bề rộng chữ khớp widget test tới 0,001 px; cao 464,8 thì cuộn 0,2 px, 465,6 thì không; ở rộng 332 dòng giá RUB thật xuống dòng. Giả định cỡ chữ hệ thống 100%: engine Windows áp cỡ chữ của Accessibility > Text size; ở 125% dòng BTC và ETH xuống dòng, màn hình cuộn 93 px ở cỡ tối thiểu. F11 không phủ trường hợp này | Giữ nguyên số chữ số của giá (`999,999,999 IDR`): chuỗi dài nhất hôm nay đã là RUB (có phần thập phân), còn MXN tăng 6,5%, IDR tăng 15% là thêm một chữ số và dòng giá xuống dòng. Lấy đúng `344 × 465`: không chừa chỗ cho khác biệt font |
| Giới hạn cỡ cửa sổ đặt trong runner: `FlutterWindow` xử lý `WM_GETMINMAXINFO` (`windows/runner/flutter_window.cpp`). Hai hằng `kMinClientWidth`, `kMinClientHeight` ở đó là nguồn duy nhất; widget test và integration test của F11 đọc chúng bằng cùng một regex (cả dòng, đúng một lần) | Không thêm package. Giới hạn có hiệu lực từ lúc tạo cửa sổ, kể cả trước khi Dart chạy, và được tính lại theo DPI ở mỗi lần đổi cỡ. Nếu hằng sửa ở một nơi mà nơi kia không theo, test đỏ (CONVENTIONS mục 3) | Package `window_manager`: thêm một plugin chỉ để đặt một giới hạn. Đặt từ Dart qua platform channel: thêm hạ tầng, và cửa sổ chưa bị giới hạn cho tới khi Dart chạy. Khai báo hằng cả ở Dart lẫn C++: thành hai nguồn, vẫn phải có test so khớp. Sinh header C++ từ Dart hay truyền qua CMake: thêm bước build mà vẫn phải đọc lại để kiểm |
| Widget test của F11 đo bằng Segoe UI của máy (`%WINDIR%\Fonts\segoeui.ttf`), nên cổng chỉ chạy được trên Windows | Project chỉ nhắm Windows và cổng chạy tại máy. Font test mặc định vẽ mỗi ký tự rộng 1 em, gần gấp đôi Segoe UI, nên đo bằng nó thì không còn là số đo trên app thật. Quy tắc ở [TESTING.md](TESTING.md) mục 3 | Chép Segoe UI vào repo: giấy phép của Microsoft không cho phân phối lại. Đưa vào repo một font mở làm theo số đo của Segoe UI (Selawik): thêm file nhị phân mà vẫn không phải font app vẽ. Dùng font test mặc định: chiều rộng phải nới lên khoảng 600 |

## 8. Mở rộng

| Muốn | Sửa ở đâu |
| --- | --- |
| Thêm coin | `cryptoList` (domain) **và** `coinGeckoIds` (data source) — hai nơi phải khớp; test `knows the CoinGecko id of every coin the app shows` báo đỏ nếu quên nơi thứ hai |
| Thêm currency | `currenciesList`; gọi thử `/simple/price` với loại tiền đó để chắc CoinGecko trả giá. Đo chuỗi giá BTC của loại tiền mới theo quy tắc ở dòng "Cửa sổ tối thiểu" của mục 7. Nếu nó dài hơn `1 BTC = 99,999,999.99 RUB` thì đổi fixture của nhóm F11 trong `price_screen_test.dart` và fixture RUB trong `test/integration/min_window_size_flow_test.dart`, rồi nới `kMinClientWidth` |
| Đổi nhà cung cấp giá | Viết `CoinRateRemoteDataSource` mới, đổi đăng ký trong `injection_container.dart`; domain và presentation không đổi |
| Thêm cache / retry | Bọc data source (decorator) hoặc thêm local data source trong repository; Cubit không đổi |
| Thêm nền tảng Web | Bỏ `dart:io` (`SocketException`) khỏi data source; `ClientException` đã đủ để nhận lỗi mạng |

## 9. Testing

| Layer | File test | Kiểm tra |
| --- | --- | --- |
| Data source | `coin_rate_remote_data_source_test.dart` | `cryptoList` khớp `coinGeckoIds`, một request cho mọi coin + đúng thứ tự, coin không hỗ trợ, 429, non-200, 6 kiểu response 200 không dùng được, lỗi không lường trước, lỗi mạng (`ClientException`, `SocketException` trần), timeout |
| Model | `coin_rate_model_test.dart` | `fromJson` (cả số nguyên), `toJson` |
| Mapper | `coin_rate_mapper_test.dart` | `toEntity()` giữ nguyên `crypto`, `currency`, `rate` |
| Repository | `coin_rate_repository_impl_test.dart` | map entity, `NetworkException` → `NetworkFailure`, `ServerException` → `ServerFailure` |
| Use case | `get_coin_rates_test.dart` | chuyển tiếp sang repository |
| Cubit | `coin_rates_cubit_test.dart` | state ban đầu, loading → loaded / error, bỏ qua lời gọi khi đang tải (use case một lần), tải lại được sau lỗi, không `emit` khi response về sau lúc Cubit đã đóng |
| Formatter | `price_formatter_test.dart` | thập phân, phân cách hàng nghìn, JPY không thập phân, currency trùng ký hiệu vẫn phân biệt được |
| Page | `price_screen_test.dart` | giá đã format, `?` khi chưa có giá, thanh tiến trình khi loading, nút Refresh (tắt khi loading), dropdown tắt khi loading (xám, vẫn hiện loại tiền đang tải, không mở được), bật lại sau Loaded / Error, Retry trên SnackBar lỗi, SnackBar lỗi ẩn khi bắt đầu tải bằng Refresh / Retry / đổi loại tiền (không tự ẩn theo thời gian), không tràn ở 500×400 / 300×300 / 300×200, dropdown sát đáy ở 1280×720; ở đúng cỡ tối thiểu đọc từ runner, font Segoe UI: không cuộn, chuỗi giá dài nhất trên một dòng, dropdown chọn được. Cubit được mock bằng `MockCubit` |
| Widget | `crypto_card_test.dart` | hiện `1 <coin> = <giá>`, giữ nguyên giá placeholder `? EUR` |
| Integration | `test/integration/price_flow_test.dart` | app dựng bằng `init()` thật, chỉ `http.Client` bị thay bằng `MockClient`: mở app thấy giá USD, đổi loại tiền thấy giá mới, bấm Refresh thì thấy giá mới, 429 thì thấy `Too many requests, try again in a minute` và Retry mà không có `429` nào trên màn hình, Retry khi API đã ổn thì thấy giá |
| Integration | `test/integration/currency_picker_flow_test.dart` | F9, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` để app ở trạng thái đang tải: dropdown tắt và hiện loại tiền đang tải khi đổi loại tiền, khi mở app, khi Refresh, khi Retry; bấm vào không mở danh sách; bật lại sau khi tải xong và sau lỗi mạng (vẫn hiện loại tiền vừa lỗi, chọn tiếp được) |
| Integration | `test/integration/stale_error_flow_test.dart` | F10, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` và đếm request: SnackBar lỗi ẩn ngay khi bắt đầu tải bằng Refresh, Retry, đổi loại tiền (đổi loại tiền: một request, màn hình và dropdown kết thúc ở loại tiền mới); tải lại lỗi tiếp thì chỉ còn lỗi mới; bấm Refresh hai lần, Retry rồi Refresh trước khi màn hình kịp vẽ lại, hay bấm Refresh / dropdown khi đang tải đều chỉ có một request; không tải lại thì SnackBar lỗi và Retry vẫn còn sau 60 giây |
| Integration | `test/integration/min_window_size_flow_test.dart` | F11, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` trả giá theo loại tiền và ghi lại request; cỡ cửa sổ tối thiểu đọc từ hằng trong `windows/runner/flutter_window.cpp`, đo bằng Segoe UI trên nền Windows: ở cỡ đó, khi mở app, sau khi chọn `RUB` (BTC `99,999,999.99`) và `IDR`, ba dòng giá trọn trên một dòng trong cửa sổ, dropdown trong cửa sổ, không phần nào cuộn được; mở dropdown và chọn `RON` thì có đúng một request `ron` và thấy giá `RON`; ở 1280×720 và 1920×1080 thẻ ở trên, dropdown sát đáy, không cuộn |
| End-to-end | `integration_test/app_test.dart` | `main()` thật trên Windows, API CoinGecko thật, không thay gì: trong 45 giây thẻ BTC hiện `1 BTC = <số> USD` (không khẳng định giá trị); SnackBar lỗi thì đỏ kèm message. Không nằm trong `tool/check.sh`; chạy bằng `fvm flutter test integration_test -d windows` |

```bash
bash tool/check.sh    # format → analyze --fatal-infos → test unit + widget (tuần tự) → test integration → độ phủ từng tầng
```

`tool/check.sh` đo độ phủ dòng của `lib/features/*/domain/` và `lib/features/*/data/` thành hai báo cáo, mỗi báo cáo một file lcov và một dòng có nhãn: unit + widget (mọi test trong `test/` trừ `test/integration/`) phải ≥ 90%, integration (`test/integration/`) phải ≥ 70%. Tách ra để integration test chạy qua một nhánh không che được unit test của nhánh đó đã bị xoá. `tool/check_coverage.dart` nhận đường dẫn lcov (tuyệt đối hoặc tính từ gốc project), nhãn không rỗng và ngưỡng là số từ 0 tới 100; tham số sai thì thoát mã 64. File không có trong file lcov của báo cáo chỉ được bỏ qua khi nó chỉ chứa khai báo (abstract interface, hằng `const`); quy tắc ghi ở đầu script.
