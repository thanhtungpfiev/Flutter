# B09 — F7: Hiện giá đã lưu

Yêu cầu: F7 (giữ F2, F5, F6, F9, F10, F11) trong REQUIREMENTS.md · Trạng thái: đã cài đặt · Ảnh hưởng kiến trúc: có — state đổi hình dạng (mọi state mang được giá), đồng hồ là một biên ngoài mới trong DI và một typedef trong `lib/core/`, data source local giữ hàng đợi đọc, ghi. `architect` đã soát, kết luận ở mục cuối

## Quyết định đáng chú ý

- Mỗi lần tải thành công, app lưu giá ba coin kèm thời điểm tải, riêng cho từng loại tiền, vào file `local_store.json` có sẵn của F6. Không thêm package.
- Mở app hoặc đổi loại tiền: app gọi CoinGecko ngay, đồng thời đọc giá đã lưu và hiện nó kèm nhãn `Prices from 24 Dec, 14:05` (giờ của máy, 24 giờ). Giá mới về thì nhãn mất; tải lỗi thì giá và nhãn ở lại. File chậm hay hỏng không làm chậm giá mới.
- Refresh hoặc Retry khi đang có giá: giá ở nguyên trên thẻ. Giá vừa tải xong ở lần trước thì không có nhãn trong lúc tải, chỉ khi lần tải lại bị lỗi nhãn mới hiện. Nhãn đang hiện sẵn thì ở lại tới khi có giá mới.
- Nhãn nằm trên `AppBar`, sát bên trái nút Refresh, một dòng, chữ **11 px**. Chữ 12 px không vừa: ở cửa sổ tối thiểu, nó cắt mất phần cuối của tên app (số đo ở mục Bố cục nhãn). Nhãn hiện hay mất không làm thành phần nào xê dịch.
- Mọi lần đọc, ghi file xếp hàng, xong lần trước mới tới lần sau; phủ cả loại tiền đã chọn của F6. Nếu không, hai lần ghi chồng nhau làm mất dữ liệu của nhau hoặc làm hỏng file (đã thử, xem Test).
- Đã loại: đọc file xong mới gọi API (file chậm làm giá chậm); chỉ xếp hàng việc ghi (đọc trúng lúc file ghi dở thì mất giá đã lưu); giữ cả file trong bộ nhớ rồi ghi đè (mở hai cửa sổ app thì cửa sổ cũ xoá lựa chọn của cửa sổ mới).

## Thay đổi theo lớp

| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |
| core | `utils/typedefs.dart` | sửa | `Clock`, để integration test thay được đồng hồ qua `sl` |
| domain | `entities/coin_rates_snapshot.dart` | thêm | Giá ba coin và thời điểm tải; comment nói rõ `loadedAt` luôn là UTC |
| domain | `repositories/coin_rate_repository.dart`, `usecases/get_coin_rates.dart` | sửa | `getCoinRates` trả `CoinRatesSnapshot`; thêm `getSavedCoinRates` |
| domain | `usecases/get_saved_coin_rates.dart` | thêm | Chuyển tiếp; dùng lại `GetCoinRatesParams` |
| data | `models/coin_rates_snapshot_model.dart`, `mappers/coin_rate_mapper.dart` | thêm, sửa | `tryFromJson` kiểm kiểu từng bước, trả `null` khi thiếu bất kỳ coin nào trong `cryptos`, giá không phải số, thời điểm không đọc được; thời điểm trả về luôn là UTC. `toEntity()` |
| data | `datasources/coin_rate_local_data_source.dart` | sửa | Khoá `rates`; hàng đợi `_inTurn`; một lần lưu là đọc file cũ, sửa khoá của mình, giữ khoá khác, ghi cả file. Đọc bằng `readAsBytes()` rồi tự giải mã, vì `readAsString()` ném `FileSystemException` cho cả lỗi IO lẫn nội dung không phải UTF-8. Dùng lại hai message `CacheException` đang có. Khi file cũ có vấn đề: xem bảng dưới |
| data | `repositories/coin_rate_repository_impl.dart` | sửa | Tải xong thì lấy `now().toUtc()`, lưu bằng `unawaited` qua một hàm riêng nuốt `CacheException`, trả giá ngay. Đọc lỗi thì `Left(CacheFailure)` |
| presentation | `cubit/coin_rates_cubit.dart`, `coin_rates_state.dart` | sửa | Xem Luồng |
| presentation | `formatters/saved_time_formatter.dart` | thêm | `DateFormat('d MMM, HH:mm', 'en_US')` trên `loadedAt.toLocal()`; nơi duy nhất gọi `toLocal()` |
| presentation | `pages/price_screen.dart` | sửa | Giá lấy từ `state.snapshot`, `null` thì `?`. Nhãn là phần tử đầu của `AppBar.actions`, trước nút Refresh. Không có nhãn khi `snapshot` là `null`, khi state là `CoinRatesLoaded`, hoặc `CoinRatesLoading` có `hasFreshPrices` |
| DI | `injection_container.dart` | sửa | external: `Clock` → `DateTime.now` (lazy); `GetSavedCoinRates`; repository nhận `now`. Data source local là **lazy singleton**: hai instance là hai hàng đợi trên cùng một file |

| File cũ | Hàm đọc | Hàm lưu |
| --- | --- | --- |
| Không phải UTF-8, không phải JSON object | `CacheException('Could not read saved settings')` | Coi là rỗng, ghi file mới lành |
| JSON object nhưng `rates` không phải object | giá: `null`; loại tiền: như thường | Thay `rates` bằng object mới, giữ khoá khác |
| Lỗi IO khi đọc | `CacheException('Could not read saved settings')` | `CacheException('Could not save settings')`, file giữ nguyên |

```dart
typedef Clock = DateTime Function();
class CoinRatesSnapshot extends Equatable { const CoinRatesSnapshot({required this.rates, required this.loadedAt}); final List<CoinRate> rates; final DateTime loadedAt; } // loadedAt: always UTC
// CoinRateRepository
ResultFuture<CoinRatesSnapshot> getCoinRates({required List<String> cryptos, required String currency}); // also saves them
ResultFuture<CoinRatesSnapshot?> getSavedCoinRates({required List<String> cryptos, required String currency}); // null: nothing usable saved
class GetCoinRates implements UseCase<CoinRatesSnapshot, GetCoinRatesParams> { const GetCoinRates(CoinRateRepository repository); }
class GetSavedCoinRates implements UseCase<CoinRatesSnapshot?, GetCoinRatesParams> { const GetSavedCoinRates(CoinRateRepository repository); }
class CoinRatesSnapshotModel extends Equatable {
  const CoinRatesSnapshotModel({required List<CoinRateModel> rates, required DateTime loadedAt}); // loadedAt: always UTC
  static CoinRatesSnapshotModel? tryFromJson(Object? json, {required List<String> cryptos, required String currency});
  DataMap toJson(); // {"loaded_at": "2026-12-24T07:05:00.000Z", "prices": {"BTC": 46942.5, "ETH": 1466.0, "LTC": 39.36}}
}
// CoinRateLocalDataSource, thêm. File: {"selected_currency": "GBP", "rates": {"USD": <toJson()>, "GBP": …}}
Future<CoinRatesSnapshotModel?> getSavedRates({required List<String> cryptos, required String currency});
Future<void> saveRates(CoinRatesSnapshotModel snapshot, {required String currency});
CoinRateLocalDataSourceImpl({required FileSystem fileSystem, required String? localAppDataPath}); // no longer const: owns the queue
Future<T> _inTurn<T>(Future<T> Function() action); // runs after every earlier action; an action that fails does not stop the next
const CoinRateRepositoryImpl(CoinRateRemoteDataSource remote, CoinRateLocalDataSource local, {required Clock now});
CoinRatesCubit({required GetCoinRates getCoinRates, required GetSavedCoinRates getSavedCoinRates, required SaveSelectedCurrency saveSelectedCurrency});
sealed class CoinRatesState extends Equatable { const CoinRatesState(this.currency, {this.snapshot}); final String currency; final CoinRatesSnapshot? snapshot; } // props: both
const CoinRatesInitial(super.currency);
const CoinRatesLoading(super.currency, {super.snapshot, this.hasFreshPrices = false}); final bool hasFreshPrices; // the load right before this one brought [snapshot]; props: + hasFreshPrices
const CoinRatesLoaded(super.currency, CoinRatesSnapshot snapshot) : super(snapshot: snapshot);
const CoinRatesError(super.currency, this.message, {super.snapshot}); // props: + message
String formatPricesFrom(DateTime loadedAt); // "Prices from 24 Dec, 14:05"
```

## Luồng

1. `fetchRates`, sau câu chặn F10: `onScreen` là `state.snapshot` nếu cùng loại tiền, khác loại tiền thì `null`. Phát `Loading(currency, snapshot: onScreen, hasFreshPrices: cùng loại tiền và state trước là Loaded)`. `onScreen` là `null` thì gọi `GetSavedCoinRates` (không đợi), **trước** `SaveSelectedCurrency`, để việc đọc không phải xếp sau việc ghi. Rồi gọi `GetCoinRates`.
2. Giá đã lưu đọc xong: chỉ phát `Loading(currency, snapshot: saved)` khi Cubit chưa đóng, state vẫn là `Loading` của đúng loại tiền đó và `snapshot` còn `null`. Điều kiện cuối giữ cho kết quả đọc về muộn không đè giá mới hơn. `Left` coi như không có.
3. Tải thành công: phát `Loaded` ngay, không đợi việc đọc. Tải lỗi: đợi việc đọc ở bước 1 xong, kiểm lại `isClosed` và loại tiền, rồi phát `Error(currency, message, snapshot: onScreen hoặc saved)`; không có gì thì `?`.
4. Nhãn qua nhiều lần tải: `Loaded` (không) → Refresh, `Loading` có `hasFreshPrices` (không) → lỗi, `Error` (có) → Retry, `Loading` (có, vì state trước là `Error`) → `Loaded` (không).
5. Hàng đợi: cả bốn hàm public của data source local chạy qua `_inTurn`. Một lần lưu là **một** lượt gồm cả đọc file cũ, sửa và ghi; đọc file cũ ngoài lượt thì hai lần lưu vẫn mất khoá của nhau. Lỗi trả về cho người gọi của lượt đó, lượt sau vẫn chạy.
6. Lưu lỗi (ổ đầy, thư mục là file): giá vẫn hiện, không báo. Trong phiên đó, Refresh lỗi vẫn giữ được giá vì giá nằm trong state.

## Bố cục nhãn

`Text(formatPricesFrom(snapshot.loadedAt), style: TextStyle(fontSize: 11, letterSpacing: 0))`; màu lấy theo `AppBar`. Đo trên engine Windows thật, cửa sổ rộng 350, đủ 12 tháng với ngày hai chữ số. Dài nhất là tháng 5, `Prices from 28 May, 23:59`. Tên app cần 143,7 px, `AppBar` chừa hai khoảng 16 px, nút Refresh 40 px, nên nhãn chỉ được rộng tối đa 134,3 px:

| Chữ nhãn | Nhãn dài nhất | Kết quả |
| --- | --- | --- |
| 14 px | 158,5 px (widget test, chưa kể giãn chữ) | cắt tên app |
| 12 px, giãn chữ mặc định 0,25 / 0 | 142,1 / 135,9 px | cắt tên app 7,8 / 1,5 px |
| 11 px, giãn chữ mặc định 0,25 | 130,8 px | vừa, dư 3,6 px |
| **11 px, giãn chữ 0** | **124,5 px** | **vừa, dư 9,8 px**: tên app x 16–159,7, nhãn 185,5–310, Refresh 310–350 |

- Cửa sổ rộng: nhãn vẫn dính bên trái nút Refresh ở góc phải (rộng 1280: nhãn kết thúc ở x 1240, Refresh 1240–1280), tên app ở góc trái. SnackBar ở đáy không bao giờ che nhãn. Thân màn hình không đổi, nên F11 giữ nguyên.
- Đã loại: hai dòng 12 px, vì muốn ngắt đúng sau `from` phải chèn ký tự xuống dòng, tức là đổi chuỗi của nhãn.
- **Đo thiếu font emoji thì xanh giả.** Emoji trong tên app lấy từ font Segoe UI Emoji (rộng 30,2 px). Chỉ nạp `segoeui.ttf` thì emoji chỉ rộng 14,2 px, và nhãn 12 px trông như vừa. Test bố cục phải nạp thêm `%WINDIR%\Fonts\seguiemj.ttf` thành `Segoe UI Emoji`, và bọc màn hình bằng `ThemeData(fontFamilyFallback: ['Segoe UI Emoji'])` tạo **trong** thân test (tạo ngoài thì theme không theo nền Windows). Làm vậy tên app đo được 143,66 px, khớp engine thật.

## Test cần viết

| Tầng · test | Tiêu chí |
| --- | --- |
| Data source: `keeps both when the currency and prices are saved at the same time`, `Future.wait` hai lần lưu, bảng hai thứ tự; đọc lại phải ra đủ cả hai. Thêm `keeps the prices of two currencies saved at the same time` | ghi lần lượt, phủ F6 |
| Data source: `reads the prices of a save that is still running` (gọi lưu, không đợi, gọi đọc) · `saves again after a failed save` (thư mục là file, lưu lỗi, xoá file, lưu lại trên cùng instance) | ghi lần lượt |
| Data source: `keeps the file when the old content cannot be read` — `MemoryFileSystem(opHandle:)` ném `FileSystemException` ở `FileSystemOp.read`; `saveRates` ném `CacheException('Could not save settings')`, `selected_currency` còn nguyên · `replaces content that is not UTF-8 when saving` · `replaces rates that is not an object and keeps the currency` | hỏng khác lỗi IO |
| Data source: `returns the prices it saved with their time` · `returns null for a currency that was never saved` · `returns null when rates is not an object` · `throws CacheException when saved prices cannot be read` (không phải JSON; thiếu `LOCALAPPDATA`) · thêm hai lần lưu chồng nhau vào nhóm đĩa thật | lưu theo loại tiền; hỏng |
| Model, bảng: `is unusable when` thiếu coin, giá là chuỗi, thời điểm sai hoặc thiếu, không phải object; `reads the time as UTC`; `toJson` ghi UTC. Mapper: giữ đủ trường | dữ liệu hỏng |
| Repository: `saves loaded prices with the time from the clock` (đồng hồ trả giờ máy, mong đợi UTC, ở cả giá trả về lẫn giá đem lưu) · `returns prices while saving has not finished` · `returns prices even when saving fails` · `does not save when loading fails` · đọc ra entity, `null`, `CacheException` → `CacheFailure` | lưu mỗi lần thành công; đồng hồ |
| Use case: chuyển đúng tham số | — |
| Cubit: `shows saved prices while loading, then the new ones` · `keeps saved prices when loading fails` · `waits for the saved prices before reporting a failure` · `shows no prices when loading fails and nothing is saved` · `treats unreadable saved prices as none` | hiện, thay, giữ, `?`, hỏng |
| Cubit: `does not let late saved prices replace newer ones` (giá mới về, Refresh, rồi việc đọc đầu mới xong; đỏ khi bỏ điều kiện `snapshot` còn `null`) · `shows new prices while reading saved ones has not finished` · `does not carry prices over to another currency` | F2; không hiện giá loại tiền khác |
| Cubit: `keeps the prices on screen as fresh when reloading after a successful load` (`hasFreshPrices: true`, không đọc file) · `does not mark prices as fresh when reloading after a failure` · `does not mark saved prices as fresh` | tải lại cùng loại tiền |
| Formatter: `Prices from 24 Dec, 14:05` từ giờ UTC tương ứng; `Prices from 4 Dec, 09:05` | nhãn |
| Page: giá và nhãn ở `Loading` và `Error` có `snapshot`; giá nhưng không nhãn ở `Loaded` và ở `Loading` có `hasFreshPrices`; `?` và không nhãn khi không có `snapshot` | nhãn |
| Page, cỡ tối thiểu, hai font thật, `Error` với `28 May, 23:59`: `fits the app name, the label and Refresh on the app bar at the minimum window size` — tên app không bị cắt (`getMaxIntrinsicWidth` ≤ bề rộng được cấp), nhãn một dòng, nằm giữa tên app và nút Refresh; ba thẻ và dropdown vẫn không phải cuộn. Đỏ khi đổi nhãn thành 12 px | nhãn cạnh Refresh; F11 |

- **Bằng chứng test hàng đợi đỏ khi thiếu** (thử trên bản sao tạm): bỏ xếp hàng thì trên `MemoryFileSystem` cả hai thứ tự lưu đều mất một khoá, lần nào cũng vậy, và lần đọc giữa chừng ra `null`. Trên đĩa thật đỏ 5/5 lần, trong đó 3 lần file thành JSON hỏng, ví dụ `{"USD":1}d_currency":"GBP"}`. Người cài đặt làm lại bước này: đổi thân `_inTurn` thành `=> action()`, thấy đỏ, trả lại.
- Test cubit giữ hai lời gọi bằng `Completer` để thứ tự về là chủ ý; `setUp` stub `GetSavedCoinRates` trả `Right(null)`. Test có sẵn đổi `eurRates` thành snapshot; `DateTime` không có constructor `const`, nên một số `const` phải bỏ. `intl` cũng có `TextDirection`: import kèm `show DateFormat`.
- E2E `integration_test/app_test.dart` phải sửa: từ mục này, giá đã lưu của máy hiện ngay cả khi API hỏng, nên bài sẽ xanh giả. Chỉ đạt khi có giá BTC **và** không còn chữ `Prices from` trên màn hình.
- Nhắc `tester`:
  - Đồng hồ là đăng ký `Clock` của `init()`, thay như `http.Client`.
  - Khung hình đầu còn là `?`; kiểm giá đã lưu sau một lần `pump()`, khi request còn bị giữ.
  - `CoinRateLocalDataSource` là lazy singleton, để nó tự được dựng trong thân `testWidgets`. Dựng nó (hoặc gọi `sl` lấy nó, repository, use case, Cubit) trong `setUp` rồi dùng trong `testWidgets` thì lượt đầu của hàng đợi không bao giờ chạy và bài treo tới timeout.
  - Trong app dựng bằng `createApp()`, tên app đo trong test hẹp hơn thật 16 px (thiếu font emoji). Việc tên app không bị cắt do widget test kiểm.

## Tài liệu phải cập nhật

- ARCHITECTURE: `architect` đã viết mục 1 (trừ số test), 2, 3, 5, 6, 8 và phần lớn mục 4, 7. Implementer đối chiếu với code, rồi thêm: mục 1 số test; mục 4 trường `hasFreshPrices` và khi nào có nhãn; mục 7 một dòng về vị trí và cỡ chữ của nhãn (số đo ở trên); mục 9 các test mới. Mục 1 đang ghi app hiện giá "kèm giờ tải": đổi thành "ngày và giờ tải".
- TESTING: mục 3 (font emoji khi đo `AppBar`), mục 4 (`Clock`; không dựng data source local trong `setUp`), mục 5 (E2E).
- MANUAL_TEST: ST-F7-01, 02, 03 thành `Áp dụng`, dời lên mục 6. Sửa ba ca nay lệch F7: ST-F1-01 bước 1 (`?` chỉ khi chưa có giá đã lưu), ST-F2-01 bước 2 (tương tự), ST-F5-01 bước 5 (ba thẻ giữ giá, nhãn hiện cạnh nút Refresh, thay vì `?`).
- USER_MANUAL: mục 1 (gỡ bỏ), 2 (nhãn trên thanh tiêu đề), 3 (lúc tải và lúc bấm Refresh), 4 (câu "Giá trên thẻ trở về `?`"), 5 (xem giá cũ khi mất mạng; dữ liệu được lưu). CHANGELOG nhóm **Thêm** (F7). BACKLOG tick B09; `design/README.md` thêm dòng B09.

## Ngoài phạm vi

- Timer và lỗi im lặng của F8. Hạn dùng của giá đã lưu, xoá giá cũ. Khoá file giữa hai cửa sổ app. Ghi qua file tạm rồi đổi tên. Logging. Không đụng `windows/`.

## Rủi ro và câu hỏi mở

- Không còn câu hỏi mở. Người dùng đã quyết vị trí nhãn, lúc nào nhãn hiện khi tải lại, và nhãn có cả ngày (2026-12-24); F7 đã sửa theo.
- Mở app hoặc đổi loại tiền thì thẻ hiện `?` khoảng một, hai khung hình trước khi giá đã lưu hiện ra (đọc file đo được 1–2 ms, lần đầu 16 ms). Coi là đạt "hiện ngay".
- Tải lỗi phải đợi việc đọc file xong mới báo. Ổ đĩa treo thì lần đó không báo được và app ở lại trạng thái đang tải cho tới khi mở lại; chấp nhận (ARCHITECTURE mục 7). Tải thành công không bị ảnh hưởng.
- Đóng app ngay khi giá vừa hiện có thể mất lần lưu đó (ghi mất 15–18 ms). Hàng đợi chỉ có tác dụng trong một tiến trình; mở hai cửa sổ app cùng lúc vẫn có thể mất một lần lưu.
- Số đo nhãn tính cho cỡ chữ 100% của Windows, như F11. Đặt 125% trở lên thì ở cửa sổ tối thiểu, khi có nhãn, tên app bị rút gọn bằng dấu `…` (225% thì mất hẳn); nhãn và nút Refresh vẫn trọn.
- **Kết luận soát của architect (2026-12-24): Kiến trúc: đạt**, chấp nhận cả ba điểm: `Clock` ở `core/utils/typedefs.dart`, `snapshot` ở lớp cha của state, việc đọc cũng xếp hàng. Ba yêu cầu kèm theo đã đưa vào bản này: (A) khi lưu, tách nội dung cũ hỏng khỏi lỗi IO, có test riêng cho từng loại; (B) `loadedAt` luôn là UTC, chỉ formatter đổi sang giờ của máy; (C) data source local là lazy singleton, không dựng trong `setUp` của `testWidgets`. Quyết định và lý do ghi ở ARCHITECTURE mục 5, 6, 7, quy ước ở CONVENTIONS mục 2. Ghi đè cả file mỗi lần tải: thiết kế B10 xét lại khi F8 ghi mỗi 60 giây.
