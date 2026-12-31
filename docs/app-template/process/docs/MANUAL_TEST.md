# Đặc tả kiểm thử thủ công — <app_name>

Bộ ca kiểm thử của `<display_name>` do **người dùng** tự tay chạy. Cấu trúc ca theo ISO/IEC/IEEE 29119-3: mỗi ca có mã, mục tiêu, truy vết về yêu cầu, độ ưu tiên, điều kiện trước, thao tác và kết quả mong đợi. File này chỉ chứa ca; kết quả smoke test ghi ở [test-runs/](test-runs/README.md).

Cùng một bộ ca, chạy theo hai cách:

| | **Sanity test** | **Smoke test** |
| --- | --- | --- |
| Khi nào | Ngay sau khi một mục backlog hoặc một bug được làm xong | Khi có một bản release (`/release` đã tạo gói) |
| Trả lời câu hỏi | Thay đổi vừa làm có chạy đúng không | Bản build này có đủ ổn để phát hành không |
| Chạy ca nào | **Vài ca** do phiên chính gợi ý: các ca của yêu cầu vừa đổi và ca của phần code dùng chung bị đụng tới | **Toàn bộ** ca đang `Áp dụng` |
| Chạy trên | Bản chạy từ mã nguồn | Bản giải nén từ gói trong `dist/` |
| Ghi kết quả | Tick dòng `Sanity` của mục trong [BACKLOG.md](BACKLOG.md) | Một file trong `test-runs/` |
| Không đạt thì | `/fix-bug <mã ca>` | Theo mục 4: ca Cao chặn phát hành |
| Bắt buộc | Không. Bỏ qua thì smoke test của bản phát hành vẫn chạy các ca đó, chỉ là bug lộ ra muộn hơn | Có. Không có smoke đạt thì không gắn tag |

## 1. Phạm vi

- **Kiểm**: mọi yêu cầu chức năng `F..` trong [REQUIREMENTS.md](REQUIREMENTS.md) trên <target_platform>, qua thao tác của người dùng thật.
- **Không kiểm**: chi tiết đã có test tự động phủ (ví dụ từng kiểu response hỏng của API), hiệu năng đo bằng công cụ, mã nguồn.
- Hành vi đúng được mô tả ở [USER_MANUAL.md](USER_MANUAL.md); cái gì mới ở bản này xem release note của bản đó trong [release-notes/](release-notes/README.md).

## 2. Điều kiện bắt đầu

**Sanity test**: mục backlog đã commit và cổng chất lượng xanh; máy có mạng nếu app cần. Chạy app bằng lệnh chạy app ở [TECHNICAL.md](TECHNICAL.md) mục 1, trong thư mục app. Ca `ST-NF-01` (cài từ gói phát hành) không chạy được theo cách này và không bao giờ nằm trong gợi ý sanity.

**Smoke test**: chỉ chạy khi đủ cả bốn điều:

1. Có gói trong `dist/` do `/release` tạo (tên ở `docs/TECHNICAL.md` mục 7); cổng chất lượng và audit của bản đó đã qua.
2. Gói đã được giải nén ra một thư mục **ngoài** project. Chạy app từ thư mục đó, không chạy bản trong thư mục build.
3. Máy <target_platform>; app dùng mạng thì có mạng, và có cách ngắt mạng nhanh (tắt Wi-Fi hoặc rút cáp).
4. Đã có file kết quả của lần chạy này trong `docs/test-runs/` (`/release` tạo sẵn).

## 3. Cách chạy và ghi kết quả

Chung cho cả hai cách:

- Mỗi ca tự đủ: làm đúng "Điều kiện trước" là chạy được, không phụ thuộc ca khác.
- Một ca `Đạt` khi **mọi** dòng kết quả mong đợi đều đúng. Chỉ cần một dòng sai là `Không đạt`: ghi số thao tác bị sai và nguyên văn thứ đã thấy.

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
| ST-NF-01 | Cài từ gói phát hành và khởi động | Phạm vi | Cao | có | Áp dụng |

Quy tắc giữ danh sách:

- Mã ca `ST-<mã yêu cầu>-<số>` không bao giờ đổi và không dùng lại. Ca bị bỏ thì ghi trạng thái `Đã bỏ` kèm lý do, không xoá dòng.
- Ca mới được viết cùng lúc với yêu cầu (`/requirement`), ở trạng thái `Chờ <mã mục backlog>`. Người cài đặt chuyển thành `Áp dụng` trong cùng commit làm xong tính năng.
- Hành vi đổi thì sửa ca trong cùng commit đổi hành vi.
- Mọi yêu cầu `F..` phải có ít nhất một ca. Bug đã tới tay người dùng thì thêm hoặc siết một ca.

## 6. Các ca đang áp dụng

### ST-NF-01 — Cài từ gói phát hành và khởi động

| | |
| --- | --- |
| Mục tiêu | Bản đóng gói tự đủ để chạy trên máy không có môi trường phát triển |
| Yêu cầu | REQUIREMENTS mục 1 (<target_platform>) |
| Ưu tiên | Cao |
| Điều kiện trước | Gói đã giải nén ra thư mục ngoài project. App chưa chạy |

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| 1 | Mở thư mục vừa giải nén | Có file chạy app và các file đi kèm theo `docs/TECHNICAL.md` mục 7, `USER_MANUAL.md`, `RELEASE_NOTES.md` |
| 2 | Chạy app | `<display_name>` mở ra trong vòng 5 giây. Không có hộp thoại báo thiếu thư viện hay thiếu file |
| 3 | Mở `RELEASE_NOTES.md` trong thư mục đó | Có phần tiếng Anh và phần tiếng Việt, cùng nội dung; nói về đúng số phiên bản trong tên gói; không có mã nội bộ (`F..`, `B..`, `ST-..`) |

## 7. Các ca chờ tính năng

Chưa có.
