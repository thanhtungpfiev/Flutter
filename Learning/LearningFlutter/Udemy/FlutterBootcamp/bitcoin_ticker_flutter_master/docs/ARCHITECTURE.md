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
| Test | 63 test trong cổng `tool/check.sh` (51 unit + widget cho data, domain, cubit, page, widget, formatter; 12 integration); 1 test end-to-end ngoài cổng (`integration_test/`) |

### Tech stack

Phiên bản lấy từ `.fvmrc` và `pubspec.lock`; hai file đó là chuẩn, bảng này phải khớp với chúng. Thêm, bỏ hay nâng major một dòng là quyết định kiến trúc (xem [WORKFLOW.md](WORKFLOW.md) mục 3.2) và phải có một dòng trong mục 7.

| Tầng | Công nghệ | Phiên bản | Dùng để | Dùng ở lớp |
| --- | --- | --- | --- | --- |
| Ngôn ngữ, SDK | Dart / Flutter (qua FVM) | Dart 3.14.0 / Flutter 3.50.1 | Toàn bộ app | — |
| Nền tảng đích | Windows desktop (runner C++/CMake do Flutter sinh) | — | Chạy app | `windows/` |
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
- Body là `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)`: cửa sổ đủ cao thì dropdown nằm sát đáy như thiết kế gốc; cửa sổ thấp hơn nội dung thì cả màn hình cuộn được thay vì tràn.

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
| End-to-end bằng `integration_test`, ngoài `tool/check.sh` | Bài end-to-end cần mạng thật qua proxy và có thể bị CoinGecko trả 429, nên có thể đỏ dù app đúng. Chạy tay bằng `fvm flutter test integration_test -d windows`; mỗi bài gọi `app.main()` và `tearDown` gọi `sl.reset()` | Chạy trong cổng: đỏ ngẫu nhiên, chặn commit |

## 8. Mở rộng

| Muốn | Sửa ở đâu |
| --- | --- |
| Thêm coin | `cryptoList` (domain) **và** `coinGeckoIds` (data source) — hai nơi phải khớp; test `knows the CoinGecko id of every coin the app shows` báo đỏ nếu quên nơi thứ hai |
| Thêm currency | `currenciesList`; kiểm tra CoinGecko có hỗ trợ trong `vs_currencies` |
| Đổi nhà cung cấp giá | Viết `CoinRateRemoteDataSource` mới, đổi đăng ký trong `injection_container.dart`; domain và presentation không đổi |
| Thêm cache / retry | Bọc data source (decorator) hoặc thêm local data source trong repository; Cubit không đổi |
| Thêm nền tảng Web | Bỏ `dart:io` (`SocketException`) khỏi data source; `ClientException` đã đủ để nhận lỗi mạng |

## 9. Testing

| Layer | File test | Kiểm tra |
| --- | --- | --- |
| Data source | `coin_rate_remote_data_source_test.dart` | `cryptoList` khớp `coinGeckoIds`, một request cho mọi coin + đúng thứ tự, coin không hỗ trợ, 429, non-200, 6 kiểu response 200 không dùng được, lỗi không lường trước, lỗi mạng, timeout |
| Model | `coin_rate_model_test.dart` | `fromJson` (cả số nguyên), `toJson` |
| Mapper | `coin_rate_mapper_test.dart` | `toEntity()` giữ nguyên `crypto`, `currency`, `rate` |
| Repository | `coin_rate_repository_impl_test.dart` | map entity, `NetworkException` → `NetworkFailure`, `ServerException` → `ServerFailure` |
| Use case | `get_coin_rates_test.dart` | chuyển tiếp sang repository |
| Cubit | `coin_rates_cubit_test.dart` | state ban đầu, loading → loaded / error, bỏ qua lời gọi khi đang tải (use case một lần), tải lại được sau lỗi |
| Formatter | `price_formatter_test.dart` | thập phân, phân cách hàng nghìn, JPY không thập phân, currency trùng ký hiệu vẫn phân biệt được |
| Page | `price_screen_test.dart` | giá đã format, `?` khi chưa có giá, thanh tiến trình khi loading, nút Refresh (tắt khi loading), dropdown tắt khi loading (xám, vẫn hiện loại tiền đang tải, không mở được), bật lại sau Loaded / Error, Retry trên SnackBar lỗi, SnackBar lỗi ẩn khi bắt đầu tải bằng Refresh / Retry / đổi loại tiền (không tự ẩn theo thời gian), không tràn ở 500×400 / 300×300 / 300×200, dropdown sát đáy ở 1280×720. Cubit được mock bằng `MockCubit` |
| Widget | `crypto_card_test.dart` | hiện `1 <coin> = <giá>`, giữ nguyên giá placeholder `? EUR` |
| Integration | `test/integration/price_flow_test.dart` | app dựng bằng `init()` thật, chỉ `http.Client` bị thay bằng `MockClient`: mở app thấy giá USD, đổi loại tiền thấy giá mới, bấm Refresh thì thấy giá mới, 429 thì thấy `Too many requests, try again in a minute` và Retry mà không có `429` nào trên màn hình, Retry khi API đã ổn thì thấy giá |
| Integration | `test/integration/currency_picker_flow_test.dart` | F9, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` để app ở trạng thái đang tải: dropdown tắt và hiện loại tiền đang tải khi đổi loại tiền, khi mở app, khi Refresh, khi Retry; bấm vào không mở danh sách; bật lại sau khi tải xong và sau lỗi mạng (vẫn hiện loại tiền vừa lỗi, chọn tiếp được) |
| Integration | `test/integration/stale_error_flow_test.dart` | F10, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` và đếm request: SnackBar lỗi ẩn ngay khi bắt đầu tải bằng Refresh, Retry, đổi loại tiền (đổi loại tiền: một request, màn hình và dropdown kết thúc ở loại tiền mới); tải lại lỗi tiếp thì chỉ còn lỗi mới; bấm Refresh hai lần, Retry rồi Refresh trước khi màn hình kịp vẽ lại, hay bấm Refresh / dropdown khi đang tải đều chỉ có một request; không tải lại thì SnackBar lỗi và Retry vẫn còn sau 60 giây |
| End-to-end | `integration_test/app_test.dart` | `main()` thật trên Windows, API CoinGecko thật, không thay gì: trong 45 giây thẻ BTC hiện `1 BTC = <số> USD` (không khẳng định giá trị); SnackBar lỗi thì đỏ kèm message. Không nằm trong `tool/check.sh`; chạy bằng `fvm flutter test integration_test -d windows` |

```bash
bash tool/check.sh    # format → analyze --fatal-infos → test unit + widget → test integration → độ phủ từng tầng
```

`tool/check.sh` đo độ phủ dòng của `lib/features/*/domain/` và `lib/features/*/data/` thành hai báo cáo, mỗi báo cáo một file lcov và một dòng có nhãn: unit + widget (mọi test trong `test/` trừ `test/integration/`) phải ≥ 90%, integration (`test/integration/`) phải ≥ 70%. Tách ra để integration test chạy qua một nhánh không che được unit test của nhánh đó đã bị xoá. `tool/check_coverage.dart` nhận đường dẫn lcov, nhãn và ngưỡng. File không có trong `lcov.info` chỉ được bỏ qua khi nó chỉ chứa khai báo (abstract interface, hằng `const`); quy tắc ghi ở đầu script.
