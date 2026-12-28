# Kiến trúc — bitcoin_ticker

Tài liệu mô tả kiến trúc hiện tại của app `bitcoin_ticker`: các layer, luồng dữ liệu, xử lý lỗi, DI và các quyết định thiết kế. Template chung của repo nằm ở `docs/flutter-clean-architecture-template.md` ở gốc repo; tài liệu này chỉ ghi phần riêng của app.

## 1. Tổng quan

App một màn hình hiển thị giá của **BTC, ETH, LTC** theo một loại tiền pháp định chọn từ bảng chọn loại tiền (21 loại, mặc định `USD`). App nhớ loại tiền đã chọn và mở lần sau bằng loại tiền đó (F6). App lưu giá tải được gần nhất của từng loại tiền, và hiện nó trong lúc chờ giá mới hoặc khi tải lỗi (F7). Thẻ có giá thì trên thanh đáy luôn có nhãn ghi giá đó được tải lúc nào, tới giây và kèm múi giờ (F12). Khi đang mở, app tự tải lại giá mỗi 60 giây (F8). Mỗi lần mở app ghi một file log chẩn đoán, chỉ nằm trên máy (F15).

| Thành phần | Lựa chọn |
| --- | --- |
| Nền tảng | Windows desktop |
| Nguồn dữ liệu | CoinGecko `GET /api/v3/simple/price` (không cần API key) |
| Lưu trữ cục bộ | Một file JSON do app tự đọc, ghi qua `package:file`, ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json`; lưu loại tiền đã chọn (F6) và giá tải được gần nhất của từng loại tiền (F7) |
| Log chẩn đoán | File văn bản do `AppLogger` tự ghi, cũng qua `package:file`, ở `%LOCALAPPDATA%\bitcoin_ticker\logs\YYYY-MM-DD_HHmmss.log`; mỗi file tối đa 10 MB, tổng 50 MB, giữ 5 ngày có log (F15) |
| Kiến trúc | Clean Architecture, feature-first (`lib/features/coin_rates`) |
| State management | Một `Cubit`, state sealed; Cubit giữ timer tự làm mới (F8) |
| Kết quả có lỗi | `Either<Failure, T>` |
| DI | Service locator `sl`, composition root ở `injection_container.dart` |
| Test | 731 test trong cổng `tool/check.sh` (424 unit + widget cho data, domain, cubit, page, widget, formatter, log, phiên bản app, nối lỗi không ai bắt trong `main()`, tiêu đề cửa sổ; 307 integration); 1 test end-to-end ngoài cổng (`integration_test/`) |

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
| HTTP | `http` | 1.7.0 | Gọi CoinGecko, huỷ request quá timeout bằng `AbortableRequest` (`pubspec.yaml` đòi `^1.7.0`, mục 7); `MockClient` trong test | data |
| Định dạng số và giờ | `intl` | 0.20.3 | `NumberFormat.currency` cho giá, `DateFormat` cho giờ tải giá | presentation |
| Lưu trữ cục bộ | `file` (dart-lang): `FileSystem` bọc `dart:io`; `LocalFileSystem` khi chạy, `MemoryFileSystem` trong test. Thuần Dart, không phải plugin: trước B08 đã là phụ thuộc bắc cầu nên lock không thêm package, `windows/` và zip phát hành không đổi. Dữ liệu ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json` (mục 7) | 7.0.1 | Loại tiền đã chọn (F6); giá đã lưu (F7, B09); file log (F15) | data, `core/logging/`, `injection_container.dart` |
| Logging | Tự viết trong `lib/core/logging/`, không dùng package (mục 7); phiên bản app ghi trong log lấy từ `appBuildName`, `appBuildNumber` của Flutter SDK | — | Log chẩn đoán ra file (F15): lần mở app, lỗi không ai bắt | core, `injection_container.dart`, `main.dart` |
| Test | `flutter_test` (SDK), `integration_test` (SDK), `bloc_test`, `mocktail` | SDK, SDK, 10.0.2, 1.0.5 | Unit, widget, cubit, mock; end-to-end trên Windows | `test/`, `integration_test/` |
| Lint | `flutter_lints` + chế độ strict của analyzer | 6.0.0 | Phân tích tĩnh | `analysis_options.yaml` |
| Cổng chất lượng | `tool/check.sh`, `tool/check_coverage.dart` | — | Format, analyze, test, độ phủ domain + data ≥ 90% (unit + widget) và ≥ 70% (integration) | `tool/` |
| Đóng gói bản phát hành | `tool/release.sh <phiên bản>` | — | Dừng trước khi build nếu phiên bản lệch `version:` của `pubspec.yaml` hoặc đã có tag `bitcoin_ticker-v<phiên bản>` (bản đã phát hành thì zip không được đổi), hoặc không kiểm tra được tag (`cannot check git tags`: không phải repo git, `dubious ownership`, không có `git` trên PATH). Xoá `build/windows/x64/runner/Release/` rồi `flutter build windows --release`, nén thành `dist/bitcoin_ticker-<phiên bản>-windows.zip`, kèm `USER_MANUAL.md` và `RELEASE_NOTES.md` ở gốc; nén bằng `tar.exe` có sẵn của Windows ra file `.partial` rồi mới đổi sang tên thật, nên nén lỗi không để lại zip dở và không mất zip cũ. Không sửa `pubspec.yaml`, không commit, không gắn tag | `tool/` |
| Dịch vụ ngoài | CoinGecko API v3, gói miễn phí | — | Nguồn giá; có giới hạn lượt gọi (HTTP 429) | data |

## 2. Các layer và hướng phụ thuộc

```mermaid
flowchart LR
  APP[main.dart createApp]
  subgraph logging ["core/logging"]
    UE[logUncaughtErrors] --> AL[AppLogger] --> LW[LogFileWriter]
  end
  subgraph presentation
    PS[PriceScreen] --> CC[CryptoCard]
    PS --> BB[BottomBar] --> GP[GlassPanel]
    PS --> EN[ErrorNotice] --> GP
    PS --> CP[CurrencyPanel] --> GP
    PS --> CU[CoinRatesCubit]
  end
  subgraph domain
    UC[GetCoinRates] --> RI{{CoinRateRepository}}
    GS[GetSelectedCurrency] --> RI
    SS[SaveSelectedCurrency] --> RI
    GR[GetSavedCoinRates] --> RI
    SN[CoinRatesSnapshot] --> E[CoinRate]
    K[coin_constants]
  end
  subgraph data
    RP[CoinRateRepositoryImpl] --> DS{{CoinRateRemoteDataSource}}
    RP --> LDS{{CoinRateLocalDataSource}}
    DSI[CoinRateRemoteDataSourceImpl] --> M[CoinRateModel]
    MP[mapper toEntity]
    LDSI[CoinRateLocalDataSourceImpl] --> SM[CoinRatesSnapshotModel]
    SM --> M
  end
  APP --> GS
  APP --> UE
  APP --> AL
  CU --> UC
  CU --> SS
  CU --> GR
  RP -. implements .-> RI
  DSI -. implements .-> DS
  LDSI -. implements .-> LDS
  DSI --> API[(CoinGecko)]
  LDSI --> FS[("FileSystem<br>%LOCALAPPDATA%\bitcoin_ticker\local_store.json")]
  LW --> LFS[("FileSystem<br>%LOCALAPPDATA%\bitcoin_ticker\logs\*.log")]
```

- `presentation → domain ← data`. `domain` không import `flutter`, `http`, package lưu trữ, hay bất kỳ thứ gì trong `data`.
- Các khối `{{…}}` là interface (`abstract interface class`). Cubit chỉ biết use case; use case chỉ biết interface repository. `main.dart` là composition root: ngoài `init()`, nó chỉ gọi một use case, `GetSelectedCurrency`, trước `runApp` (mục 3, mục 7).
- `core/` dùng chung cho mọi layer: `Failure`/exception, `UseCase<T, Params>`, typedef `ResultFuture<T>`, `DataMap` và `Clock` (đồng hồ tiêm vào, mục 7), `machineGmtOffsetAt`, và `AppLogger` (F15).
- `core/logging/` là phần duy nhất của `core/` biết tới file, nên `domain` không import nó; `presentation` và `data` thì được. Chỉ `uncaught_errors.dart` trong đó import `flutter`.

### Cấu trúc thư mục

```text
lib/
├── main.dart                         # init DI, logUncaughtErrors(), createApp(): AppLogger.start(), đọc loại tiền đã lưu, BlocProvider, MaterialApp
├── injection_container.dart          # get_it: external (http.Client, FileSystem, Clock), AppLogger, _initCoinRates(); đọc LOCALAPPDATA; appVersion
├── core/
│   ├── error/exceptions.dart         # ServerException, NetworkException, CacheException
│   ├── error/failures.dart           # sealed Failure: ServerFailure, NetworkFailure, CacheFailure
│   ├── logging/                      # log chẩn đoán (F15)
│   │   ├── app_logger.dart           # AppLogger: lớp duy nhất nơi khác dùng; lọc mức, thay đường dẫn, dựng nội dung
│   │   ├── log_entry.dart            # LogLevel, một sự kiện đã thành byte UTF-8
│   │   ├── log_file_writer.dart      # LogFileWriter: hàng đợi, sang file mới, giữ 5 ngày, tối đa 50 MB
│   │   └── uncaught_errors.dart      # logUncaughtErrors: FlutterError.onError, PlatformDispatcher.onError
│   ├── usecase/usecase.dart          # UseCase<T, Params>, NoParams
│   ├── utils/gmt_offset.dart         # machineGmtOffsetAt: múi giờ của máy tại một thời điểm
│   └── utils/typedefs.dart           # ResultFuture, ResultVoid, DataMap, Clock
└── features/coin_rates/
    ├── domain/
    │   ├── constants/coin_constants.dart   # cryptoList, currenciesList, defaultCurrency
    │   ├── entities/
    │   │   ├── coin_rate.dart
    │   │   └── coin_rates_snapshot.dart    # giá ba coin + loadedAt (UTC)
    │   ├── repositories/coin_rate_repository.dart
    │   └── usecases/
    │       ├── get_coin_rates.dart
    │       ├── get_saved_coin_rates.dart   # dùng lại GetCoinRatesParams
    │       ├── get_selected_currency.dart  # không nằm trong currenciesList thì defaultCurrency
    │       └── save_selected_currency.dart
    ├── data/
    │   ├── datasources/
    │   │   ├── coin_rate_remote_data_source.dart
    │   │   └── coin_rate_local_data_source.dart  # FileSystem, bitcoin_ticker\local_store.json, khóa selected_currency và rates; hàng đợi
    │   ├── models/coin_rate_model.dart, coin_rates_snapshot_model.dart
    │   ├── mappers/coin_rate_mapper.dart    # extension toEntity() cho cả hai model
    │   └── repositories/coin_rate_repository_impl.dart
    └── presentation/
        ├── cubit/coin_rates_cubit.dart (+ coin_rates_state.dart)  # fetchRates, timer tự làm mới (F8)
        ├── formatters/price_formatter.dart  # formatPrice: 46,942.50
        ├── formatters/load_time_formatter.dart   # formatPricesFrom: nhãn giờ theo múi giờ của máy
        ├── pages/price_screen.dart
        └── widgets/
            ├── crypto_card.dart          # thẻ giá: bốn kiểu bố cục (CryptoCardLayout), bảng tên, ký hiệu, màu của từng coin
            ├── bottom_bar.dart           # thanh đáy: nút loại tiền, nhãn giờ, Refresh, tiến trình (F13)
            ├── currency_panel.dart       # bảng 21 loại tiền: đi phím, chọn, khoá (F13)
            ├── error_notice.dart         # thông báo lỗi có Retry (F13)
            ├── glass_panel.dart          # công thức kính duy nhất và vòng focus (F13)
            └── dracula_colors.dart       # nơi duy nhất có mã màu (F13)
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
  Note over R: loadedAt = now() đổi sang UTC, lưu vào file mà không đợi (F7)
  R-->>UC: Right(CoinRatesSnapshot)
  UC-->>C: Right(...)
  C-->>PS: CoinRatesLoaded(EUR, snapshot)
```

1. Khi app khởi động, `main()` gọi `init()`, nối chỗ nhận lỗi không ai bắt vào log (`logUncaughtErrors`), rồi `runApp(await createApp())`. `createApp()` báo `AppLogger` app vừa mở (`start()`, không đợi; bước 8), gọi `GetSelectedCurrency`, lấy loại tiền đã lưu, rồi dựng `MyApp(startCurrency: …)`; Cubit được tạo và gọi ngay `fetchRates(startCurrency)`, nên khung hình đầu tiên đã là `CoinRatesLoading` của loại tiền lần trước. Runner chỉ hiện cửa sổ khi có khung hình đầu (`SetNextFrameCallback` trong `flutter_window.cpp`): đọc chậm làm cửa sổ hiện muộn, chứ không hiện `USD` rồi mới đổi. Chưa lưu gì, mã không nằm trong `currenciesList` hay đọc lỗi thì `startCurrency` là `defaultCurrency` (sơ đồ dưới, mục 5).
2. Data source đổi ticker (`BTC`) sang id của CoinGecko (`bitcoin`) qua map `coinGeckoIds`, rồi gửi **một request duy nhất** cho cả ba coin.
3. Response được parse theo đúng thứ tự `cryptos`; repository map model → entity bằng extension `toEntity()`, gắn giờ tải lấy từ `Clock` thành `CoinRatesSnapshot`, gọi lưu mà không đợi, rồi trả giá ngay.
4. `PriceScreen` hiển thị giá qua `formatPrice` (`46,942.50`): giữ số thập phân theo từng loại tiền (JPY, IDR không có), có dấu phân cách hàng nghìn. Thẻ (`CryptoCard`) hiện tên coin, mã, giá và mã loại tiền thành bốn chữ riêng; dùng mã ISO thay vì ký hiệu vì nhiều currency trùng ký hiệu (`$`, `¥`, `kr`). State nào không mang giá (`snapshot` là `null`, mục 4) thì hiển thị `?` ở chỗ của giá. Khi đang tải, thanh đáy (`BottomBar`) có thanh tiến trình, nút Refresh và nút loại tiền bị tắt và mờ đi (cùng một điều kiện `state is CoinRatesLoading`); nút tắt vẫn hiện loại tiền đang tải. Bắt đầu tải, kể cả lần tự làm mới (bước 7), thì thông báo lỗi không còn được dựng. Bấm nút loại tiền thì `PriceScreen` mở `CurrencyPanel`: một lớp nổi của `OverlayPortal` gắn vào thanh đáy, nên bảng đi theo thanh và thẻ không đổi chiều cao; `_panel.isShowing` là nguồn duy nhất cho "bảng đang mở". Dưới bảng là một `GestureDetector` trong suốt phủ cả cửa sổ, nên bấm ra ngoài, kể cả lên chính nút, chỉ đóng bảng; không dùng `ModalBarrier` vì nó giấu thanh đáy, và cả bảng treo vào đó, khỏi trình đọc màn hình; `_AroundBar` cắt bóng của bảng khỏi thanh đáy. Bảng mở thì thông báo lỗi giữ chỗ nhưng không vẽ, không bấm được, trình đọc màn hình bỏ qua. Chọn một mã đóng bảng rồi gọi `fetchRates`; nếu Cubit đang tải (tự làm mới lúc bảng mở) thì các mã mờ, không chọn được và bảng ở lại.
5. **Nhớ loại tiền (F6)**: trong `fetchRates`, sau câu chặn của F10, nếu `currency` khác `state.currency` thì Cubit gọi `SaveSelectedCurrency` và không đợi (`unawaited`), rồi mới tải giá. Lưu chậm hay lưu trả `Left` không ảnh hưởng lần tải; ngoại lệ duy nhất là ổ đĩa treo, xem bước 6. Refresh, Retry và lần tự làm mới (bước 7) cùng loại tiền nên không ghi; lời gọi bị câu chặn bỏ qua cũng không ghi. Lúc mở app, state ban đầu là `Initial(defaultCurrency)`, nên loại tiền đã lưu mà khác `defaultCurrency` thì được ghi lại một lần, vô hại.
6. **Giá đã lưu (F7)**: bắt đầu tải mà chưa có giá của loại tiền đó để hiện (mở app, đổi loại tiền) thì Cubit gọi `GetSavedCoinRates` rồi gọi `GetCoinRates` ngay, không đợi việc đọc. `GetSavedCoinRates` được gọi trước `SaveSelectedCurrency`, để việc đọc không xếp sau việc ghi (hàng đợi, mục 7).
   - Đọc xong khi vẫn đang tải: phát thêm một `CoinRatesLoading` mang giá đã lưu. Chỉ phát khi Cubit chưa đóng, state còn là `CoinRatesLoading` của đúng loại tiền đó và chưa mang giá nào, nên kết quả đọc về muộn không đè giá mới hơn.
   - Tải thành công: phát `CoinRatesLoaded` ngay, không đợi việc đọc.
   - Tải lỗi: đợi việc đọc xong rồi mới phát `CoinRatesError` kèm giá đã lưu nếu có. Bình thường không phải đợi, vì đọc file mất vài mili giây. Ổ đĩa treo (một lượt đọc hay ghi không bao giờ xong) thì lần tải lỗi đó không báo được và app ở lại trạng thái đang tải; chấp nhận, vì file nằm trên ổ cục bộ (mục 7).
7. **Tự làm mới (F8)**: Cubit giữ một `Timer.periodic` 60 giây. Đến hạn thì timer gọi `fetchRates(state.currency, isAutoRefresh: true)`, nên lần tự làm mới đi đúng đường của mọi lần tải: thanh tiến trình chạy, nút Refresh và nút loại tiền bị tắt, giá ở nguyên trên thẻ, tải xong thì lưu.
   - Đếm từ lúc **bắt đầu** tải: `fetchRates` gọi `restartAutoRefresh()` ngay sau khi phát `CoinRatesLoading`. Mở app, Refresh, Retry, đổi loại tiền và chính lần tự làm mới đều đếm lại từ đầu. Mở bảng chọn loại tiền cũng đếm lại (`_openPanel`).
   - Đến hạn khi đang tải: câu chặn F10 bỏ qua, timer vẫn chạy, 60 giây sau thử lại. Một request dài nhất 30 giây, nên chỉ gặp khi ổ đĩa treo (bước 6).
   - Tải lỗi: phát `CoinRatesError` có `isSilent`, giữ giá đang hiện kèm nhãn giờ, không có thông báo lỗi. Màn hình còn `?` thì vẫn là `?`.
   - App thu nhỏ vẫn tự làm mới. Cubit đóng thì `close()` huỷ timer.
8. **Log chẩn đoán (F15)**: `AppLogger.start()` và `log()` chỉ xếp một sự kiện vào hàng đợi trong bộ nhớ rồi trả về ngay; chúng không ném và không có `Future` để đợi. Giờ, độ lệch GMT và nội dung được chốt ngay lúc gọi, đường dẫn thật của `%LOCALAPPDATA%` được thay trước khi vào hàng đợi. `LogFileWriter` ghi nền:
   - Mỗi lúc một lượt. Một lượt lấy các sự kiện đang chờ cùng ngày và còn vừa file, ghi một lần rồi đóng file, nên giữa hai lượt không giữ file. Không gom theo hẹn giờ; `Timer` duy nhất là hạn 30 giây của một lượt.
   - Sang file mới khi sự kiện thuộc ngày khác (ngày của máy lúc sự kiện xảy ra, không phải lúc ghi), khi file sẽ vượt 10 MB, khi file đang ghi đã bị xoá, hoặc khi lượt trước bị treo. Dòng đầu là `App <phiên bản> started` nếu trước đó chưa có file nào trong lần mở này, còn lại là `App <phiên bản>, continued from <tên file trước>`. Dòng đầu cộng một sự kiện đã vượt 10 MB thì sự kiện đó bị cắt cuối.
   - Mở file mới thì xoá file của các ngày ngoài 5 ngày có log gần nhất. Trước mỗi lần ghi mà tổng sẽ vượt 50 MB thì xoá từ file cũ nhất, trừ file đang ghi. Chỉ đụng tới file có tên đúng dạng.
   - Khi ghi lỗi hoặc treo: mục 5.

```mermaid
sequenceDiagram
  participant C as CoinRatesCubit
  participant R as CoinRateRepositoryImpl
  participant L as LocalDataSourceImpl
  participant API as CoinGecko

  C->>C: emit Loading(EUR)
  par đọc giá đã lưu
    C->>R: getSavedCoinRates(EUR)
    R->>L: getSavedRates(EUR), xếp hàng
    L-->>C: snapshot, hoặc null (CacheException: Left, coi như null)
    C->>C: vẫn Loading(EUR) và chưa có giá: emit Loading(EUR, snapshot)
  and tải giá mới
    C->>R: getCoinRates(EUR)
    R->>API: một request
    alt thành công
      API-->>R: giá
      R-)L: saveRates(EUR), xếp hàng, không đợi
      R-->>C: Right(snapshot mới)
      C->>C: emit Loaded(EUR, snapshot mới)
    else lỗi
      R-->>C: Left(failure)
      C->>C: đợi việc đọc xong, emit Error(EUR, message, giá đang có)
    end
  end
```

Luồng mở app của F6:

```mermaid
sequenceDiagram
  participant M as main / createApp
  participant G as GetSelectedCurrency
  participant R as CoinRateRepositoryImpl
  participant L as LocalDataSourceImpl
  participant S as FileSystem

  M->>M: logUncaughtErrors(), AppLogger.start() (không đợi)
  M->>G: call(NoParams)
  G->>R: getSelectedCurrency()
  R->>L: getSelectedCurrency()
  L->>S: exists(), readAsBytes() của local_store.json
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
  Loading --> Loading: đọc xong giá đã lưu
  Loading --> Loaded: Right
  Loading --> Error: Left
  Loaded --> Loading: fetchRates
  Error --> Loading: fetchRates
```

- Mọi state mang `currency` đang chọn, nên nút loại tiền và bảng chọn luôn hiển thị đúng giá trị kể cả khi lỗi.
- **Giá trên state (F7)**: `snapshot` (`CoinRatesSnapshot?`: giá ba coin và giờ tải) nằm ở lớp cha `CoinRatesState`. `CoinRatesLoaded` bắt buộc có; `CoinRatesLoading` và `CoinRatesError` có khi đã có giá để hiện; `CoinRatesInitial` không có. `snapshot` luôn là giá của đúng `currency` trên state đó, không bao giờ mang giá của loại tiền khác sang. Thẻ giá chỉ đọc `state.snapshot`, không rẽ nhánh theo kiểu state.
- **Nhãn giờ (F7, F12)**: `PriceScreen` hiện nhãn `Prices from 24 Dec, 14:05:32 GMT+7` (`formatPricesFrom`) trên thanh đáy, giữa nút loại tiền và Refresh, hễ có `snapshot`; không có `snapshot` (thẻ hiện `?`) thì không có nhãn. Giá và giờ nằm trong cùng một `snapshot` nên đổi cùng lúc. Ngày giờ và `GMT` cùng tính từ độ lệch của máy tại lúc tải, do `gmtOffsetAt` của `PriceScreen` trả (mặc định `machineGmtOffsetAt`; test truyền hàm cố định). Màu bình thường (`DraculaColors.foreground`, trước nhãn là hình đồng hồ) khi lần tải gần nhất mang về giá đó: `CoinRatesLoaded`, hoặc `CoinRatesLoading` có `hasFreshPrices` (lần tải ngay trước đó vừa mang về `snapshot` đang hiện, tức là state trước là `CoinRatesLoaded` của cùng loại tiền). Còn lại là màu cảnh báo `DraculaColors.orange` và hình tam giác. Ở bố cục Nhỏ và xếp dọc (mục dưới) nhãn tách hai dòng sau ngày, vẫn đủ chữ. Qua các lần tải: `Loaded` (bình thường) → Refresh, `Loading` có `hasFreshPrices` (bình thường) → lỗi, `Error` (cảnh báo) → Retry, `Loading` (cảnh báo) → `Loaded` (bình thường, giờ mới).
- Đọc xong giá đã lưu thì Cubit phát một `CoinRatesLoading` nữa chứ không phải một state mới, nên câu chặn F10, thanh tiến trình, nút Refresh và khoá nút loại tiền (F9) không đổi.
- **Một lần tải một lúc (F10)**: dòng đầu của `fetchRates` bỏ qua lời gọi khi `state is CoinRatesLoading` (không request, không emit). Mọi lần tải (mở app, Refresh, Retry, đổi loại tiền, timer của F8) phải đi qua `fetchRates`, nên chỉ có một cơ chế chặn. Nhờ đó kết quả cũ không thể về sau một lựa chọn mới (F2). Câu kiểm sau `await` (đã `close`, hoặc `state.currency` khác currency của request) vẫn giữ theo CONVENTIONS, làm lưới an toàn.
- **Lỗi im lặng (F8)**: `CoinRatesError.isSilent` là `true` khi lần tải bị lỗi do timer gọi. Màn hình đọc trường này để không dựng thông báo lỗi và không đọc câu lỗi; giá và nhãn giờ không phụ thuộc nó. Lần tải lúc mở app không phải lần tự làm mới, nên lỗi vẫn được báo.
- `CoinRatesError` không có `isSilent` được hiển thị bằng `ErrorNotice` (câu lỗi và nút **Retry**) ngay trên thanh đáy, dựng thẳng từ state trong `builder`, không phải một lệnh bật lên. Vì vậy nó không tự ẩn theo thời gian và tự mất khi state sang `CoinRatesLoading`, kể cả lần tự làm mới, nên thanh lỗi ở lại lâu nhất là tới lần đó. Retry và **Refresh** trên thanh đáy đều gọi lại `fetchRates` với currency đang chọn.
- `BlocConsumer` bọc cả `Scaffold`, để thanh đáy cũng đọc được state. `listener` (`_onState`) làm hai việc ngoài việc vẽ: giữ focus qua lúc khoá (bắt đầu tải thì nhớ nút theo `focusedChild` của `FocusScope`, không theo `hasFocus` vì `hasFocus` là `false` khi cửa sổ ở phía sau; bảng đang mở tính là nút loại tiền, `Retry` tính là Refresh; bảng không mở thì bỏ focus của nút đó ngay, nếu không Flutter chuyển focus sang nút được focus trước nó; tải xong thì sau khung hình trả focus lại chỉ khi `focusedChild == null`, nên bảng còn mở thì focus ở lại trong bảng và cửa sổ ở phía sau thì app không xin focus), và đọc câu lỗi cho trình đọc màn hình. Màn hình còn nghe `HardwareKeyboard` và pointer router để biết thao tác cuối là phím hay chuột: chỉ khi là phím thì nút loại tiền mới vẽ viền focus.
- **Thân màn hình**: `Scaffold(extendBody: true)`; thông báo lỗi và thanh đáy nằm trong `bottomNavigationBar`, nên `Scaffold` đo chiều cao thật của chúng và đưa vào `MediaQuery.padding.bottom` của thân. Thân là `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)` chứa ba thẻ chia đều trong một `Flex`: cửa sổ thấp hơn nội dung thì cuộn thay vì tràn. Ba hàng và xếp dọc chừa ở đáy đúng phần bị che cộng 8. Ba cột thì nền thẻ chạy xuống dưới thanh đáy: mỗi thẻ để trống 88 px ở chân (`barOverlap`), hình ký hiệu có chiều cao tối thiểu (`minSymbolHeight`) để màn hình cuộn khi chữ sắp chạm kính, và khi phải cuộn thì một `SliverLayoutBuilder` thêm khoảng trống cuối. Không dùng `LayoutBuilder` bên trong `SliverFillRemaining`: sliver này hỏi chiều cao tự nhiên của con và `LayoutBuilder` ném lỗi.
- Kiểu bố cục thẻ (F13) do `_cardLayout` chọn từ bề rộng cửa sổ `W` và cỡ chữ Windows (`S(x)` là `x` nhân cỡ chữ): `W ≥ 212 + S(948)` ba cột; `W < 72 + S(238)` ba hàng, thẻ xếp dọc; `W < 230 + S(310)` ba hàng, giá 26; còn lại ba hàng, giá 36. Ba thẻ nhận cùng một `CryptoCardLayout`; thanh đáy và thông báo dùng cùng giá trị đó. Giá nằm trong `FittedBox(scaleDown)` nên luôn một dòng. Cửa sổ không kéo nhỏ hơn `350 × 470` được (F11, runner), nên ở cỡ chữ 100% không có gì để cuộn. Màn hình nhỏ hơn cỡ đó thì Windows vẫn giữ cửa sổ ở mức tối thiểu và cửa sổ vượt ra ngoài màn hình, cuộn không giúp gì. Cuộn được giữ cho các cỡ nhỏ trong widget test và cho cỡ chữ Windows lớn hơn 100% (ngoài F11, xem mục 7).

## 5. Xử lý lỗi

Data source ném exception; repository bắt và đổi thành `Failure`; Cubit đưa `Failure.message` vào `CoinRatesError`. `Failure.statusCode` chỉ để debug, không bao giờ xuất hiện trong message cho người dùng.

| Tình huống | Data source ném | Repository trả | Message hiển thị |
| --- | --- | --- | --- |
| HTTP 429 | `ServerException('429')` | `ServerFailure` | `Too many requests, try again in a minute` |
| HTTP ≠ 200 khác | `ServerException(code)` | `ServerFailure` | `Failed to load coin rates` |
| `ClientException`, `SocketException` | `NetworkException` | `NetworkFailure` | `No internet connection` |
| Quá timeout (30s), tính cả phần đọc body; request bị huỷ | `NetworkException` | `NetworkFailure` | `Request timed out` |
| Coin không có trong `coinGeckoIds` | `ServerException` (không status) | `ServerFailure` | `Unsupported coin: …` |
| Response 200 nhưng không dùng được (không phải JSON, thiếu coin, thiếu currency, giá không phải số) | `ServerException` (không status) | `ServerFailure` | `Unexpected response from CoinGecko` |
| Lỗi không lường trước (bug) | `ServerException` (không status) | `ServerFailure` | `Failed to load coin rates` |

Response được kiểm tra tường minh (`_decodeObject`, `_coinEntry`) chứ không dựa vào ép kiểu `as`. Khối `catch` chung cuối cùng chỉ là lớp chặn an toàn: nó giữ cho Cubit không kẹt ở Loading và không đưa chi tiết lỗi ra UI. Đổi lại, bug ở đây không hiện trong console, và chưa vào log cho tới B54. Người dùng thấy cùng một câu `Failed to load coin rates` cho cả HTTP lỗi lẫn bug; khi debug, phân biệt bằng `Failure.statusCode`: có giá trị là lỗi HTTP, `null` là bug trong data source.

Quá timeout thì data source hoàn thành `abortTrigger` của request rồi tự ném `TimeoutException`. Không nhận ra timeout bằng `RequestAbortedException` của `http`: nó là một `ClientException`, nên người dùng sẽ thấy `No internet connection`. Lần tự làm mới bị lỗi đi qua đúng bảng trên, nhưng message không hiện (`isSilent`, mục 4).

### Lưu trữ cục bộ (F6, F7)

Lỗi lưu trữ không bao giờ hiện cho người dùng. Đọc không ra một loại tiền dùng được thì app mở bằng `defaultCurrency`; ghi lỗi thì giá vẫn tải như thường. Đọc không ra giá dùng được thì coi như chưa lưu giá nào.

| Tình huống | Data source ném | Repository trả | Kết quả |
| --- | --- | --- | --- |
| Chưa lưu gì, hoặc giá trị đã lưu không phải chuỗi (ví dụ `42`) | — (trả `null`) | `Right(null)` | `GetSelectedCurrency` trả `defaultCurrency`; không hiện gì |
| Mã đã lưu không nằm trong `currenciesList` (`XYZ`, `gbp`) | — | `Right('XYZ')` | `GetSelectedCurrency` trả `defaultCurrency`; không hiện gì |
| Đọc lỗi (nội dung không phải JSON object, lỗi IO, không có biến `LOCALAPPDATA`, lỗi không lường trước) | `CacheException('Could not read saved settings')` | `CacheFailure` | `GetSelectedCurrency` trả `defaultCurrency`; không hiện gì |
| Ghi lỗi (không tạo được thư mục, không ghi được file, không có biến `LOCALAPPDATA`) | `CacheException('Could not save settings')` | `CacheFailure` | Cubit bỏ qua kết quả lưu; giá vẫn tải, không hiện gì |
| Chưa lưu giá của loại tiền đó; `rates` không phải object; thiếu một coin trong `cryptos`, giá không phải số, giờ tải thiếu hoặc không đọc được | — (trả `null`) | `Right(null)` | Thẻ hiện `?` cho tới khi có giá mới |
| Đọc giá đã lưu bị lỗi (như dòng đọc lỗi ở trên) | `CacheException('Could not read saved settings')` | `CacheFailure` | Cubit coi như không có giá đã lưu; không hiện gì |
| Lưu giá sau khi tải bị lỗi | `CacheException('Could not save settings')` | — (repository tự nuốt) | Giá vừa tải vẫn hiện; không hiện gì |
| Lúc lưu, nội dung file cũ hỏng (không phải UTF-8, không phải JSON object) | — | — | Coi file cũ là rỗng và ghi file mới lành |
| Lúc lưu, không đọc được file cũ vì lỗi IO | `CacheException('Could not save settings')` | như lưu lỗi | File cũ giữ nguyên; lần lưu sau thử lại |

- Data source kiểm kiểu từng bước, không ép `as`: nội dung phải là JSON object, giá trị phải là `String`. File chưa có được nhận ra bằng `exists()`, không bằng kiểu exception: thiếu file thì `dart:io` ném `PathNotFoundException`, còn `MemoryFileSystem` ném `FileSystemException` trần (đã thử với `file` 7.0.1, Dart 3.14.0). Khối `catch` chung chỉ ở ranh giới data source, như data source remote.
- `GetSelectedCurrency` không bao giờ trả `Left`: quy tắc "không dùng được thì `defaultCurrency`" của F6 nằm trọn ở use case này. `createApp()` vẫn phải xử lý `Either` theo kiểu (`getOrElse` về `defaultCurrency`), nhưng nhánh đó không chạy.
- Một lần lưu là đọc file cũ, sửa khoá của mình, giữ các khoá khác, rồi ghi đè cả file. File hỏng (app bị tắt giữa lúc ghi, ai đó sửa tay sai) chỉ làm một lần mở app dùng `defaultCurrency` và chưa có giá đã lưu; lần lưu kế tiếp (tải được giá hoặc chọn loại tiền) ghi lại file lành. Chỉ **nội dung** hỏng mới được coi là rỗng. Lỗi IO khi đọc file cũ thì lần lưu đó lỗi, nếu không một lỗi đọc thoáng qua sẽ xoá loại tiền đã chọn và giá của mọi loại tiền khác. Phân biệt bằng cách đọc `readAsBytes()` rồi tự giải mã: `readAsString()` ném `FileSystemException` cho cả lỗi IO lẫn nội dung không phải UTF-8 (đã thử với `dart:io` và `MemoryFileSystem`). Mọi lỗi ghi thật đều tới được `CacheException`. App không chủ động sửa hay xoá file hỏng lúc đọc.
- Lỗi đọc, ghi ở bảng trên chưa vào log: từ B53 log mới có lần mở app và lỗi không ai bắt, phần còn lại của F15 thuộc B54. Khi nghi lưu không được, xem thẳng file ở mục 1.

### Log chẩn đoán (F15)

Lỗi của phần ghi log không ra khỏi `core/logging/`: không ném, không hiện cho người dùng, và không trở thành một lỗi không ai bắt mới.

| Tình huống | Xử lý |
| --- | --- |
| Biến `LOCALAPPDATA` không có hoặc rỗng | Không có `LogFileWriter`; mọi lời gọi không làm gì |
| Không tạo được thư mục, không ghi được file, hoặc tổng vẫn vượt 50 MB vì không xoá được file nào | Sự kiện về lại đầu hàng đợi, sự kiện kế tiếp kích hoạt thử lại. Trong lúc lượt gần nhất còn lỗi, hàng đợi giữ tối đa 10 MB, bỏ từ cũ nhất, chừa dòng mở app |
| Chỉ ghi được nửa chừng | Lượt sau cắt file về độ dài đã biết rồi ghi lại, nên không mất, không trùng |
| Không xoá được một file cũ | Bỏ qua, xét file cũ kế tiếp |
| File đã liệt kê mà không đọc được cỡ (cửa sổ khác vừa xoá) | Bỏ file đó khỏi danh sách, lượt ghi vẫn chạy |
| Một lượt quá 30 giây | Bỏ lượt đó cùng file của nó; sự kiện về lại hàng đợi, sự kiện kế tiếp thử lại ở file mới. Đang có ba lượt treo thì thôi thử tới khi một lượt trả về. Lượt treo sau đó lại chạy xong thì vài dòng nằm ở cả hai file; lần ghi kế tiếp liệt kê lại thư mục để tính cả byte đó vào 50 MB |
| Dựng nội dung bị lỗi (`toString()` của lỗi gốc cũng ném) | `log()` nuốt lỗi, bỏ sự kiện đó |

## 6. Dependency injection

`init()` trong `injection_container.dart` được `await` trong `main()` trước `runApp`. Sau đó `main()` đưa `AppLogger` cho `logUncaughtErrors`; `createApp()` gọi `AppLogger.start()`, rồi lấy `GetSelectedCurrency` qua `sl` để đọc loại tiền mở app.

| Đăng ký | Kiểu | Lý do |
| --- | --- | --- |
| `http.Client` | lazy singleton | dùng chung một connection pool |
| `FileSystem` → `LocalFileSystem` | lazy singleton | Biên ngoài của lưu trữ, như `http.Client`: test gỡ đăng ký và thay bằng `MemoryFileSystem(style: FileSystemStyle.windows)` trước lần dùng đầu |
| `Clock` → `DateTime.now` | lazy singleton | Biên ngoài thứ ba: test cần giờ cố định (nhãn giờ của F7, F12) thì gỡ đăng ký và thay bằng hàm trả giờ đó |
| `AppLogger(fileSystem, folderPath, localAppDataPath, appVersion, now)` | lazy singleton | **Có state**: giữ hàng đợi và file đang ghi, nên phải là singleton; hai instance là hai file log cho một lần mở app. Lazy để test kịp thay `FileSystem` và `Clock`. `folderPath` là `<LOCALAPPDATA>\bitcoin_ticker\logs`, ghép ở `injection_container.dart`; thiếu biến thì là `null` (mục 5). `appVersion` là hằng ở cùng file (mục 7) |
| `CoinRateRemoteDataSource` → `Impl` | lazy singleton | không có state |
| `CoinRateLocalDataSource` → `Impl(fileSystem, localAppDataPath)` | lazy singleton | **Có state**: giữ hàng đợi đọc, ghi, nên phải là singleton; hai instance là hai hàng đợi trên cùng một file. Phải lazy: hàng đợi ra đời ngoài vùng FakeAsync của `testWidgets` (ví dụ trong `setUp`) thì lượt đầu tiên không bao giờ chạy và bài treo tới timeout (đã thử với Flutter 3.50.1). `localAppDataPath` là `Platform.environment['LOCALAPPDATA']`, đọc trong `injection_container.dart`; thiếu biến thì là `null` và mọi lần đọc, ghi thành `CacheException`, app không dừng |
| `CoinRateRepository` → `Impl(remote, local, now)` | lazy singleton | không có state |
| `GetCoinRates`, `GetSavedCoinRates`, `GetSelectedCurrency`, `SaveSelectedCurrency` | lazy singleton | không có state |
| `CoinRatesCubit` | factory | mỗi `BlocProvider` một instance, `BlocProvider` tự `close`; nhận `GetCoinRates`, `GetSavedCoinRates` và `SaveSelectedCurrency`. `refreshInterval` (F8) không đăng ký ở đây: nó dùng giá trị mặc định 60 giây trong constructor, như `timeout` của data source remote |

`sl()` chỉ được gọi ở `injection_container.dart` và `main.dart`. Mọi class khác nhận dependency qua constructor, nên test thay bằng mock mà không cần `get_it`.

Test dựng app bằng `init()` phải thay **cả hai** biên ngoài, `http.Client` và `FileSystem`. Quên thay `FileSystem` thì `createApp()` ghi vào thư mục log thật và đọc đĩa thật bằng `dart:io` bên trong `testWidgets`. IO thật không hoàn thành trong vùng FakeAsync của `testWidgets` nếu không bọc `tester.runAsync`, nên bài treo tới timeout và đỏ (đã thử với Flutter 3.50.1), chứ không xanh trong im lặng (TESTING mục 4). `Clock` chỉ cần thay khi bài kiểm giờ trên nhãn: `DateTime.now` không làm treo bài.

## 7. Quyết định thiết kế

| Quyết định | Lý do | Phương án đã loại |
| --- | --- | --- |
| CoinGecko thay CoinAPI | Key CoinAPI hết credit (403); CoinGecko không cần key | — |
| Một request cho mọi coin | Nằm trong rate limit của gói free | Mỗi coin một request: dễ dính 429 |
| Không kiểm tra kết nối trước (`ConnectionChecker`) | Sau proxy công ty, `internet_connection_checker_plus` báo offline sai. Lỗi mạng được nhận ra từ chính request | Probe URL riêng: vẫn bị proxy chặn |
| Timeout 30s | Request đầu tiên qua proxy có thể > 10s | 10s: báo timeout sai |
| `fpdart` thay `dartz` | Theo template repo: `dartz` gần như không còn bảo trì | — |
| Mapper bằng extension | Theo template repo: model không phụ thuộc entity | `Model extends Entity` |
| Log chẩn đoán do app tự viết: `AppLogger` và `LogFileWriter` trong `lib/core/logging/`, ghi qua `package:file` (B53, F15). Thay quyết định "Không có logging service" có hiệu lực tới 1.3.0 | Bản release không có console và app bỏ lỗi gốc, nên lỗi người dùng báo không tìm ra nguyên nhân được. Phần khó của F15 là sang file mà không vượt 10 MB, giữ theo ngày có log, tổng 50 MB, đĩa treo và hai cửa sổ; không package nào đã xét làm sẵn. `package:file` đã là phụ thuộc trực tiếp và thay được bằng `MemoryFileSystem`, nên integration test chạy đúng cài đặt thật. `pubspec.lock` và `windows/` không đổi. `AppLogger` đi qua constructor (người dùng chốt 2026-12-27) và không có interface: chỉ một cài đặt, test thay `FileSystem` hoặc mock thẳng lớp | `logger` 2.8.0 (đọc mã nguồn): `AdvancedFileOutput` dùng thẳng `dart:io`, nên test ghi ra đĩa thật; ghi và kiểm cỡ bằng `Timer.periodic`, nên file vượt mức rồi mới chuyển và `testWidgets` nào dựng app cũng còn timer; chuyển bằng cách đổi tên `latest.log`; xoá theo số file, không theo ngày. Dùng `logger` với một `LogOutput` tự viết: vẫn phải viết cả `LogFileWriter`, chỉ bớt phần lọc mức. Hàm static: không thay được trong test |
| Việc ghi log là một vòng chạy nền, mỗi lúc một lượt, mỗi lượt mở, ghi rồi đóng file; lượt quá 30 giây thì bỏ, tối đa ba lượt treo cùng lúc (B53) | F15 đòi app chạy như không có log dù đĩa lỗi hay treo, và sự kiện vào file trong 1 giây. Không giữ file nên biết chắc độ dài đã ghi, và đĩa treo chỉ kẹt đúng một lượt. Giới hạn ba lượt vì mỗi lượt treo chiếm một luồng IO của `dart:io`, mà `local_store.json` cũng cần luồng đó. Mỗi cơ chế ứng với một tiêu chí của F15; không có tuỳ chọn cấu hình nào | Hàng đợi bằng chuỗi `Future` như data source local: một lượt treo là treo mãi. Giữ `IOSink` mở: lỗi ghi về muộn, không biết sự kiện nào đã vào file. Gom sự kiện theo `Timer`: mất các dòng cuối khi app tắt, và để lại timer trong mọi `testWidgets`. Isolate riêng để ghi: thêm vòng đời, và `MemoryFileSystem` của test không dùng chung được giữa hai isolate. Thử lại không giới hạn khi treo: cứ 30 giây mất thêm một luồng IO |
| Riêng bước tạo file log gọi `File.create(exclusive: true)` của `dart:io` khi file system là `LocalFileSystem`; file system khác thì kiểm và tạo trong cùng một lượt đồng bộ (`existsSync`, `createSync`) (B53) | F15: hai cửa sổ mở cùng giây phải ra hai file. `package:file` 7.0.1 nhận tham số `exclusive` nhưng bỏ qua, ở cả bản thật lẫn bản trong bộ nhớ (đọc mã nguồn). Đo ngày 2026-12-28 trên Windows: 50 vòng, mỗi vòng 8 isolate cùng tạo một tên, vòng nào cũng đúng một bên được. Ở bản trong bộ nhớ, `await exists()` rồi `await create()` cho hai logger cùng nhận một tên (đã thử), nên hai việc phải liền nhau. Đây là chỗ duy nhất gọi thẳng `File` của `dart:io` | Chỉ `exists()` rồi `create()`: còn một khe hở, hai cửa sổ ghi chung file. Truyền hàm tạo file qua constructor: thêm một tham số ở `AppLogger` và DI cho một nhánh. Lớp con của `LocalFileSystem`: phải import `src/` của package |
| Phiên bản app là hằng `appVersion` trong `injection_container.dart`, ghép từ `appBuildName` và `appBuildNumber` của `package:flutter/services.dart`; không có thì là `unknown` (B53) | `flutter_tools` chép `version` của `pubspec.yaml` vào hai hằng này khi build, chạy và test, nên chỉ có một nguồn. Đã thử ngày 2026-12-28 với Flutter 3.50.1 trên bản sao tạm: `flutter test` và bản release cho `1.3.0` và `4`; đổi thành `1.4.0+5` rồi build lại thì bản release cho `1.4.0` và `5`; bỏ dòng `version` thì cả hai là `null`. `tool/release.sh` đã dừng khi phiên bản lệch `pubspec.yaml` và không truyền `--build-name`, nên không phải sửa. Đọc ở `injection_container.dart` như giá trị lấy từ môi trường | `package_info_plus`: thêm một package và một lần đọc bất đồng bộ cho thứ SDK đã có. Hằng viết tay trong Dart: nguồn thứ hai, phải nhớ sửa mỗi lần phát hành. `--dart-define` trong `release.sh`: bản chạy bằng `flutter run` và test không có |
| Log nằm ở `lib/core/logging/`; `presentation` và `data` được import, `domain` thì không; chỉ `uncaught_errors.dart` import `flutter`. `machineGmtOffsetAt` dời từ `presentation/formatters/` sang `core/utils/gmt_offset.dart` (B53) | Log là hạ tầng chung, không thuộc feature nào, như `Clock`. B54 ghi từ data source, repository hay Cubit thì cũng chỉ import `core/`, không sinh chiều phụ thuộc mới, và `data` vẫn không kéo Flutter vào. Log cần múi giờ của máy mà `core/` không được import `presentation`, nên hàm đó phải ở `core/` | Feature riêng `features/logging/`: ba lớp cho một thứ không có luật nghiệp vụ. Interface log trong `domain`: chưa use case nào ghi log. Chép hàm múi giờ một dòng vào `core/logging/`: nhãn giờ và log có thể lệch nhau khi chỉ một bản được sửa |
| `logUncaughtErrors` gọi ở `main()`, `AppLogger.start()` gọi ở `createApp()` (B53) | Hai chỗ nhận lỗi (`FlutterError.onError`, `PlatformDispatcher.onError`) là biến toàn cục của tiến trình, chỉ được nối một lần; `main()` chạy đúng một lần. Handler cũ vẫn được gọi và giá trị trả về của nó được giữ (không có thì `false`), nên bản debug vẫn in lỗi ra console như trước. `start()` là một phần của việc mở app mà integration test dựng bằng `createApp()`, và ở cùng chỗ đọc thiết lập đã lưu, nên B55 đọc mức log trước khi ghi dòng đầu được. Hệ quả: lỗi trước khi `init()` xong không vào log | Cả hai ở `createApp()`: bài test mở lại app nối handler chồng nhau. Cả hai ở `main()`: integration test không có file log. `runZonedGuarded`: thêm một zone, và Flutter đã có `PlatformDispatcher.onError` cho việc này |
| Import `package:material_ui/material_ui.dart` thay `package:flutter/material.dart` | `material.dart` bị deprecate từ Flutter 3.47, analyzer và `flutter create` của bản đã ghim đều trỏ sang `material_ui`; đổi bằng `dart fix --code=migrate_design_widgets`. Icon vẫn dùng font `MaterialIcons` do `uses-material-design: true` đóng gói, nên giữ nguyên dòng đó. Không dependency nào khác của app import `material.dart`, nên không cần `MaterialUiCompatibilityBridge` | Tắt `deprecated_member_use`: chỉ hoãn việc phải làm |
| End-to-end bằng `integration_test`, ngoài `tool/check.sh` | Bài end-to-end cần mạng thật qua proxy và có thể bị CoinGecko trả 429, nên có thể đỏ dù app đúng | Chạy trong cổng: đỏ ngẫu nhiên, chặn commit |
| Cửa sổ tối thiểu `350 × 470` (vùng nội dung, pixel logic), F11 | Con số chốt ở F11 và giữ nguyên qua F13. Tính lại với thẻ của F13 ở cỡ chữ 100%: **rộng** cần 310 = 24 (lề) + 36 (đệm thẻ) + 12 (khe giữa hai khối) + 238 (`Ethereum` + giá dài nhất ở cỡ 26; chuỗi giá đo là `99,999,999.99`, giá BTC theo `RUB` ngày 2026-12-23 thêm một chữ số và viết toàn số 9); **cao** cần 368 = 12 (lề trên) + 3 × 64 (thẻ) + 2 × 8 (khe) + 8 + 56 (thông báo lỗi) + 8 + 64 (thanh đáy) + 12 (cách đáy), tính cả lúc đang có lỗi. Cả hai đều còn dư. Giả định cỡ chữ hệ thống 100%: engine Windows áp cỡ chữ của Accessibility > Text size; lớn hơn thì giá thu nhỏ, thẻ xếp dọc và màn hình có thể cuộn. F11 không phủ trường hợp này | Lấy đúng số đo: không chừa chỗ cho khác biệt giữa các bản Segoe UI |
| Giới hạn cỡ cửa sổ đặt trong runner: `FlutterWindow` xử lý `WM_GETMINMAXINFO` (`windows/runner/flutter_window.cpp`). Hai hằng `kMinClientWidth`, `kMinClientHeight` ở đó là nguồn duy nhất; widget test và integration test của F11, cùng integration test của F12 (`test/integration/price_time_label_flow_test.dart`), đọc chúng bằng cùng một regex (cả dòng, đúng một lần) | Không thêm package. Giới hạn có hiệu lực từ lúc tạo cửa sổ, kể cả trước khi Dart chạy, và được tính lại theo DPI ở mỗi lần đổi cỡ. Nếu hằng sửa ở một nơi mà nơi kia không theo, test đỏ (CONVENTIONS mục 3) | Package `window_manager`: thêm một plugin chỉ để đặt một giới hạn. Đặt từ Dart qua platform channel: thêm hạ tầng, và cửa sổ chưa bị giới hạn cho tới khi Dart chạy. Khai báo hằng cả ở Dart lẫn C++: thành hai nguồn, vẫn phải có test so khớp. Sinh header C++ từ Dart hay truyền qua CMake: thêm bước build mà vẫn phải đọc lại để kiểm |
| Test bố cục (F11, F13) đo bằng Segoe UI của máy (`segoeui.ttf`, `seguisb.ttf`, `segoeuib.ttf` trong `%WINDIR%\Fonts`), nên cổng chỉ chạy được trên Windows | Project chỉ nhắm Windows và cổng chạy tại máy. Font test mặc định vẽ mỗi ký tự rộng 1 em, gần gấp đôi Segoe UI, nên đo bằng nó thì không còn là số đo trên app thật. Quy tắc ở [TESTING.md](TESTING.md) mục 3 | Chép Segoe UI vào repo: giấy phép của Microsoft không cho phân phối lại. Đưa vào repo một font mở làm theo số đo của Segoe UI (Selawik): thêm file nhị phân mà vẫn không phải font app vẽ. Dùng font test mặc định: chiều rộng phải nới lên khoảng 600 |
| Lưu trữ cục bộ là một file JSON do `CoinRateLocalDataSourceImpl` tự đọc, ghi qua `FileSystem` của `package:file` 7.0.1, ở `%LOCALAPPDATA%\bitcoin_ticker\local_store.json` (B08, F6; B09 dùng lại). Không dùng `shared_preferences` | Thứ cần lưu là vài giá trị nhỏ, không nhạy cảm: một mã tiền ở F6, giá theo loại tiền ở F7 (REQUIREMENTS mục 3, Bảo mật). **Vì sao không `shared_preferences`** (đã thử ngày 2026-12-24 trên bản sao tạm của project, `flutter build windows --release`): 2.5.6 kéo `shared_preferences_android` 2.5.5, gói này phụ thuộc `jni` 1.3.0, một FFI plugin có khai báo `windows`. Flutter đưa mọi FFI plugin trong cây phụ thuộc vào `FLUTTER_FFI_PLUGIN_LIST` của `windows/flutter/generated_plugins.cmake`. CMake của `jni` chỉ dựng DLL khi `find_package(JNI)` tìm thấy JDK: máy này có `jdk-11` nên bản Release có thêm `dartjni.dll` (62 KB, nạp thẳng `jvm.dll`); máy build không có JDK thì không có DLL đó. App không bao giờ nạp DLL này, vì mã Dart của `jni` chỉ được đăng ký trên Android. Kết quả là một file chết, và nội dung zip phát hành phụ thuộc máy build. `path_provider_android` 2.3.2 cũng đã chuyển sang `jni`, nên đây là hướng chung của `flutter/packages`, không riêng một gói. Trên Windows, phần việc thật của package chỉ là `json.encode` rồi ghi file vào thư mục của `path_provider_windows`. Tự làm phần đó tốn vài chục dòng, và tránh được 19 package mới trong lock, IO đồng bộ trên isolate UI, lỗi ghi bị nuốt bằng `debugPrint`, và file hỏng chặn mọi lần ghi sau (mã nguồn `shared_preferences_windows` 2.4.1). **Vì sao `package:file`**: dart-lang, BSD-3, thuần Dart, trước B08 đã nằm trong lock, nên không thêm package nào. `MemoryFileSystem` là kho trong bộ nhớ cho unit và integration test, và IO của nó hoàn thành trong `testWidgets`; IO thật thì không (mục 6; dòng `MemoryFileSystem` bên dưới). **Vì sao `%LOCALAPPDATA%`** chứ không `%APPDATA%`: dữ liệu chỉ thuộc máy này (REQUIREMENTS mục 1: không đồng bộ giữa các máy), giá đã lưu của F7 là cache, và thư mục Local không đi theo roaming profile. Chỗ lưu không phụ thuộc `Runner.rc`. **Hệ quả**: lưu trữ chỉ chạy trên Windows, đúng phạm vi (mục 8, dòng Web). Ghi đè cả file, không qua file tạm, nên app bị tắt giữa lúc ghi thì file có thể hỏng. Từ B09 file có nhiều khoá, nên khi đó mất cả loại tiền đã chọn lẫn giá đã lưu; lần lưu kế tiếp ghi lại file lành (mục 5). B09 ghi sau mỗi lần tải thành công, và từ F8 là mỗi 60 giây; B10 đã xét lại đánh đổi này và giữ nguyên (dòng "Vẫn ghi đè cả file" bên dưới). Đóng app ngay sau khi chọn có thể mất lần lưu cuối, vì Cubit không đợi việc lưu | (a) `shared_preferences` 2.5.6 nguyên bản: zip phát hành phụ thuộc máy build như trên, và phải nhận một `windows/flutter/generated_plugins.cmake` sinh lại có `jni`. (b) Ghim `shared_preferences_android: ">=2.4.28 <2.5.0"`, bản cuối chưa dùng `jni`, thỏa `^2.3.4` của 2.5.6 nên không cần `dependency_overrides`. Đã build thử: `windows/` không đổi, bản Release đúng 4 file như trước. Bị loại vì đặt một ràng buộc lên gói Android trong app chỉ chạy Windows, giữ app ở `shared_preferences` cũ mà không báo khi bản mới đòi `jni`, vẫn thêm 17 package (kể cả build hook của `objective_c`), và giữ mọi điểm yếu của bản Windows. (c) Phụ thuộc thẳng `shared_preferences_windows`: tài liệu Flutter nói gói cài đặt nền tảng không được app dùng trực tiếp trừ khi cần API riêng của nền tảng; app phải gọi `SharedPreferencesAsyncPlatform` của tầng interface; bản cuối phát hành 2024-08; vẫn giữ các điểm yếu trên. `path_provider` để lấy thư mục: kéo `path_provider_android` (`jni`) như (a). `dart:io` trần, không qua `package:file`: mọi integration test phải bọc lần mở app trong `runAsync`, và đợi lần lưu không đợi bằng thời gian thật. Hive, Isar, SQLite: một cơ sở dữ liệu với vòng đời mở, đóng riêng cho vài chục giá trị; Isar và SQLite còn thêm thư viện native. Ghi qua file tạm rồi `rename`: chưa cần cho dữ liệu mất được (một thiết lập, một cache). Lý do thứ hai của B08, hai lần ghi chồng nhau tranh nhau file tạm, không còn từ khi có hàng đợi (B09). B10 đo lại và vẫn loại (dòng "Vẫn ghi đè cả file") |
| Loại tiền đã chọn đi qua `CoinRateRepository` có sẵn; một `CoinRateLocalDataSource` cho cả F6 và F7 | Một feature, một màn hình, và loại tiền đã chọn là tham số của chính việc xem giá. B09 cần local data source trong `CoinRateRepositoryImpl` để lưu giá, nên constructor `(remote, local)` có từ B08 được dùng lại. Quy tắc "không nằm trong `currenciesList` thì `defaultCurrency`" là luật của F6, nên nằm ở `GetSelectedCurrency` (domain); data source chỉ kiểm kiểu. Đọc lỗi cũng quy về `defaultCurrency` ở đó, nên use case không trả `Left` và quy tắc chỉ có một chỗ. `CacheException` và `CacheFailure` vào `core/error/` như template. Khi nào tách: mục 8 | `SettingsRepository` riêng: thêm interface, cài đặt, data source, đăng ký DI và test cho một chuỗi, mà B09 vẫn phải thêm local data source vào `CoinRateRepositoryImpl`, thành hai data source trên cùng một kho. Use case trả `Left` khi đọc lỗi để `createApp()` tự đổi sang `defaultCurrency`: quy tắc fallback nằm ở hai nơi |
| Đọc loại tiền đã lưu trước `runApp`: `createApp()` trong `main.dart` gọi `GetSelectedCurrency` | Khung hình đầu đã là loại tiền lần trước (ST-F6-01), mà runner chỉ hiện cửa sổ ở khung hình đầu. `main.dart` là composition root, được gọi `sl()`; Cubit vẫn chỉ gọi use case. Integration test dựng app bằng chính `createApp()`, nên đường mở app thật có test. Hệ quả: cửa sổ hiện sau một lần đọc file nhỏ. IO của `dart:io` là bất đồng bộ nên không chặn isolate UI | Cubit tự đọc sau khi màn hình mở: khung đầu hiện `USD` rồi mới đổi. State "đang đọc thiết lập" hoặc `FutureBuilder` trong `MyApp`: thêm một state, một khung hình trống và widget test cho một lần đọc. Đọc trong `init()` rồi đăng ký giá trị vào `get_it`: đưa luật nghiệp vụ và xử lý `Either` vào DI. Truyền loại tiền vào state ban đầu của Cubit (`registerFactoryParam`): thêm tham số DI chỉ để bỏ một lần ghi lại vô hại |
| Lưu không chặn, lỗi lưu trữ không lên UI: Cubit gọi `SaveSelectedCurrency` bằng `unawaited` và bỏ qua kết quả | F6: lưu thất bại không chặn việc xem giá. Người dùng không làm được gì với một lỗi ghi thiết lập, còn lỗi tải giá đã có thông báo riêng. Data source bắt mọi lỗi và đổi sang `CacheException`, repository đổi sang `Left`, nên future không đợi đó không bao giờ ném. Hệ quả: lỗi lưu không có dấu vết cho tới khi B54 đưa nó vào log (mục 5); đóng app ngay sau khi chọn có thể mất lần lưu cuối | `await` việc lưu trước khi tải: lưu chậm làm giá chậm theo. Thông báo khi lưu lỗi: nhiễu, và không có hành động nào cho người dùng |
| Use case có đúng một tham số kiểu có sẵn so sánh theo giá trị thì nhận thẳng giá trị: `SaveSelectedCurrency implements UseCase<Unit, String>`. Lệch template của repo ("Equatable Params") | `String` đã so sánh theo giá trị, và `mocktail` có sẵn giá trị dự phòng cho `String` khi dùng `any()`, nên lớp `Params` một trường không thêm gì cho test hay cho kiểu. Mục đích của template, cấm `dynamic` và tham số nullable, vẫn giữ. Quy tắc ở CONVENTIONS mục 2 | `SaveSelectedCurrencyParams(currency)`: thêm một lớp `Equatable` và phần test của nó cho một trường |
| Kho lưu trữ trong test là `MemoryFileSystem(style: FileSystemStyle.windows)`, thay `FileSystem` qua constructor (unit) hoặc qua `sl` (integration). Một unit test của data source chạy trên đĩa thật, trong thư mục tạm, bằng `test()` | Thay được qua `sl` như `MockClient`, nên integration test chạy cài đặt thật của data source (TESTING mục 1: chỉ thay biên ngoài). Giả lỗi bằng chính file system, không cần bản giả viết tay: đọc lỗi là nội dung không phải JSON object; ghi lỗi là thư mục `bitcoin_ticker` là một file. Kiểu Windows để đường dẫn `C:\...` lấy từ `LOCALAPPDATA` thật dùng được nguyên, mà không đụng đĩa. Đã thử trong `testWidgets`: IO của `MemoryFileSystem` hoàn thành, IO thật treo tới timeout nếu không có `runAsync`. `MemoryFileSystem` khác `dart:io` ít nhất ở kiểu exception khi thiếu file (mục 5), nên có một bài trên đĩa thật để bắt chỗ lệch. Bài đó dùng `test()`, vì trong `testWidgets` IO thật không hoàn thành | Bản giả viết tay của interface `CoinRateLocalDataSource` cho integration test: bỏ qua cài đặt thật, trái TESTING mục 1. Chỉ dùng thư mục tạm trên đĩa thật: integration test phải `runAsync` và đợi bằng thời gian thật, trái TESTING mục 4 (không đọc ghi đĩa thật, không chờ thời gian thật) |
| Repository tự lưu giá trong `getCoinRates` (B09, F7): tải xong thì gắn giờ, gọi lưu bằng `unawaited` qua một hàm riêng nuốt `CacheException`, trả giá ngay. Domain trả `CoinRatesSnapshot` (giá và giờ tải) thay cho `List<CoinRate>` | "Mỗi lần tải thành công thì lưu" là quy tắc của dữ liệu, nên nằm ở một chỗ mà mọi lần tải đều đi qua, kể cả timer của F8; Cubit không biết có cache. Lưu chậm hay lỗi không làm chậm giá (REQUIREMENTS mục 3, Hiệu năng và Dễ mở rộng). Data source đổi mọi lỗi thành `CacheException`, nên future không đợi đó không bao giờ ném. File lưu theo ticker (`BTC`), không theo id của CoinGecko, nên đổi nhà cung cấp thì giá đã lưu vẫn đọc được. Hệ quả: đóng app ngay khi giá vừa hiện có thể mất lần lưu đó | Use case `SaveCoinRates` do Cubit gọi, như `SaveSelectedCurrency`: thêm use case, thêm hàm repository, và Cubit phải nhớ gọi. Loại tiền đã chọn khác ở chỗ nó là hành động của người dùng, không phải hệ quả của việc tải. `await` việc lưu: giá hiện chậm hơn mỗi lần tải |
| Mọi lần đọc và ghi của `CoinRateLocalDataSourceImpl` chạy lần lượt qua một hàng đợi trong chính nó (B09), phủ cả F6 lẫn F7. Một lần lưu là một lượt gồm đọc file cũ, sửa, ghi. Lượt lỗi trả lỗi cho người gọi của nó, lượt sau vẫn chạy | Từ B09 file có hơn một khoá: hai lần lưu chồng nhau xoá khoá của nhau hoặc làm hỏng file. **Vì sao cả việc đọc**: ghi đè cắt file về rỗng trước khi ghi, nên đọc xen vào có thể không thấy gì. Đo trên đĩa thật ngày 2026-12-24, file 2 KB, đọc liên tục suốt lần lưu: 34 trong 300 lần lưu có một lần đọc không ra giá. Xếp hàng còn bảo đảm đọc sau khi gọi lưu thì thấy giá vừa lưu. Hệ quả: data source có state nên phải là singleton (mục 6); đọc có thể đợi một lần lưu đang chạy (dưới 20 ms); một lượt treo thì mọi lượt sau treo theo; hàng đợi chỉ có tác dụng trong một tiến trình, mở hai cửa sổ app thì vẫn có thể mất một lần lưu | Chỉ xếp hàng việc ghi: đọc trúng lúc file đang rỗng. Giữ cả file trong bộ nhớ rồi ghi đè: hai cửa sổ app thì cửa sổ cũ xoá lựa chọn của cửa sổ mới. Mỗi khoá một file: vẫn phải xếp hàng việc ghi cùng khoá, và phải chuyển dữ liệu F6. Khoá file của hệ điều hành: chưa có yêu cầu chạy nhiều cửa sổ |
| Đồng hồ là `typedef Clock = DateTime Function()` trong `core/utils/typedefs.dart`, đăng ký trong DI, tiêm vào repository (B09). `loadedAt` luôn là UTC từ lúc repository gọi `now()`; chỉ formatter đổi sang giờ của máy | REQUIREMENTS mục 3 đòi đồng hồ được truyền qua constructor. Đăng ký trong DI vì integration test chỉ thay biên ngoài qua `sl` (TESTING mục 1). Đặt ở `core/` vì không thuộc feature nào. Một kiểu duy nhất là UTC vì `DateTime` cùng thời điểm mà một bên UTC, một bên giờ máy thì không bằng nhau (`==`), nên giá vừa tải và chính nó đọc lại từ file sẽ khác nhau | `package:clock`: đồng hồ ngầm theo zone, không qua constructor, và thêm một dependency trực tiếp cho một hàm. Interface `Clock` có lớp cài đặt: thêm hai lớp cho một hàm. Giá trị mặc định `DateTime.now` trong constructor, như timeout: integration test không thay được |
| `snapshot` nullable nằm ở lớp cha `CoinRatesState` thay cho danh sách giá chỉ có ở `CoinRatesLoaded` (B09) | Từ F7, giá hiện được ở cả `Loading`, `Error` và `Loaded`, và mọi state phải mang đủ dữ liệu để vẽ lại màn hình (CONVENTIONS mục 2). F8 cần đúng thứ này để giữ giá đang hiện khi tự làm mới bị lỗi. Kiểu của state vẫn chỉ nói tình trạng tải. Lần lỗi im lặng của F8 được phân biệt bằng một trường riêng, `isSilent` (dòng của B10 bên dưới) | Thêm state riêng như `CoinRatesLoadingWithSaved`, `CoinRatesErrorWithSaved`: nhân đôi số state, và câu chặn F10 phải biết cả hai. Trường nullable lặp lại ở từng state: page phải rẽ nhánh theo kiểu để lấy cùng một giá trị. Cubit giữ giá trong trường riêng ngoài state: vẽ lại màn hình phụ thuộc thứ không có trong state |
| Đọc giá đã lưu song song với gọi API; tải lỗi thì đợi việc đọc xong mới báo (B09) | Giá mới không bao giờ phải đợi đĩa. Đợi khi lỗi để thông báo lỗi và giá đã lưu ra trong cùng một state, một lần. Hệ quả: ổ đĩa treo thì lần tải lỗi không báo được, và câu chặn F10 bỏ qua mọi lần tải sau cho tới khi mở lại app. Chấp nhận vì file nhỏ, ở ổ cục bộ. B10 giữ quyết định này: timer của F8 không gỡ được trạng thái treo, nhưng cũng không làm nó tệ hơn, vì mỗi lần đến hạn bị câu chặn bỏ qua nên không có request dồn lại. Đã có giá để hiện thì lần tải không đọc file, nên vẫn tự làm mới được; các lần lưu xếp hàng sau lượt treo, mỗi lần giữ một bản giá nhỏ | Đọc xong mới gọi API: file chậm làm giá chậm. Báo lỗi ngay rồi phát thêm một `Error` khi đọc xong: thông báo bật hai lần, hoặc phải thêm `listenWhen`. Timeout cho việc đọc: thêm một hẹn giờ cho tình huống chưa từng gặp. Đọc giá trước `runApp` như loại tiền: không phủ được lúc đổi loại tiền |
| Nhãn giờ nằm trên thanh đáy, giữa nút loại tiền và Refresh: chữ 15, một dòng; bố cục Nhỏ và xếp dọc chữ 12, hai dòng; `#F8F8F2` với hình đồng hồ, hoặc cam nhạt `#FFB86C` với hình tam giác khi giá không đến từ lần tải gần nhất (B09, B38, B41, B42; F7, F12, F13) | Thanh đáy của F13 thay `AppBar`, nên không còn tên app chia chỗ và ngưỡng 420. Nhãn nằm trong `Flexible`, thiếu chỗ thì xuống dòng chứ không tràn; nhãn dài nhất (`GMT+12:45`) vừa một dòng ở 540 px và ở 928 px với cỡ chữ 225% (đo bằng widget test với Segoe UI). Hình tam giác để người không phân biệt màu vẫn thấy giá cũ. Người dùng quyết vị trí cạnh Refresh, hai dòng và màu cảnh báo | Giữ ngưỡng 420 riêng cho nhãn: thêm một ngưỡng nữa trong khi bố cục Nhỏ đã đúng chỗ cần tách. Đăng ký múi giờ trong DI: một tham số có giá trị mặc định là đủ cho test |
| Timer tự làm mới là một `Timer.periodic` trong `CoinRatesCubit`; chu kỳ (`refreshInterval`, mặc định 60 giây) nhận qua constructor (B10, F8) | F8 gắn timer với vòng đời của Cubit, và mọi lần tải phải qua `fetchRates` để dùng chung một câu chặn (F10). REQUIREMENTS mục 3 đòi timer được truyền qua constructor: app truyền **chu kỳ**, như `timeout` của data source remote, chứ không truyền chính `Timer`, vì thời gian giả của `testWidgets` đã thay được `Timer`. Chu kỳ là giá trị mặc định, không đăng ký trong DI như `Clock`: integration test chạy trong thời gian giả nên không cần thay. Đếm từ lúc **bắt đầu** tải, đúng ST-F8-01. Timer được đặt lại ngay sau `emit(CoinRatesLoading)`: lời gọi bị câu chặn bỏ qua không đụng timer, và gọi sau khi Cubit đóng thì `emit` ném lỗi trước khi có timer mới. Hệ quả: timeout của request phải ngắn hơn chu kỳ (30 và 60 giây) | Truyền hàm tạo timer hoặc một lớp `Ticker`: thêm một trừu tượng chỉ để test, trong khi thời gian giả đã đủ. Timer trong widget: vòng đời khác Cubit, trái F8. Repository trả `Stream` giá: đổi `domain` cho một nhu cầu của màn hình, và mất trạng thái đang tải (F3). Timer một lần, hẹn lại sau mỗi lần tải: một lần đến hạn bị câu chặn bỏ qua là chuỗi dừng hẳn. Đếm từ lúc tải xong: các lần cách nhau 60 giây cộng thời gian tải, lệch ST-F8-01 khi mạng chậm |
| Lỗi im lặng của lần tự làm mới là trường `isSilent` của `CoinRatesError` (B10, F8) | Màn hình vẫn phải biết lần tải đã lỗi để đổi nhãn giờ sang màu cảnh báo (F12), nên state vẫn là `CoinRatesError`; chỉ việc báo lỗi là khác. `fetchRates` đặt trường này theo tham số `isAutoRefresh`, và nó nằm trong `props`. Lỗi lúc mở app vẫn được báo như trước: F8 chỉ làm im lặng lần tự làm mới | State lỗi riêng cho lần tự làm mới: thêm một state chỉ khác ở thông báo, và mọi `switch` phải biết cả hai. Quay về `CoinRatesLoaded` khi lỗi: giá cũ hiện như giá mới, nhãn giữ màu bình thường. Cờ nằm trong Cubit, ngoài state: việc vẽ màn hình phụ thuộc thứ không có trong state. Cờ trên `CoinRatesLoading` rồi so hai state bằng `listenWhen`: muốn biết có báo lỗi hay không thì phải nhìn cả state trước |
| Tự làm mới cũng ẩn thông báo lỗi đang hiện; mở bảng chọn loại tiền thì đếm lại 60 giây (người dùng quyết ngày 2026-12-25; F8, F10) | Ẩn như mọi lần tải thì không có lỗi cũ nằm cạnh lần tải đang chạy, và không phải viết thêm gì. Đếm lại khi mở bảng để app không tự làm mới trong lúc người dùng đang chọn. Hệ quả: giá mới có thể đến muộn hơn, tối đa gần 120 giây. Để bảng mở quá 60 giây thì app vẫn tự làm mới; các mã mờ đi tới khi tải xong, lựa chọn không bị bỏ âm thầm (B43) | Giữ thanh lỗi tới khi có giá mới: thông báo có thể đã cũ, và bấm Retry đúng lúc đang tự làm mới thì bị câu chặn bỏ qua. Đóng bảng khi tự làm mới bắt đầu: bảng đóng trước mắt người đang chọn. Nhớ lựa chọn rồi tải sau: phải sửa F10 |
| Bảng chọn loại tiền là lớp nổi `OverlayPortal.overlayChildLayoutBuilder` gắn vào thanh đáy (B43, F13) | Có sẵn trong Flutter; bảng đi theo thanh đáy khi kéo cửa sổ hay khi thanh thành hai tầng, thẻ không đổi chiều cao, và vẫn đọc state của màn hình | Đặt bảng trong cột của thanh đáy: thẻ đổi chiều cao. Mở bằng một route như dropdown: bảng không đi theo thanh đáy khi kéo cửa sổ, phải truyền Cubit sang. `MenuAnchor`: cách đóng và cách đi phím riêng, phải ghi đè gần hết |
| Quá timeout thì huỷ request bằng `http.AbortableRequest`; mức tối thiểu của `http` là `^1.7.0` (B10, F8) | Trước B10, quá timeout thì app chỉ thôi chờ, request vẫn sống. Có timer thì khi mạng treo, từ giây 60 sẽ có hai request cùng chạy, trái F8, và mỗi phút thêm một kết nối. Đo ngày 2026-12-25 với `http` 1.7.0, 5 request quá giờ: không huỷ thì còn 5 kết nối mở; huỷ thì còn 0, cả khi server không trả lời lẫn khi dừng giữa body. Đây không phải cơ chế chặn thứ hai: câu chặn vẫn chỉ có ở `fetchRates`. **Giới hạn**: `IOClient` chỉ huỷ được khi kết nối đã sẵn sàng. Treo lúc bắt tay TLS hoặc lúc `CONNECT` qua proxy thì huỷ không đóng được kết nối (đo: còn 5 trên 5), nhưng khi đó chưa có request nào được gửi; kết nối sẵn sàng muộn thì bị huỷ ngay và request không tới server (đã thử). **Vì sao `^1.7.0`**: `AbortableRequest` có từ 1.5.0, nhưng tới 1.7.0 mới sửa lỗi không nhả kết nối khi huỷ trước lúc đọc body (CHANGELOG của `http`), và 1.7.0 là bản cổng đang chạy (với hai ca đo ở trên, 1.6.0 cũng nhả hết kết nối). `pubspec.lock` và `windows/` không đổi | Giữ `.timeout()` trần: hai request cùng chạy như trên. `HttpClient.connectionTimeout`: đã thử, cũng không đóng được kết nối treo lúc bắt tay TLS, và không phủ lúc chờ trả lời. Mỗi request một `http.Client`: mất connection pool, và data source phải nhận hàm tạo client thay cho client. Để sang mục sau: B10 không đạt tiêu chí "không bao giờ có hai request chạy cùng lúc" |
| Vẫn ghi đè cả file dù F8 làm app ghi mỗi 60 giây (B10 xét lại B08, B09) | F7 đòi lưu giá kèm giờ sau mỗi lần tải thành công, nên không bớt được lần ghi nào. Đo ngày 2026-12-25, file 1,8 KB, 300 lần ghi mỗi lượt: file thiếu nội dung khoảng 0,5 ms mỗi lần ghi (lâu nhất 3,8 ms); cả lần ghi kèm flush có trung vị 1,4–9,8 ms tuỳ lượt (lâu nhất 64 ms). Với một lần ghi mỗi 60 giây, app bị tắt đột ngột trúng lúc file thiếu nội dung cỡ 1 phần 100.000, mất điện trúng lần ghi cỡ 1 phần 10.000. Trúng thì lần mở sau dùng `defaultCurrency` và chưa có giá đã lưu; lần tải thành công kế tiếp ghi lại file lành (mục 5) | Ghi qua file tạm rồi `rename`: trên Windows, `rename` đè lên file có chỗ khác đang mở thì lỗi `Access is denied` (đo: 140–142 trên 300 khi có một isolate đọc liên tục, 0–1 trên 300 khi không có; ghi đè không lỗi lần nào). File cũ còn nguyên, nhưng loại tiền đã chọn chỉ được lưu một lần lúc chọn, không ai lưu lại, nên F6 mất lựa chọn thường xuyên hơn so với ghi đè. Thử lại khi `rename` lỗi: thêm vòng lặp và độ trễ cho một rủi ro rất nhỏ. Ghi thưa hơn, hoặc chỉ ghi khi giá đổi: giờ trên nhãn của F7 sẽ sai |
| Thông báo lỗi và thanh đáy nằm trong ô `bottomNavigationBar` của `Scaffold`, bật `extendBody` (B42, F13) | `Scaffold` tự đo chiều cao thật của hai thanh và báo cho thân qua `MediaQuery.padding.bottom`, nên phần chừa đúng khi cỡ chữ đổi hay lỗi hiện, ngay trong cùng khung hình | Tính chiều cao bằng hằng số: sai khi chữ lớn. Đo xong rồi dựng lại: chậm một khung hình. Tự viết bộ xếp chỗ: thêm code cho việc `Scaffold` đã làm |
| Câu lỗi được đọc bằng `SemanticsService.sendAnnouncement`, không bằng `liveRegion` (B42, F13) | Engine Windows của Flutter 3.50.1 bỏ qua cờ `liveRegion` (đọc mã nguồn engine). Chỉ lỗi không `isSilent` được đọc | `Semantics(liveRegion: true)`: Narrator không đọc gì |

## 8. Mở rộng

| Muốn | Sửa ở đâu |
| --- | --- |
| Thêm coin | `cryptoList` (domain), `coinGeckoIds` (data source) **và** `_coins` (`crypto_card.dart`: tên, ký hiệu, màu) — ba nơi phải khớp; test `knows the CoinGecko id of every coin the app shows` và `knows the name, symbol and colour of every coin the app shows` báo đỏ nếu quên. Ba cột và chiều cao tối thiểu tính cho ba thẻ, nên đo lại. Giá đã lưu trước đó thiếu coin mới nên được coi là không có cho tới lần tải thành công kế tiếp |
| Thêm currency | `currenciesList`; gọi thử `/simple/price` với loại tiền đó để chắc CoinGecko trả giá. Đo chuỗi giá BTC của loại tiền mới theo quy tắc ở dòng "Cửa sổ tối thiểu" của mục 7. Chuỗi dài nhất quyết cả ba ngưỡng của `_cardLayout`: nếu nó dài hơn `99,999,999.99` thì đổi các ngưỡng, fixture của nhóm F11 và `F13 layout` trong `price_screen_test.dart`, fixture RUB trong `test/integration/min_window_size_flow_test.dart`, rồi xét lại `kMinClientWidth`. Lưới 7 × 3 của bảng chọn vừa khít 21 mã: thêm mã thì kiểm lại chiều cao bảng ở `350 × 470` và các test ghi cứng 21 mã, lưới 7 × 3 và 5 × 5 |
| Đổi nhà cung cấp giá | Viết `CoinRateRemoteDataSource` mới, đổi đăng ký trong `injection_container.dart`; domain và presentation không đổi |
| Đổi chu kỳ tự làm mới | Giá trị mặc định của `refreshInterval` trong `CoinRatesCubit`; REQUIREMENTS mục 3 không cho nhanh hơn 60 giây. Chu kỳ phải dài hơn timeout của data source remote, nếu không lần đến hạn sẽ bị câu chặn F10 bỏ qua. Test dựa vào con số 60: nhóm F8 của cubit, `stale_error_flow_test.dart` và `test/integration/auto_refresh_flow_test.dart`; bài end-to-end chờ 45 giây, phải ngắn hơn chu kỳ |
| Thêm cache / retry | Cache: thêm hàm vào `CoinRateLocalDataSource` có sẵn, thêm khoá vào cùng file `local_store.json`, khóa đặt trong data source. Mọi hàm public mới, đọc hay ghi, phải chạy qua hàng đợi của data source; lưu thì dùng chung đường đọc, sửa, ghi cả file đang có (mục 5, mục 7). Retry: bọc data source remote (decorator). Cubit không đổi |
| Lưu thêm một thiết lập không thuộc việc xem giá (theme, ngôn ngữ…), hoặc feature thứ hai cần loại tiền đã chọn | Tách thiết lập ra repository riêng (ví dụ `SettingsRepository` trong `lib/features/settings/` hoặc `core/`), chuyển `getSelectedCurrency`/`saveSelectedCurrency` sang đó, và ghi một dòng ở mục 7. Trước lúc đó giữ trong `CoinRateRepository` (mục 7) |
| Ghi thêm một loại sự kiện vào log | Lớp cần ghi nhận `AppLogger` qua constructor, đăng ký thêm `sl()` trong `injection_container.dart`, gọi `log()` không đợi. Mức theo phần "Ghi những gì" của F15. Quy tắc ở CONVENTIONS mục 2 |
| Đổi tên thư mục hoặc file lưu (`bitcoin_ticker\local_store.json`, trong data source) | Đổi là đổi chỗ lưu: người dùng mất loại tiền đã chọn và giá đã lưu một lần. Ghi vào CHANGELOG và USER_MANUAL, sửa đường dẫn ở mục 1 |
| Thêm một package (hoặc nâng một package đang có) | Sau `fvm flutter pub get`, `git status windows/` phải sạch. Nếu `windows/flutter/generated_plugins.cmake` đổi thì có plugin native, kể cả FFI plugin bắc cầu, sẽ được build vào bản phát hành: dừng lại, đó là quyết định kiến trúc (CONVENTIONS mục 5; ví dụ `jni` ở dòng lưu trữ của mục 7) |
| Thêm nền tảng Web | Bỏ `dart:io` (`SocketException`) khỏi data source remote; `ClientException` đã đủ để nhận lỗi mạng. Lưu trữ cục bộ dựa trên file và `LOCALAPPDATA`, nên Web (và mọi nền tảng ngoài Windows) cần một cài đặt `CoinRateLocalDataSource` khác; domain và presentation không đổi. Log cũng ghi ra file: nền tảng có `dart:io` (ví dụ Android) chỉ cần truyền thư mục khác vào `AppLogger`, Web thì phải tách phần ghi |

## 9. Testing

| Layer | File test | Kiểm tra |
| --- | --- | --- |
| Data source | `coin_rate_remote_data_source_test.dart` | `cryptoList` khớp `coinGeckoIds`, một request cho mọi coin + đúng thứ tự, coin không hỗ trợ, 429, non-200, 6 kiểu response 200 không dùng được, lỗi không lường trước, lỗi mạng (`ClientException`, `SocketException` trần), timeout; F8: request quá giờ bị huỷ, kể cả khi body dừng giữa chừng |
| Data source (local) | `coin_rate_local_data_source_test.dart` | `MemoryFileSystem(style: FileSystemStyle.windows)`: lưu rồi đọc lại; chưa lưu thì `null`; giá trị không phải chuỗi thì `null`; đọc lỗi (không phải JSON, JSON không phải object, thiếu `LOCALAPPDATA`) và ghi lỗi (thư mục `bitcoin_ticker` là một file, thiếu `LOCALAPPDATA`) ném `CacheException` kèm message; lưu đè được file hỏng. Một bài trên đĩa thật trong thư mục tạm, viết bằng `test()`. Giá đã lưu (F7): đọc lại đúng giá và giờ; loại tiền chưa lưu, `rates` không phải object thì `null`; đọc lỗi ném `CacheException`; lỗi IO khi đọc file cũ thì lưu lỗi và file giữ nguyên; nội dung không phải UTF-8 và `rates` hỏng được ghi đè, giữ khoá khác; hàng đợi: hai lần lưu chồng nhau giữ đủ cả hai (cả trên đĩa thật), đọc giữa lần lưu thấy giá mới và loại tiền mới, lưu lại được sau lần lỗi |
| Model | `coin_rate_model_test.dart` | `fromJson` (cả số nguyên), `toJson` |
| Model | `coin_rates_snapshot_model_test.dart` | `tryFromJson` trả `null` khi thiếu coin, giá là chuỗi, giờ thiếu hoặc không đọc được, không phải object; giờ đọc ra là UTC, kể cả chuỗi không có múi giờ; `toJson` ghi UTC, khoá theo ticker |
| Mapper | `coin_rate_mapper_test.dart` | `toEntity()` giữ nguyên `crypto`, `currency`, `rate`; cả với snapshot |
| Repository | `coin_rate_repository_impl_test.dart` | map entity, `NetworkException` → `NetworkFailure`, `ServerException` → `ServerFailure`; đọc, lưu loại tiền qua local data source, `CacheException` → `CacheFailure` khi đọc và khi lưu; giá tải xong được lưu với giờ UTC từ `Clock`, trả ngay khi việc lưu chưa xong hoặc bị lỗi, không lưu khi tải lỗi; đọc giá đã lưu ra entity, `null`, hoặc `CacheFailure` |
| Use case | `get_coin_rates_test.dart` | chuyển tiếp sang repository |
| Use case | `get_saved_coin_rates_test.dart` | chuyển tiếp sang repository |
| Use case | `get_selected_currency_test.dart` | mã đã lưu nằm trong `currenciesList` thì dùng mã đó; chưa lưu, mã lạ (`XYZ`), chữ thường (`gbp`), đọc lỗi thì `defaultCurrency` |
| Use case | `save_selected_currency_test.dart` | chuyển loại tiền sang repository |
| Cubit | `coin_rates_cubit_test.dart` | state ban đầu, loading → loaded / error, bỏ qua lời gọi khi đang tải (use case một lần), tải lại được sau lỗi, không `emit` khi response về sau lúc Cubit đã đóng; F6: lưu khi bắt đầu tải một loại tiền khác, không lưu khi tải lại cùng loại tiền, giá vẫn hiện khi lưu trả `Left` hoặc chưa bao giờ xong; F7: hiện giá đã lưu trong lúc tải rồi thay bằng giá mới, giữ khi lỗi, đợi việc đọc rồi mới báo lỗi, `?` khi không có hoặc đọc lỗi, giá đã lưu về muộn không đè giá mới và không hiện dưới loại tiền khác, không `emit` khi Cubit đóng trong lúc còn đợi việc đọc, không đợi việc đọc khi có giá mới, không mang giá sang loại tiền khác, `hasFreshPrices` chỉ sau một lần tải thành công; F8 (thời gian giả của `testWidgets`, chu kỳ mặc định): tải lại mỗi 60 giây, đếm lại sau Refresh / Retry / đổi loại tiền / `restartAutoRefresh`, không có request thứ hai khi đến hạn lúc đang tải, lỗi của lần tự làm mới là `isSilent` và giữ giá, vẫn tải tiếp sau lỗi, dừng khi Cubit đóng |
| Formatter | `price_formatter_test.dart` | thập phân, phân cách hàng nghìn, JPY không thập phân; chuỗi không kèm mã loại tiền |
| Formatter | `load_time_formatter_test.dart` | `Prices from 24 Dec, 14:05:32 GMT+7` theo độ lệch được truyền vào (`+5:30`, `+12:45`, `+0`, `-3:30`, `-9:30` lùi ngày), 24 giờ, ngày không đệm số 0; dạng hai dòng |
| Page | `price_screen_test.dart` | giá đã format, `?` khi chưa có giá, thanh tiến trình khi loading, nút Refresh (tắt khi loading), nút loại tiền tắt khi loading (mờ 45%, vẫn hiện loại tiền đang tải, không mở được bảng), bật lại sau Loaded / Error, Retry trên thông báo lỗi, thông báo ẩn khi bắt đầu tải bằng Refresh / Retry / đổi loại tiền (không tự ẩn theo thời gian), không tràn ở 500×400 / 300×300 / 300×200 và cuộn tới cuối không thẻ nào bị che, thanh đáy cách đáy 44 ở 1280×720; ở đúng cỡ tối thiểu đọc từ runner, font Segoe UI: không cuộn, chuỗi giá dài nhất trên một dòng, bảng chọn loại tiền chọn được; F12: nhãn ở cả năm state có giá, màu bình thường hay cảnh báo, `?` và không nhãn khi chưa có giá, nhãn đổi sang giờ của lần tải mới dù giá không đổi, mặc định dùng múi giờ của máy, độ lệch lấy theo lúc tải giá chứ không theo hiện tại; với font thật và nhãn dài nhất: ở cỡ tối thiểu nhãn hai dòng và nút Refresh không bị cắt, cả ở cỡ chữ 225%; F8: lần tự làm mới bị lỗi không có thông báo, mở bảng chọn thì gọi `restartAutoRefresh`; F13 màu (theme thật của app, ở 1280, 700, 350): mọi màu vẽ ra thuộc bảng Dracula kể cả khi đang tải, lỗi, mở bảng chọn, rê chuột lên Refresh; mọi chữ từ 4,5:1, chữ trên kính tính với phía sau là `#F8F8F2`; F13 bố cục (font thật): ba cột hay ba hàng và cỡ giá ở hai phía của mỗi ngưỡng (100% và 125%), giá dài nhất trọn cỡ ở 1160, 540, 350, nét cả ba hình ký hiệu nằm trọn trong thẻ (nét tính theo bảng của thiết kế, không phải hộp chữ) với cỡ theo chiều cao thẻ, không nằm sau chữ ở ba cột và ở 350, 540 × 470, không vẽ khi ba cột chỉ còn dưới 35 px cho hình (2345 × 477 / 476 ở 225%), canh giữa (xếp dọc) hay lệch trái 46 (ba hàng), thẻ xếp dọc ở 225%; điểm ảnh của cả ba hình không chạm mép thẻ (ba cột 1264 × 681, ba hàng 350 × 470). F13 thanh đáy và thông báo (font thật): chỉ thanh đáy, thông báo và bảng chọn là kính, không còn `AppBar` và tên app, thanh cách đáy 44 / 12, thông báo cách thanh 12 / 8, `Retry` đổi màu khi rê chuột, câu lỗi được đọc (trừ lần tự làm mới), lỗi không che giá, ba cột không để kính chạm loại tiền, cuộn tới cuối không thẻ nào sau kính, nhãn dài nhất và hai nút vừa thanh ở hai phía của các ngưỡng; bàn phím: thứ tự Tab, trả focus sau khi tải, Enter và Space, vòng focus, dùng chuột thì focus về nút mà không có vòng; F13 bảng chọn (font thật, ở 350, 540, 1264 và 350 ở 225%, có và không có lỗi): mở ngay trên thanh, không thẻ nào đổi chiều cao, đi theo thanh khi kéo cửa sổ, chiếm chỗ thông báo lỗi rồi trả lại, bốn cách đóng không tải lại và trả focus, chọn thì tải, giữ bảng và focus qua lần tự làm mới, trả focus khi đóng lúc đang tải, khi quay lại cửa sổ đúng lúc đang tải và không giành focus khi cửa sổ ở phía sau, bóng của bảng không đè thanh. Cubit được mock bằng `MockCubit` |
| Widget | `glass_panel_test.dart` | kính làm mờ, tăng độ đậm màu và phủ 78%; mọi màu chữ trên kính từ 4,5:1 khi phía sau là `#F8F8F2` (đọc điểm ảnh) |
| Widget | `currency_panel_test.dart` | đủ 21 mã không cuộn (7 × 3 và 5 × 5, font thật), mã đang dùng nền tím trong vòng focus, chữ lớn theo Windows tới khi đầy ô; mũi tên, Tab không ra khỏi bảng, Enter, Space, bấm chuột, Enter còn giữ không chọn; đang tải thì mờ 45%, không chọn được nhưng mũi tên và Esc vẫn chạy; nhãn cho trình đọc màn hình |
| Widget | `bottom_bar_test.dart` | mũi tên chỉ xuống khi bảng mở; giá cũ có hình tam giác, không chỉ khác màu; trình đọc màn hình bỏ qua đồng hồ, đọc tam giác và `Currency USD` |
| Widget | `crypto_card_test.dart` | tên, mã, giá, loại tiền là bốn chữ riêng; `?` ở chỗ giá; giá là chữ lớn nhất ở cả bốn kiểu (không tính hình ký hiệu); độ mờ, độ đậm của hình ký hiệu và bo góc thẻ ở từng kiểu; phần dưới thanh đáy để trống ở ba cột; trình đọc màn hình đọc một lượt, bỏ hình ký hiệu; tên, ký hiệu, màu của mọi coin trong `cryptoList` |
| Log | `test/core/logging/app_logger_test.dart` | F15, `MemoryFileSystem`: dạng dòng ở `+07:00`, `-03:30`, `+00:00`; stack trace ngay dưới dòng lỗi một dòng; không ghi `DEBUG`; đúng thứ tự; ghi mà không đợi timer; không thư mục thì không làm gì; không ném kể cả khi `toString()` của lỗi ném; thay đường dẫn `%LOCALAPPDATA%` (mọi kiểu dấu phân cách, `%XX`, khác hoa thường, tên đăng nhập nhiều dấu câu, trong stack trace) |
| Log | `test/core/logging/log_file_writer_test.dart` | tên file theo giờ máy, trùng giây, số đã xoá, hai logger cùng lúc; đĩa thật: tám cửa sổ mở cùng lúc, mỗi cửa sổ một isolate, ra tám file (10 vòng), đọc được giữa hai lần ghi; qua nửa đêm, sự kiện ghi muộn, đổi giờ mùa; đúng 10 MB, thừa một byte thì cắt đúng ranh giới ký tự; dòng đầu `started` / `continued from`, `log` trước `start` |
| Log | `test/core/logging/log_limits_test.dart` | giữ 5 ngày và chỉ đụng tên đúng dạng; đúng 50 MB, xoá cũ nhất trừ file đang ghi, `-10` sau `-9`, file không xoá được; thư mục hỏng, ghi nửa chừng, file đang ghi bị xoá, file liệt kê đã mất; lượt treo, lệnh treo chạy xong muộn (không thành file trước, byte của nó tính vào 50 MB), tối đa ba lượt treo, ghi được lại thì không còn bỏ sự kiện; tên có số quá lớn; hàng đợi 10 MB khi không ghi được |
| Log | `test/core/logging/uncaught_errors_test.dart` | lỗi giao diện và lỗi bất đồng bộ được ghi một lần, handler cũ vẫn chạy một lần, giá trị trả về giữ nguyên (`false` khi không có), đĩa lỗi không sinh thêm lỗi |
| Unit | `test/injection_container_test.dart` | `appVersion` trùng `version` trong `pubspec.yaml` |
| Unit | `test/main_test.dart` | đọc `lib/main.dart`: `logUncaughtErrors` được gọi sau `init()` và trước `runApp` |
| Unit | `test/windows_runner_test.dart` | tên cửa sổ trong `windows/runner/main.cpp` là `Coin Ticker` |
| Integration | `test/integration/price_flow_test.dart` | app dựng bằng `init()` thật và `createApp()`, chỉ `http.Client` bị thay bằng `MockClient` và `FileSystem` bằng `MemoryFileSystem` (như mọi bài integration): mở app thấy giá USD, đổi loại tiền thấy giá mới, bấm Refresh thì thấy giá mới, 429 thì thấy `Too many requests, try again in a minute` và Retry mà không có `429` nào trên màn hình, Retry khi API đã ổn thì thấy giá |
| Integration | `test/integration/currency_picker_flow_test.dart` | F9, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` để app ở trạng thái đang tải: nút loại tiền tắt và hiện loại tiền đang tải khi đổi loại tiền, khi mở app, khi Refresh, khi Retry; bấm vào không mở bảng; bật lại sau khi tải xong và sau lỗi mạng (vẫn hiện loại tiền vừa lỗi, chọn tiếp được) |
| Integration | `test/integration/stale_error_flow_test.dart` | F10, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ response bằng `Completer` và đếm request: thông báo lỗi ẩn ngay khi bắt đầu tải bằng Refresh, Retry, đổi loại tiền (đổi loại tiền: một request, màn hình và nút loại tiền kết thúc ở loại tiền mới); tải lại lỗi tiếp thì chỉ còn lỗi mới; bấm Refresh hai lần, Retry rồi Refresh trước khi màn hình kịp vẽ lại, hay bấm Refresh / nút loại tiền khi đang tải đều chỉ có một request; không tải lại thì thông báo lỗi và Retry vẫn còn sau 55 giây (giây 60 là lần tự làm mới của F8) |
| Integration | `test/integration/min_window_size_flow_test.dart` | F11, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` trả giá theo loại tiền và ghi lại request; cỡ cửa sổ tối thiểu đọc từ hằng trong `windows/runner/flutter_window.cpp`, đo bằng Segoe UI trên nền Windows: ở cỡ đó, khi mở app, sau khi chọn `RUB` (BTC `99,999,999.99`) và `IDR`, ba giá trọn trên một dòng, không bị thu nhỏ, trong thẻ và trong cửa sổ, thanh đáy trong cửa sổ, không phần nào cuộn được; mở bảng chọn và chọn `RON` thì có đúng một request `ron` và thấy giá `RON`; ở 1280×720 và 1920×1080 ba thẻ là ba cột đều nhau, thanh đáy cách đáy 44, không cuộn |
| Integration | `test/integration/remember_currency_flow_test.dart` | F6, viết từ REQUIREMENTS (`tester`); `init()` thật, một `MemoryFileSystem` giữ qua các lần "mở lại app" (`sl.reset()`, `init()`, thay lại biên ngoài, `createApp()`): lần đầu mở là `USD`; chọn `SGD` rồi mở lại thì nút loại tiền và ba thẻ là `SGD`, chỉ một request `sgd`, vẫn nhớ qua nhiều lần mở lại, nhớ lần chọn cuối, nhớ cả loại tiền chọn lúc mất mạng; file có `GBP` thì khung hình đầu đã là `GBP`, không hiện `USD`; file có mã lạ, chữ thường, chuỗi rỗng, số, thiếu khoá, mảng, `null`, không phải JSON, cụt, rỗng, hay thư mục `bitcoin_ticker` là một file thì mở bằng `USD` có giá, không thông báo lỗi; chọn mới thì ghi đè file hỏng; không ghi được thì giá loại tiền mới vẫn hiện, không thông báo lỗi, Refresh và chọn tiếp vẫn chạy, mở lại là `USD` |
| Integration | `test/integration/cached_prices_flow_test.dart` | F7, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ được response, `Clock` cố định, một `MemoryFileSystem` giữ qua các lần "mở lại app": giá và giờ lưu theo từng loại tiền; giá lưu kèm nhãn khi mở app và đổi loại tiền; dạng và vị trí nhãn; nhãn mang giờ mới sau mỗi lần tải thành công (F12); giữ giá khi tải lỗi và timeout; Refresh, Retry; `?` khi chưa từng tải; file lưu hỏng; loại tiền đã chọn (F6) còn nguyên |
| Integration | `test/integration/auto_refresh_flow_test.dart` | F8, viết từ REQUIREMENTS (`tester`); `init()` thật, `http.Client` giả ghi thời điểm từng request theo giờ giả của `testWidgets` và chỉ đóng request treo khi app huỷ nó: tự tải lại đúng ở giây 60, không sớm hơn, một request cho cả ba coin; trong lúc tải giá cũ ở nguyên, nút Refresh và nút loại tiền tắt; vẫn chạy khi cửa sổ thu nhỏ; giá tự tải được lưu cho lần mở sau và nhãn mang giờ của lần tự tải; server không trả lời hoặc ngừng giữa body thì không bao giờ có hai request cùng mở; đếm lại sau Refresh, Retry, đổi loại tiền, mở bảng chọn (chuột và bàn phím), mở lâu hơn 60 giây thì vẫn tự tải; lỗi của lần tự tải (mất mạng, 429, 500, response hỏng, timeout) không có thông báo, giữ giá và nhãn, ẩn thông báo cũ, tự phục hồi; lỗi của Refresh, Retry, đổi loại tiền vẫn có thông báo; đóng app (kể cả giữa lúc đang tải) thì không còn request |
| Integration | `test/integration/price_time_label_flow_test.dart` | F12, viết từ REQUIREMENTS (`tester`); `init()` thật, `MockClient` giữ được response và trả cùng con số cho mọi lần tải, `Clock` cố định, `MemoryFileSystem` làm hỏng được lệnh ghi; chuỗi nhãn mong đợi tính theo múi giờ của máy chạy test: dạng ngày, giờ 24 giờ, giây, GMT; giờ và màu giữ nguyên khi Refresh và tự làm mới đang chạy, đổi giờ dù số không đổi, cam nhạt sau lỗi và timeout, ghi lỗi vẫn màu thường; giá từ bản lưu mang giờ của nó; thẻ `?` không có nhãn; tương phản hai màu từ 4,5:1; ở cỡ tối thiểu (Segoe UI) nhãn hai dòng, không cắt nhãn, nút loại tiền, nút Refresh, kéo rộng thì về một dòng |
| Integration | `test/integration/dracula_ui_flow_test.dart` | F13 (màu, thẻ giá, bố cục) và F1 trên thẻ mới, viết từ REQUIREMENTS (`tester`); `init()` thật, chỉ thay `http.Client` và `FileSystem`, đo bằng Segoe UI: ở 1280×720, 700×600, 350×470, khi đang mở, đã có giá, đang tải lại, lỗi, mở bảng chọn và ở chú thích `Refresh`, mọi màu vẽ ra (trừ bóng) thuộc bảng Dracula và mọi chữ không bị khóa đạt 4,5:1 với từng điểm ảnh phía sau nó; BTC tím, ETH hồng, LTC cyan; thẻ nền đặc, bốn chữ riêng, giá lớn nhất, `?` khi chưa có giá, ký hiệu coin không được đọc; JPY không thập phân; ba hàng đổi thành ba cột ở 1160 px (cỡ chữ 125%: 1397 px), giá dài nhất trọn cỡ ở mọi bề rộng từ 350 tới 1920 mà không tải lại; cửa sổ cao 250 px thì kéo được cho tới khi không thẻ nào bị che |
| Integration | `test/integration/glass_bottom_bar_flow_test.dart` | F13 (thanh đáy, thông báo lỗi, kính, cuộn dưới thanh) và F3, viết từ REQUIREMENTS (`tester`); `init()` thật, chỉ thay `http.Client`, `FileSystem`, `Clock`; đo bằng Segoe UI thật: các cỡ cửa sổ và cỡ chữ, thanh đáy đủ phần và không đè nhau, thông báo đủ năm câu lỗi, ngay trên thanh đáy và không che chữ nào trên thẻ, cuộn tới cuối thì không thẻ nào nằm dưới kính, chỉ thanh đáy và thông báo là kính khi bảng chọn đóng, chữ trên kính đủ tương phản trên nền sáng nhất |
| Integration | `test/integration/currency_panel_flow_test.dart` | F13 (bảng chọn loại tiền) và F2, F6, F8, F9, F10 khi thao tác qua bảng, viết từ REQUIREMENTS (`tester`); `init()` thật, chỉ thay `http.Client` và `FileSystem`, đo bằng Segoe UI: đủ 21 mã ngay trên thanh đáy, không cuộn, từ 350×470 (cả cỡ chữ 225%) tới 1920×1080 và khi kéo cửa sổ lúc bảng mở; mã nào cũng chọn được và tải đúng một lần; mã đang dùng là ô duy nhất tô khác, kể cả mã nhớ từ lần trước; sáu cách đóng không chọn (kể cả khi đang tự làm mới) không đổi loại tiền, không tải; đang tải thì mã mờ và không chọn được; toàn bộ luồng bằng bàn phím, mũi tên tới đúng ô kề, luôn thấy đang đứng ở đâu (đọc từ điểm ảnh); bảng là kính và chữ đủ tương phản trên nền sáng nhất |
| Integration | `test/integration/log_file_flow_test.dart` | F15, viết từ REQUIREMENTS (`tester`); `AppLogger` thật trên `MemoryFileSystem`, đồng hồ và độ lệch GMT cố định (không phụ thuộc múi giờ máy chạy test), hai logger trên một đĩa là hai lần mở hoặc hai cửa sổ: tên file, cùng giây, UTF-8; dạng dòng, bỏ `DEBUG`, đúng thứ tự trong 1 giây, stack trace ngay dưới; qua nửa đêm; đúng 10 MB, sự kiện không vừa sang file mới nguyên vẹn, đếm theo byte, ` [truncated]`; giữ 5 ngày; đúng 50 MB và hơn 1 byte, xoá cũ nhất trước; thay `%LOCALAPPDATA%` (cả `/`, URI, khác hoa thường); ghi lỗi, ghi nửa chừng, ghi treo, không xoá được, không tạo được thư mục, thư mục bị xoá, không có `LOCALAPPDATA`: không ném, lần sau ghi lại |
| Integration | `test/integration/log_file_app_flow_test.dart` | F15 qua app, viết từ REQUIREMENTS (`tester`); `init()` thật, `http.Client`, `FileSystem`, `Clock` bị thay: mở app có một file với dòng đầu mang `appVersion` (trùng `version` của `pubspec.yaml`), mở lại thêm file; lỗi khi dựng giao diện, lỗi framework báo và lỗi bất đồng bộ được ghi `ERROR` kèm stack trace, vẫn tới handler cũ; log hỏng theo mọi kiểu thì app vẫn mở, hiện giá, đổi loại tiền, lưu, Refresh, không thông báo nào |
| End-to-end | `integration_test/app_test.dart` | `main()` thật trên Windows, API CoinGecko thật, không thay gì: trong 45 giây trong thẻ BTC có một chữ là số và một chữ là mã loại tiền, và nhãn mang giờ của một giây kể từ lúc bài bắt đầu (giá đã lưu có giờ cũ hơn nên không tính), với mã bất kỳ trong `currenciesList`, vì máy có thể đã lưu loại tiền khác (không khẳng định giá trị); rồi chọn một mã khác qua bảng chọn, đợi giá mới theo mã đó và chọn lại mã ban đầu; thông báo lỗi thì đỏ kèm message. Sau lần thấy giá đầu, file log mới nhất trong `%LOCALAPPDATA%\bitcoin_ticker\logs` thật là của lần chạy này, đọc được khi app đang chạy và dòng đầu mang phiên bản app (F15). Không nằm trong `tool/check.sh`; chạy bằng `fvm flutter test integration_test -d windows` |

```bash
bash tool/check.sh    # format → analyze --fatal-infos → test unit + widget (tuần tự) → test integration → độ phủ từng tầng
```

`tool/check.sh` đo độ phủ dòng của `lib/features/*/domain/` và `lib/features/*/data/` thành hai báo cáo, mỗi báo cáo một file lcov và một dòng có nhãn: unit + widget (mọi test trong `test/` trừ `test/integration/`) phải ≥ 90%, integration (`test/integration/`) phải ≥ 70%. Tách ra để integration test chạy qua một nhánh không che được unit test của nhánh đó đã bị xoá. `tool/check_coverage.dart` nhận đường dẫn lcov (tuyệt đối hoặc tính từ gốc project), nhãn không rỗng và ngưỡng là số từ 0 tới 100; tham số sai thì thoát mã 64. File không có trong file lcov của báo cáo chỉ được bỏ qua khi nó chỉ chứa khai báo (abstract interface, hằng `const`); quy tắc ghi ở đầu script.
