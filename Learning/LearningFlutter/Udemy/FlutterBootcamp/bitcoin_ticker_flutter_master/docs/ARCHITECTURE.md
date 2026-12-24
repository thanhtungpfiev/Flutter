# Kiến trúc — bitcoin_ticker

Tài liệu mô tả kiến trúc hiện tại của app `bitcoin_ticker`: các layer, luồng dữ liệu, xử lý lỗi, DI và các quyết định thiết kế. Template chung của repo nằm ở `docs/flutter-clean-architecture-template.md` ở gốc repo; tài liệu này chỉ ghi phần riêng của app.

## 1. Tổng quan

App một màn hình hiển thị giá của **BTC, ETH, LTC** theo một loại tiền pháp định chọn từ dropdown (21 loại, mặc định `USD`). App nhớ loại tiền đã chọn và mở lần sau bằng loại tiền đó (F6).

| Thành phần | Lựa chọn |
| --- | --- |
| Nền tảng | Windows desktop |
| Nguồn dữ liệu | CoinGecko `GET /api/v3/simple/price` (không cần API key) |
| Lưu trữ cục bộ | Một file JSON do app tự đọc, ghi qua `package:file`, ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json`; hiện chỉ lưu loại tiền đã chọn |
| Kiến trúc | Clean Architecture, feature-first (`lib/features/coin_rates`) |
| State management | Một `Cubit`, state sealed |
| Kết quả có lỗi | `Either<Failure, T>` |
| DI | Service locator `sl`, composition root ở `injection_container.dart` |
| Test | 107 test trong cổng `tool/check.sh` (80 unit + widget cho data, domain, cubit, page, widget, formatter; 27 integration); 1 test end-to-end ngoài cổng (`integration_test/`) |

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
| Lưu trữ cục bộ | `file` (dart-lang): `FileSystem` bọc `dart:io`; `LocalFileSystem` khi chạy, `MemoryFileSystem` trong test. Thuần Dart, không phải plugin: trước B08 đã là phụ thuộc bắc cầu nên lock không thêm package, `windows/` và zip phát hành không đổi. Dữ liệu ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json` (mục 7) | 7.0.1 | Loại tiền đã chọn (F6); giá đã lưu (F7, B09) | data, `injection_container.dart` |
| Logging | Chưa có (quyết định có chủ đích, mục 7) | — | — | — |
| Test | `flutter_test` (SDK), `integration_test` (SDK), `bloc_test`, `mocktail` | SDK, SDK, 10.0.2, 1.0.5 | Unit, widget, cubit, mock; end-to-end trên Windows | `test/`, `integration_test/` |
| Lint | `flutter_lints` + chế độ strict của analyzer | 6.0.0 | Phân tích tĩnh | `analysis_options.yaml` |
| Cổng chất lượng | `tool/check.sh`, `tool/check_coverage.dart` | — | Format, analyze, test, độ phủ domain + data ≥ 90% (unit + widget) và ≥ 70% (integration) | `tool/` |
| Đóng gói bản phát hành | `tool/release.sh <phiên bản>` | — | Dừng trước khi build nếu phiên bản lệch `version:` của `pubspec.yaml` hoặc đã có tag `bitcoin_ticker-v<phiên bản>` (bản đã phát hành thì zip không được đổi). Xoá `build/windows/x64/runner/Release/` rồi `flutter build windows --release`, nén thành `dist/bitcoin_ticker-<phiên bản>-windows.zip`, kèm `USER_MANUAL.md` và `RELEASE_NOTES.md` ở gốc; nén bằng `tar.exe` có sẵn của Windows ra file `.partial` rồi mới đổi sang tên thật, nên nén lỗi không để lại zip dở và không mất zip cũ. Không sửa `pubspec.yaml`, không commit, không gắn tag | `tool/` |
| Dịch vụ ngoài | CoinGecko API v3, gói miễn phí | — | Nguồn giá; có giới hạn lượt gọi (HTTP 429) | data |

## 2. Các layer và hướng phụ thuộc

```mermaid
flowchart LR
  APP[main.dart createApp]
  subgraph presentation
    PS[PriceScreen] --> CC[CryptoCard]
    PS --> CU[CoinRatesCubit]
  end
  subgraph domain
    UC[GetCoinRates] --> RI{{CoinRateRepository}}
    GS[GetSelectedCurrency] --> RI
    SS[SaveSelectedCurrency] --> RI
    E[CoinRate]
    K[coin_constants]
  end
  subgraph data
    RP[CoinRateRepositoryImpl] --> DS{{CoinRateRemoteDataSource}}
    RP --> LDS{{CoinRateLocalDataSource}}
    DSI[CoinRateRemoteDataSourceImpl] --> M[CoinRateModel]
    MP[mapper toEntity]
    LDSI[CoinRateLocalDataSourceImpl]
  end
  APP --> GS
  CU --> UC
  CU --> SS
  RP -. implements .-> RI
  DSI -. implements .-> DS
  LDSI -. implements .-> LDS
  DSI --> API[(CoinGecko)]
  LDSI --> FS[("FileSystem<br>%LOCALAPPDATA%\bitcoin_ticker\local_store.json")]
```

- `presentation → domain ← data`. `domain` không import `flutter`, `http`, package lưu trữ, hay bất kỳ thứ gì trong `data`.
- Các khối `{{…}}` là interface (`abstract interface class`). Cubit chỉ biết use case; use case chỉ biết interface repository. `main.dart` là composition root: ngoài `init()`, nó chỉ gọi một use case, `GetSelectedCurrency`, trước `runApp` (mục 3, mục 7).
- `core/` dùng chung cho mọi layer: `Failure`/exception, `UseCase<T, Params>`, typedef `ResultFuture<T>` và `DataMap`.

### Cấu trúc thư mục

```text
lib/
├── main.dart                         # init DI, createApp(): đọc loại tiền đã lưu, BlocProvider, MaterialApp
├── injection_container.dart          # get_it: external (http.Client, FileSystem), _initCoinRates(); đọc LOCALAPPDATA
├── core/
│   ├── error/exceptions.dart         # ServerException, NetworkException, CacheException
│   ├── error/failures.dart           # sealed Failure: ServerFailure, NetworkFailure, CacheFailure
│   ├── usecase/usecase.dart          # UseCase<T, Params>, NoParams
│   └── utils/typedefs.dart           # ResultFuture, ResultVoid, DataMap
└── features/coin_rates/
    ├── domain/
    │   ├── constants/coin_constants.dart   # cryptoList, currenciesList, defaultCurrency
    │   ├── entities/coin_rate.dart
    │   ├── repositories/coin_rate_repository.dart
    │   └── usecases/
    │       ├── get_coin_rates.dart
    │       ├── get_selected_currency.dart  # không nằm trong currenciesList thì defaultCurrency
    │       └── save_selected_currency.dart
    ├── data/
    │   ├── datasources/
    │   │   ├── coin_rate_remote_data_source.dart
    │   │   └── coin_rate_local_data_source.dart  # FileSystem, bitcoin_ticker\local_store.json, khóa selected_currency
    │   ├── models/coin_rate_model.dart
    │   ├── mappers/coin_rate_mapper.dart    # extension CoinRateModelX.toEntity()
    │   └── repositories/coin_rate_repository_impl.dart
    └── presentation/
        ├── cubit/coin_rates_cubit.dart (+ coin_rates_state.dart)
        ├── formatters/price_formatter.dart  # formatPrice: 46,942.50 USD
        ├── pages/price_screen.dart
        └── widgets/crypto_card.dart
```

`test/` mirror đúng cấu trúc trên; fixture JSON ở `test/fixtures/`. Kho lưu trữ trong bộ nhớ là `MemoryFileSystem` của `package:file`, không có bản giả viết tay (mục 7).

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

1. Khi app khởi động, `main()` gọi `init()` rồi `runApp(await createApp())`. `createApp()` gọi `GetSelectedCurrency`, lấy loại tiền đã lưu, rồi dựng `MyApp(startCurrency: …)`; Cubit được tạo và gọi ngay `fetchRates(startCurrency)`, nên khung hình đầu tiên đã là `CoinRatesLoading` của loại tiền lần trước. Runner chỉ hiện cửa sổ khi có khung hình đầu (`SetNextFrameCallback` trong `flutter_window.cpp`): đọc chậm làm cửa sổ hiện muộn, chứ không hiện `USD` rồi mới đổi. Chưa lưu gì, mã không nằm trong `currenciesList` hay đọc lỗi thì `startCurrency` là `defaultCurrency` (sơ đồ dưới, mục 5).
2. Data source đổi ticker (`BTC`) sang id của CoinGecko (`bitcoin`) qua map `coinGeckoIds`, rồi gửi **một request duy nhất** cho cả ba coin.
3. Response được parse theo đúng thứ tự `cryptos`; repository map model → entity bằng extension `toEntity()`.
4. `PriceScreen` hiển thị giá qua `formatPrice` (`1 BTC = 46,942.50 USD`): giữ số thập phân theo từng loại tiền (JPY, IDR không có), có dấu phân cách hàng nghìn, kết thúc bằng mã ISO thay vì ký hiệu vì nhiều currency trùng ký hiệu (`$`, `¥`, `kr`). Khi chưa có dữ liệu (initial / loading / error) hiển thị `? EUR`. Khi đang tải, `AppBar` có thanh tiến trình, nút Refresh và dropdown loại tiền bị tắt (cùng một điều kiện `state is CoinRatesLoading`); dropdown tắt vẫn hiện loại tiền đang tải. Bắt đầu tải thì SnackBar lỗi đang hiện bị ẩn.
5. **Nhớ loại tiền (F6)**: trong `fetchRates`, sau câu chặn của F10, nếu `currency` khác `state.currency` thì Cubit gọi `SaveSelectedCurrency` và không đợi (`unawaited`), rồi mới tải giá. Lưu chậm, lưu trả `Left` hay không bao giờ xong đều không ảnh hưởng lần tải. Refresh, Retry (và timer của F8 sau này) cùng loại tiền nên không ghi; lời gọi bị câu chặn bỏ qua cũng không ghi. Lúc mở app, state ban đầu là `Initial(defaultCurrency)`, nên loại tiền đã lưu mà khác `defaultCurrency` thì được ghi lại một lần, vô hại.

```mermaid
sequenceDiagram
  participant M as main / createApp
  participant G as GetSelectedCurrency
  participant R as CoinRateRepositoryImpl
  participant L as LocalDataSourceImpl
  participant S as FileSystem

  M->>G: call(NoParams)
  G->>R: getSelectedCurrency()
  R->>L: getSelectedCurrency()
  L->>S: exists(), readAsString() của local_store.json
  S-->>L: {"selected_currency": "GBP"}
  L-->>R: "GBP" (chưa có file, hoặc không phải chuỗi: null)
  R-->>G: Right("GBP") (CacheException: Left(CacheFailure))
  G-->>M: Right("GBP") (null, mã lạ, Left: Right(defaultCurrency))
  M->>M: runApp(MyApp(startCurrency: "GBP"))
```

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

### Lưu trữ cục bộ (F6)

Lỗi lưu trữ không bao giờ hiện cho người dùng. Đọc không ra một loại tiền dùng được thì app mở bằng `defaultCurrency`; ghi lỗi thì giá vẫn tải như thường.

| Tình huống | Data source ném | Repository trả | Kết quả |
| --- | --- | --- | --- |
| Chưa lưu gì, hoặc giá trị đã lưu không phải chuỗi (ví dụ `42`) | — (trả `null`) | `Right(null)` | `GetSelectedCurrency` trả `defaultCurrency`; không hiện gì |
| Mã đã lưu không nằm trong `currenciesList` (`XYZ`, `gbp`) | — | `Right('XYZ')` | `GetSelectedCurrency` trả `defaultCurrency`; không hiện gì |
| Đọc lỗi (nội dung không phải JSON object, lỗi IO, không có biến `LOCALAPPDATA`, lỗi không lường trước) | `CacheException('Could not read saved settings')` | `CacheFailure` | `GetSelectedCurrency` trả `defaultCurrency`; không hiện gì |
| Ghi lỗi (không tạo được thư mục, không ghi được file, không có biến `LOCALAPPDATA`) | `CacheException('Could not save settings')` | `CacheFailure` | Cubit bỏ qua kết quả lưu; giá vẫn tải, không hiện gì |

- Data source kiểm kiểu từng bước, không ép `as`: nội dung phải là JSON object, giá trị phải là `String`. File chưa có được nhận ra bằng `exists()`, không bằng kiểu exception: thiếu file thì `dart:io` ném `PathNotFoundException`, còn `MemoryFileSystem` ném `FileSystemException` trần (đã thử với `file` 7.0.1, Dart 3.14.0). Khối `catch` chung chỉ ở ranh giới data source, như data source remote.
- `GetSelectedCurrency` không bao giờ trả `Left`: quy tắc "không dùng được thì `defaultCurrency`" của F6 nằm trọn ở use case này. `createApp()` vẫn phải xử lý `Either` theo kiểu (`getOrElse` về `defaultCurrency`), nhưng nhánh đó không chạy.
- Ghi là ghi đè cả file, không đọc file cũ trước. Vì vậy file hỏng (app bị tắt giữa lúc ghi, ai đó sửa tay sai) chỉ làm một lần mở app dùng `defaultCurrency`; lần chọn loại tiền kế tiếp ghi đè và file lành lại. Mọi lỗi ghi thật đều tới được `CacheException`. App không chủ động sửa hay xoá file hỏng lúc đọc.
- App không có logging (mục 7): lỗi đọc, ghi không để lại dấu vết. Khi nghi lưu không được, xem thẳng file ở mục 1.

## 6. Dependency injection

`init()` trong `injection_container.dart` được `await` trong `main()` trước `runApp`; sau đó `createApp()` lấy `GetSelectedCurrency` qua `sl` để đọc loại tiền mở app.

| Đăng ký | Kiểu | Lý do |
| --- | --- | --- |
| `http.Client` | lazy singleton | dùng chung một connection pool |
| `FileSystem` → `LocalFileSystem` | lazy singleton | Biên ngoài của lưu trữ, như `http.Client`: test gỡ đăng ký và thay bằng `MemoryFileSystem(style: FileSystemStyle.windows)` trước lần dùng đầu |
| `CoinRateRemoteDataSource` → `Impl` | lazy singleton | không có state |
| `CoinRateLocalDataSource` → `Impl(fileSystem, localAppDataPath)` | lazy singleton | không có state. `localAppDataPath` là `Platform.environment['LOCALAPPDATA']`, đọc trong `injection_container.dart`; thiếu biến thì là `null` và mọi lần đọc, ghi thành `CacheException`, app không dừng |
| `CoinRateRepository` → `Impl(remote, local)` | lazy singleton | không có state |
| `GetCoinRates`, `GetSelectedCurrency`, `SaveSelectedCurrency` | lazy singleton | không có state |
| `CoinRatesCubit` | factory | mỗi `BlocProvider` một instance, `BlocProvider` tự `close`; nhận `GetCoinRates` và `SaveSelectedCurrency` |

`sl()` chỉ được gọi ở `injection_container.dart` và `main.dart`. Mọi class khác nhận dependency qua constructor, nên test thay bằng mock mà không cần `get_it`.

Test dựng app bằng `init()` phải thay **cả hai** biên ngoài, `http.Client` và `FileSystem`. Quên thay `FileSystem` thì `createApp()` đọc đĩa thật bằng `dart:io` bên trong `testWidgets`. IO thật không hoàn thành trong vùng FakeAsync của `testWidgets` nếu không bọc `tester.runAsync`, nên bài treo tới timeout và đỏ (đã thử với Flutter 3.50.1), chứ không xanh trong im lặng (TESTING mục 4).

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
| Lưu trữ cục bộ là một file JSON do `CoinRateLocalDataSourceImpl` tự đọc, ghi qua `FileSystem` của `package:file` 7.0.1, ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json` (B08, F6; B09 dùng lại). Không dùng `shared_preferences` | Thứ cần lưu là vài giá trị nhỏ, không nhạy cảm: một mã tiền ở F6, giá theo loại tiền ở F7 (REQUIREMENTS mục 3, Bảo mật). **Vì sao không `shared_preferences`** (đã thử ngày 2026-12-24 trên bản sao tạm của project, `flutter build windows --release`): 2.5.6 kéo `shared_preferences_android` 2.5.5, gói này phụ thuộc `jni` 1.3.0, một FFI plugin có khai báo `windows`. Flutter đưa mọi FFI plugin trong cây phụ thuộc vào `FLUTTER_FFI_PLUGIN_LIST` của `windows/flutter/generated_plugins.cmake`. CMake của `jni` chỉ dựng DLL khi `find_package(JNI)` tìm thấy JDK: máy này có `jdk-11` nên bản Release có thêm `dartjni.dll` (62 KB, nạp thẳng `jvm.dll`); máy build không có JDK thì không có DLL đó. App không bao giờ nạp DLL này, vì mã Dart của `jni` chỉ được đăng ký trên Android. Kết quả là một file chết, và nội dung zip phát hành phụ thuộc máy build. `path_provider_android` 2.3.2 cũng đã chuyển sang `jni`, nên đây là hướng chung của `flutter/packages`, không riêng một gói. Trên Windows, phần việc thật của package chỉ là `json.encode` rồi ghi file vào thư mục của `path_provider_windows`. Tự làm phần đó tốn vài chục dòng, và tránh được 19 package mới trong lock, IO đồng bộ trên isolate UI, lỗi ghi bị nuốt bằng `debugPrint`, và file hỏng chặn mọi lần ghi sau (mã nguồn `shared_preferences_windows` 2.4.1). **Vì sao `package:file`**: dart-lang, BSD-3, thuần Dart, trước B08 đã nằm trong lock, nên không thêm package nào. `MemoryFileSystem` là kho trong bộ nhớ cho unit và integration test, và IO của nó hoàn thành trong `testWidgets`; IO thật thì không (mục 6; dòng `MemoryFileSystem` bên dưới). **Vì sao `%LOCALAPPDATA%`** chứ không `%APPDATA%`: dữ liệu chỉ thuộc máy này (REQUIREMENTS mục 1: không đồng bộ giữa các máy), giá đã lưu của F7 là cache, và thư mục Local không đi theo roaming profile. Chỗ lưu không phụ thuộc `Runner.rc`. **Hệ quả**: lưu trữ chỉ chạy trên Windows, đúng phạm vi (mục 8, dòng Web). Ghi đè cả file, không qua file tạm, nên app bị tắt giữa lúc ghi thì mất giá trị đang ghi một lần (mục 5). Đóng app ngay sau khi chọn có thể mất lần lưu cuối, vì Cubit không đợi việc lưu | (a) `shared_preferences` 2.5.6 nguyên bản: zip phát hành phụ thuộc máy build như trên, và phải nhận một `windows/flutter/generated_plugins.cmake` sinh lại có `jni`. (b) Ghim `shared_preferences_android: ">=2.4.28 <2.5.0"`, bản cuối chưa dùng `jni`, thỏa `^2.3.4` của 2.5.6 nên không cần `dependency_overrides`. Đã build thử: `windows/` không đổi, bản Release đúng 4 file như trước. Bị loại vì đặt một ràng buộc lên gói Android trong app chỉ chạy Windows, giữ app ở `shared_preferences` cũ mà không báo khi bản mới đòi `jni`, vẫn thêm 17 package (kể cả build hook của `objective_c`), và giữ mọi điểm yếu của bản Windows. (c) Phụ thuộc thẳng `shared_preferences_windows`: tài liệu Flutter nói gói cài đặt nền tảng không được app dùng trực tiếp trừ khi cần API riêng của nền tảng; app phải gọi `SharedPreferencesAsyncPlatform` của tầng interface; bản cuối phát hành 2024-08; vẫn giữ các điểm yếu trên. `path_provider` để lấy thư mục: kéo `path_provider_android` (`jni`) như (a). `dart:io` trần, không qua `package:file`: mọi integration test phải bọc lần mở app trong `runAsync`, và đợi lần lưu không đợi bằng thời gian thật. Hive, Isar, SQLite: một cơ sở dữ liệu với vòng đời mở, đóng riêng cho vài chục giá trị; Isar và SQLite còn thêm thư viện native. Ghi qua file tạm rồi `rename`: chưa cần cho dữ liệu mất được (một thiết lập, một cache), và hai lần ghi chồng nhau lại tranh nhau file tạm |
| Loại tiền đã chọn đi qua `CoinRateRepository` có sẵn; một `CoinRateLocalDataSource` cho cả F6 và F7 | Một feature, một màn hình, và loại tiền đã chọn là tham số của chính việc xem giá. B09 cần local data source trong `CoinRateRepositoryImpl` để lưu giá, nên constructor `(remote, local)` có từ B08 được dùng lại. Quy tắc "không nằm trong `currenciesList` thì `defaultCurrency`" là luật của F6, nên nằm ở `GetSelectedCurrency` (domain); data source chỉ kiểm kiểu. Đọc lỗi cũng quy về `defaultCurrency` ở đó, nên use case không trả `Left` và quy tắc chỉ có một chỗ. `CacheException` và `CacheFailure` vào `core/error/` như template. Khi nào tách: mục 8 | `SettingsRepository` riêng: thêm interface, cài đặt, data source, đăng ký DI và test cho một chuỗi, mà B09 vẫn phải thêm local data source vào `CoinRateRepositoryImpl`, thành hai data source trên cùng một kho. Use case trả `Left` khi đọc lỗi để `createApp()` tự đổi sang `defaultCurrency`: quy tắc fallback nằm ở hai nơi |
| Đọc loại tiền đã lưu trước `runApp`: `createApp()` trong `main.dart` gọi `GetSelectedCurrency` | Khung hình đầu đã là loại tiền lần trước (ST-F6-01), mà runner chỉ hiện cửa sổ ở khung hình đầu. `main.dart` là composition root, được gọi `sl()`; Cubit vẫn chỉ gọi use case. Integration test dựng app bằng chính `createApp()`, nên đường mở app thật có test. Hệ quả: cửa sổ hiện sau một lần đọc file nhỏ. IO của `dart:io` là bất đồng bộ nên không chặn isolate UI | Cubit tự đọc sau khi màn hình mở: khung đầu hiện `USD` rồi mới đổi. State "đang đọc thiết lập" hoặc `FutureBuilder` trong `MyApp`: thêm một state, một khung hình trống và widget test cho một lần đọc. Đọc trong `init()` rồi đăng ký giá trị vào `get_it`: đưa luật nghiệp vụ và xử lý `Either` vào DI. Truyền loại tiền vào state ban đầu của Cubit (`registerFactoryParam`): thêm tham số DI chỉ để bỏ một lần ghi lại vô hại |
| Lưu không chặn, lỗi lưu trữ không lên UI: Cubit gọi `SaveSelectedCurrency` bằng `unawaited` và bỏ qua kết quả | F6: lưu thất bại không chặn việc xem giá. Người dùng không làm được gì với một lỗi ghi thiết lập, còn lỗi tải giá đã có SnackBar riêng. Data source bắt mọi lỗi và đổi sang `CacheException`, repository đổi sang `Left`, nên future không đợi đó không bao giờ ném. Hệ quả: lỗi lưu không có dấu vết (dòng "Không có logging service" ở trên, mục 5); đóng app ngay sau khi chọn có thể mất lần lưu cuối | `await` việc lưu trước khi tải: lưu chậm làm giá chậm theo. SnackBar khi lưu lỗi: nhiễu, và không có hành động nào cho người dùng |
| Use case có đúng một tham số kiểu có sẵn so sánh theo giá trị thì nhận thẳng giá trị: `SaveSelectedCurrency implements UseCase<Unit, String>`. Lệch template của repo ("Equatable Params") | `String` đã so sánh theo giá trị, và `mocktail` có sẵn giá trị dự phòng cho `String` khi dùng `any()`, nên lớp `Params` một trường không thêm gì cho test hay cho kiểu. Mục đích của template, cấm `dynamic` và tham số nullable, vẫn giữ. Quy tắc ở CONVENTIONS mục 2 | `SaveSelectedCurrencyParams(currency)`: thêm một lớp `Equatable` và phần test của nó cho một trường |
| Kho lưu trữ trong test là `MemoryFileSystem(style: FileSystemStyle.windows)`, thay `FileSystem` qua constructor (unit) hoặc qua `sl` (integration). Một unit test của data source chạy trên đĩa thật, trong thư mục tạm, bằng `test()` | Thay được qua `sl` như `MockClient`, nên integration test chạy cài đặt thật của data source (TESTING mục 1: chỉ thay biên ngoài). Giả lỗi bằng chính file system, không cần bản giả viết tay: đọc lỗi là nội dung không phải JSON object; ghi lỗi là thư mục `bitcoin_ticker` là một file. Kiểu Windows để đường dẫn `C:\...` lấy từ `LOCALAPPDATA` thật dùng được nguyên, mà không đụng đĩa. Đã thử trong `testWidgets`: IO của `MemoryFileSystem` hoàn thành, IO thật treo tới timeout nếu không có `runAsync`. `MemoryFileSystem` khác `dart:io` ít nhất ở kiểu exception khi thiếu file (mục 5), nên có một bài trên đĩa thật để bắt chỗ lệch. Bài đó dùng `test()`, vì trong `testWidgets` IO thật không hoàn thành | Bản giả viết tay của interface `CoinRateLocalDataSource` cho integration test: bỏ qua cài đặt thật, trái TESTING mục 1. Chỉ dùng thư mục tạm trên đĩa thật: integration test phải `runAsync` và đợi bằng thời gian thật, trái TESTING mục 4 (không đọc ghi đĩa thật, không chờ thời gian thật) |

## 8. Mở rộng

| Muốn | Sửa ở đâu |
| --- | --- |
| Thêm coin | `cryptoList` (domain) **và** `coinGeckoIds` (data source) — hai nơi phải khớp; test `knows the CoinGecko id of every coin the app shows` báo đỏ nếu quên nơi thứ hai |
| Thêm currency | `currenciesList`; gọi thử `/simple/price` với loại tiền đó để chắc CoinGecko trả giá. Đo chuỗi giá BTC của loại tiền mới theo quy tắc ở dòng "Cửa sổ tối thiểu" của mục 7. Nếu nó dài hơn `1 BTC = 99,999,999.99 RUB` thì đổi fixture của nhóm F11 trong `price_screen_test.dart` và fixture RUB trong `test/integration/min_window_size_flow_test.dart`, rồi nới `kMinClientWidth` |
| Đổi nhà cung cấp giá | Viết `CoinRateRemoteDataSource` mới, đổi đăng ký trong `injection_container.dart`; domain và presentation không đổi |
| Thêm cache / retry | Cache: thêm hàm vào `CoinRateLocalDataSource` có sẵn, thêm khoá vào cùng file `local_store.json`, khóa đặt trong data source. Từ lúc file có hơn một khoá (B09), ghi phải là đọc, sửa rồi ghi cả file (file hỏng thì coi như rỗng), và các lần ghi phải chạy lần lượt trong data source; nếu không, hai lần ghi chồng nhau xoá khoá của nhau. Retry: bọc data source remote (decorator). Cubit không đổi |
| Lưu thêm một thiết lập không thuộc việc xem giá (theme, ngôn ngữ…), hoặc feature thứ hai cần loại tiền đã chọn | Tách thiết lập ra repository riêng (ví dụ `SettingsRepository` trong `lib/features/settings/` hoặc `core/`), chuyển `getSelectedCurrency`/`saveSelectedCurrency` sang đó, và ghi một dòng ở mục 7. Trước lúc đó giữ trong `CoinRateRepository` (mục 7) |
| Đổi tên thư mục hoặc file lưu (`bitcoin_ticker\local_store.json`, trong data source) | Đổi là đổi chỗ lưu: người dùng mất loại tiền đã chọn (và giá đã lưu từ B09) một lần. Ghi vào CHANGELOG và USER_MANUAL, sửa đường dẫn ở mục 1 |
| Thêm một package (hoặc nâng một package đang có) | Sau `fvm flutter pub get`, `git status windows/` phải sạch. Nếu `windows/flutter/generated_plugins.cmake` đổi thì có plugin native, kể cả FFI plugin bắc cầu, sẽ được build vào bản phát hành: dừng lại, đó là quyết định kiến trúc (CONVENTIONS mục 5; ví dụ `jni` ở dòng lưu trữ của mục 7) |
| Thêm nền tảng Web | Bỏ `dart:io` (`SocketException`) khỏi data source remote; `ClientException` đã đủ để nhận lỗi mạng. Lưu trữ cục bộ dựa trên file và `LOCALAPPDATA`, nên Web (và mọi nền tảng ngoài Windows) cần một cài đặt `CoinRateLocalDataSource` khác; domain và presentation không đổi |

## 9. Testing

| Layer | File test | Kiểm tra |
| --- | --- | --- |
| Data source | `coin_rate_remote_data_source_test.dart` | `cryptoList` khớp `coinGeckoIds`, một request cho mọi coin + đúng thứ tự, coin không hỗ trợ, 429, non-200, 6 kiểu response 200 không dùng được, lỗi không lường trước, lỗi mạng (`ClientException`, `SocketException` trần), timeout |
| Data source (local) | `coin_rate_local_data_source_test.dart` | `MemoryFileSystem(style: FileSystemStyle.windows)`: lưu rồi đọc lại; chưa lưu thì `null`; giá trị không phải chuỗi thì `null`; đọc lỗi (không phải JSON, JSON không phải object, thiếu `LOCALAPPDATA`) và ghi lỗi (thư mục `bitcoin_ticker` là một file, thiếu `LOCALAPPDATA`) ném `CacheException` kèm message; lưu đè được file hỏng. Một bài trên đĩa thật trong thư mục tạm, viết bằng `test()` |
| Model | `coin_rate_model_test.dart` | `fromJson` (cả số nguyên), `toJson` |
| Mapper | `coin_rate_mapper_test.dart` | `toEntity()` giữ nguyên `crypto`, `currency`, `rate` |
| Repository | `coin_rate_repository_impl_test.dart` | map entity, `NetworkException` → `NetworkFailure`, `ServerException` → `ServerFailure`; đọc, lưu loại tiền qua local data source, `CacheException` → `CacheFailure` khi đọc và khi lưu |
| Use case | `get_coin_rates_test.dart` | chuyển tiếp sang repository |
| Use case | `get_selected_currency_test.dart` | mã đã lưu nằm trong `currenciesList` thì dùng mã đó; chưa lưu, mã lạ (`XYZ`), chữ thường (`gbp`), đọc lỗi thì `defaultCurrency` |
| Use case | `save_selected_currency_test.dart` | chuyển loại tiền sang repository |
| Cubit | `coin_rates_cubit_test.dart` | state ban đầu, loading → loaded / error, bỏ qua lời gọi khi đang tải (use case một lần), tải lại được sau lỗi, không `emit` khi response về sau lúc Cubit đã đóng; F6: lưu khi bắt đầu tải một loại tiền khác, không lưu khi tải lại cùng loại tiền, giá vẫn hiện khi lưu trả `Left` hoặc chưa bao giờ xong |
| Formatter | `price_formatter_test.dart` | thập phân, phân cách hàng nghìn, JPY không thập phân, currency trùng ký hiệu vẫn phân biệt được |
| Page | `price_screen_test.dart` | giá đã format, `?` khi chưa có giá, thanh tiến trình khi loading, nút Refresh (tắt khi loading), dropdown tắt khi loading (xám, vẫn hiện loại tiền đang tải, không mở được), bật lại sau Loaded / Error, Retry trên SnackBar lỗi, SnackBar lỗi ẩn khi bắt đầu tải bằng Refresh / Retry / đổi loại tiền (không tự ẩn theo thời gian), không tràn ở 500×400 / 300×300 / 300×200, dropdown sát đáy ở 1280×720; ở đúng cỡ tối thiểu đọc từ runner, font Segoe UI: không cuộn, chuỗi giá dài nhất trên một dòng, dropdown chọn được. Cubit được mock bằng `MockCubit` |
| Widget | `crypto_card_test.dart` | hiện `1 <coin> = <giá>`, giữ nguyên giá placeholder `? EUR` |
| Integration | `test/integration/price_flow_test.dart` | app dựng bằng `init()` thật và `createApp()`, chỉ `http.Client` bị thay bằng `MockClient` và `FileSystem` bằng `MemoryFileSystem` (như mọi bài integration): mở app thấy giá USD, đổi loại tiền thấy giá mới, bấm Refresh thì thấy giá mới, 429 thì thấy `Too many requests, try again in a minute` và Retry mà không có `429` nào trên màn hình, Retry khi API đã ổn thì thấy giá |
| Integration | `test/integration/currency_picker_flow_test.dart` | F9, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` để app ở trạng thái đang tải: dropdown tắt và hiện loại tiền đang tải khi đổi loại tiền, khi mở app, khi Refresh, khi Retry; bấm vào không mở danh sách; bật lại sau khi tải xong và sau lỗi mạng (vẫn hiện loại tiền vừa lỗi, chọn tiếp được) |
| Integration | `test/integration/stale_error_flow_test.dart` | F10, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` và đếm request: SnackBar lỗi ẩn ngay khi bắt đầu tải bằng Refresh, Retry, đổi loại tiền (đổi loại tiền: một request, màn hình và dropdown kết thúc ở loại tiền mới); tải lại lỗi tiếp thì chỉ còn lỗi mới; bấm Refresh hai lần, Retry rồi Refresh trước khi màn hình kịp vẽ lại, hay bấm Refresh / dropdown khi đang tải đều chỉ có một request; không tải lại thì SnackBar lỗi và Retry vẫn còn sau 60 giây |
| Integration | `test/integration/min_window_size_flow_test.dart` | F11, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` trả giá theo loại tiền và ghi lại request; cỡ cửa sổ tối thiểu đọc từ hằng trong `windows/runner/flutter_window.cpp`, đo bằng Segoe UI trên nền Windows: ở cỡ đó, khi mở app, sau khi chọn `RUB` (BTC `99,999,999.99`) và `IDR`, ba dòng giá trọn trên một dòng trong cửa sổ, dropdown trong cửa sổ, không phần nào cuộn được; mở dropdown và chọn `RON` thì có đúng một request `ron` và thấy giá `RON`; ở 1280×720 và 1920×1080 thẻ ở trên, dropdown sát đáy, không cuộn |
| Integration | `test/integration/remember_currency_flow_test.dart` | F6, viết từ REQUIREMENTS (`tester`); `init()` thật, một `MemoryFileSystem` giữ qua các lần "mở lại app" (`sl.reset()`, `init()`, thay lại biên ngoài, `createApp()`): lần đầu mở là `USD`; chọn `SGD` rồi mở lại thì dropdown và ba thẻ là `SGD`, chỉ một request `sgd`, vẫn nhớ qua nhiều lần mở lại, nhớ lần chọn cuối, nhớ cả loại tiền chọn lúc mất mạng; file có `GBP` thì khung hình đầu đã là `GBP`, không hiện `USD`; file có mã lạ, chữ thường, chuỗi rỗng, số, thiếu khoá, mảng, `null`, không phải JSON, cụt, rỗng, hay thư mục `bitcoin_ticker` là một file thì mở bằng `USD` có giá, không SnackBar; chọn mới thì ghi đè file hỏng; không ghi được thì giá loại tiền mới vẫn hiện, không SnackBar, Refresh và chọn tiếp vẫn chạy, mở lại là `USD` |
| End-to-end | `integration_test/app_test.dart` | `main()` thật trên Windows, API CoinGecko thật, không thay gì: trong 45 giây thẻ BTC hiện `1 BTC = <số> <mã>` với mã bất kỳ trong `currenciesList`, vì máy có thể đã lưu loại tiền khác (không khẳng định giá trị); SnackBar lỗi thì đỏ kèm message. Không nằm trong `tool/check.sh`; chạy bằng `fvm flutter test integration_test -d windows` |

```bash
bash tool/check.sh    # format → analyze --fatal-infos → test unit + widget (tuần tự) → test integration → độ phủ từng tầng
```

`tool/check.sh` đo độ phủ dòng của `lib/features/*/domain/` và `lib/features/*/data/` thành hai báo cáo, mỗi báo cáo một file lcov và một dòng có nhãn: unit + widget (mọi test trong `test/` trừ `test/integration/`) phải ≥ 90%, integration (`test/integration/`) phải ≥ 70%. Tách ra để integration test chạy qua một nhánh không che được unit test của nhánh đó đã bị xoá. `tool/check_coverage.dart` nhận đường dẫn lcov (tuyệt đối hoặc tính từ gốc project), nhãn không rỗng và ngưỡng là số từ 0 tới 100; tham số sai thì thoát mã 64. File không có trong file lcov của báo cáo chỉ được bỏ qua khi nó chỉ chứa khai báo (abstract interface, hằng `const`); quy tắc ghi ở đầu script.
