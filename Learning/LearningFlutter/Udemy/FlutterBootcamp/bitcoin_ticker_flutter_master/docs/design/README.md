# Bản thiết kế

Mỗi mục backlog loại `thiết kế + cài đặt` có một file `docs/design/<mã mục>-<tên-ngắn>.md`, ví dụ `B08-remember-currency.md`. Agent `designer` viết, agent `architect` soát khi thiết kế đụng cấu trúc chung, agent `implementer` làm theo, agent `reviewer` đối chiếu. Mục đụng giao diện ([WORKFLOW.md](../WORKFLOW.md) mục 3.3a) thì `ui-designer` tạo file và viết phần "Giao diện" trước, kể cả mục `cài đặt`.

Bản thiết kế trả lời "làm thế nào" cho một yêu cầu đã duyệt. Nó không thêm, bớt hay nới yêu cầu. Tối đa khoảng 60 dòng: đủ để người cài đặt không phải tự quyết điều gì quan trọng, không đủ dài để chép lại code.

## Mẫu

```markdown
# <Mã mục> — <Tên>

Yêu cầu: F.. trong REQUIREMENTS.md · Trạng thái: nháp / đã chốt / đã cài đặt · Ảnh hưởng kiến trúc: có / không / chưa xét

## Quyết định đáng chú ý
Viết cho người dùng đọc lướt, 3–6 dòng. Package mới (tên, phiên bản, vì sao, đã kiểm tra hỗ trợ Windows).
Thay đổi về state, về dữ liệu lưu trên máy, về hành vi người dùng nhìn thấy. Phương án đã loại và lý do.

## Giao diện
Chỉ khi mục đụng giao diện. `ui-designer` viết, agent khác không sửa. Khoảng 25 dòng; giá trị đã có thì trỏ tới UI_GUIDELINES.
- Bố cục: ở cửa sổ tối thiểu, ở ngưỡng đổi bố cục, ở cỡ mở app. Phác thảo ASCII khi thêm hoặc dời phần tử.
- Trạng thái:
  | Trạng thái (bình thường, đang tải, rỗng, lỗi, dữ liệu cũ) | Thấy gì | Bấm được gì |
  | --- | --- | --- |
- Chữ: nguyên văn mọi chuỗi mới hoặc đổi.
- Màu: mã màu, màu nền, tỉ lệ tương phản.
- Bàn phím: thứ tự Tab, phím kích hoạt, focus nằm đâu sau thao tác.
- Cỡ chữ lớn (tới 225%): cái gì phải đọc trọn, cái gì được rút gọn.
- Người dùng quyết: từng điểm, `chờ người dùng` hoặc `người dùng chọn <phương án>, <ngày>`; phương án đã loại; chỗ khác mockup và lý do, nếu yêu cầu có mockup.

## Thay đổi theo lớp
| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |

Chữ ký của interface và state mới viết ra đầy đủ. Không viết thân hàm.

## Luồng
Các bước đánh số cho từng tình huống: bình thường, lỗi, biên.

## Điểm chạm cho test
Chỉ khi mục có yêu cầu `F..`. Tối đa khoảng 15 dòng. `tester` chỉ được đọc mục này, nên nó phải tự đủ. Không ghi hành vi, cách cài đặt, hay giá trị mong đợi ngoài chuỗi hiển thị nói dưới đây.
- Tìm phần tử: tên widget và file, `Key`, tooltip hoặc nhãn semantics của phần tử mới hay đổi.
- Chữ ký công khai mới hay đổi mà test cần để dựng app và thay biên ngoài: constructor, kiểu đăng ký trong `init()`.
- Chuỗi hiển thị đã chốt ở phần "Giao diện" mà REQUIREMENTS không ghi: chép nguyên văn, để `tester` không phải đoán chữ.
- Helper trong `test/helpers/`: file, chữ ký, một câu nó làm gì. `implementer` viết.
- Không có gì mới thì ghi `Không có điểm mới`.

## Test cần viết
Theo tầng của TESTING.md. Mỗi dòng là tên một test (câu mô tả hành vi) và tiêu chí chấp nhận nó phủ.

## Tài liệu phải cập nhật
ARCHITECTURE (mục nào), MANUAL_TEST (ca nào chuyển sang `Áp dụng`), LESSONS nếu có.

## Ngoài phạm vi
Những thứ cố ý không làm, để người cài đặt không làm thừa.

## Rủi ro và câu hỏi mở
Điều chưa chắc. Nếu có câu hỏi mà câu trả lời làm đổi yêu cầu: dừng và hỏi người dùng.
Khi "Ảnh hưởng kiến trúc: có", agent `architect` ghi kết luận soát ở đây.
```

## Mockup

Mockup người dùng đã chọn nằm ở `docs/design/mockups/`, tên `<mã yêu cầu>-<tên-ngắn>.html` kèm ảnh chụp `.png` cùng tên. Mỗi file HTML tự chạy, không cần mạng. Mockup chỉ minh họa; REQUIREMENTS và bản thiết kế là chuẩn khi lệch.

Khi nào vẽ: [WORKFLOW.md](../WORKFLOW.md) mục 3.1a. Mockup mới phải có:

- **Đầu trang**: mã và tên yêu cầu, ngày người dùng chọn, link tới REQUIREMENTS, những gì bấm thử được, chỗ nào là số giả.
- **Khung**: mỗi cỡ bố cục ở UI_GUIDELINES mục Cửa sổ một khung đúng px, khung nhỏ nhất đúng cỡ cửa sổ tối thiểu; hướng nào có thêm cỡ bố cục thì thêm khung. Nhiều màn hình thì mỗi màn hình đủ các khung. Bố cục chỉ gặp khi tăng cỡ chữ Windows thì để `ui-designer`.
- **Trạng thái**: một hàng link ở đầu trang đổi trạng thái của mọi khung cùng lúc: `#binh-thuong`, `#dang-tai`, `#loi`, `#chua-co-du-lieu`, `#du-lieu-cu`. Mở file kèm phần `#...` là vào thẳng trạng thái đó. Trạng thái không áp dụng vẫn có tên trong hàng, không bấm được, ghi `không áp dụng: <lý do>`; cỡ không áp dụng cũng ghi như vậy ở chỗ của khung.
- **Bấm được**: thao tác chính của yêu cầu chạy được trong từng khung, bằng số giả.
- **Luồng nhiều bước**: một sơ đồ luồng ngay dưới đầu trang, vẽ bằng HTML hoặc SVG trong chính file: ô là bước, mũi tên là thao tác, có cả nhánh huỷ và nhánh lỗi. Các bước cũng bấm qua được trong khung.

Ảnh `.png` chụp cả trang ở trạng thái bình thường. Mockup F13 có trước quy định này nên thiếu vài cảnh; không vẽ bù.

Cột "Bản thiết kế" của yêu cầu mới ghi `chưa có`; `ui-designer` thay bằng link khi tạo bản thiết kế.

| Yêu cầu | Mockup | Bản thiết kế |
| --- | --- | --- |
| F13 | [HTML](mockups/F13-dracula-glass.html) · [ảnh](mockups/F13-dracula-glass.png) | [B41](B41-dracula-glass-ui.md) |
| F14 | [HTML](mockups/F14-theme.html) · [ảnh](mockups/F14-theme.png) | chưa có |

## Danh sách

| Mục | File | Trạng thái |
| --- | --- | --- |
| B17 | [B17-lock-currency-picker.md](B17-lock-currency-picker.md) | đã cài đặt |
| B18 | [B18-hide-stale-error-single-load.md](B18-hide-stale-error-single-load.md) | đã cài đặt |
| B19 | [B19-minimum-window-size.md](B19-minimum-window-size.md) | đã cài đặt |
| B08 | [B08-remember-currency.md](B08-remember-currency.md) | đã cài đặt |
| B09 | [B09-saved-prices.md](B09-saved-prices.md) | đã cài đặt |
| B10 | [B10-auto-refresh.md](B10-auto-refresh.md) | đã cài đặt |
| B38 | [B38-price-time.md](B38-price-time.md) | đã cài đặt |
| B40 | [B40-ui-designer-agent.md](B40-ui-designer-agent.md) | đã cài đặt |
| B41 | [B41-dracula-glass-ui.md](B41-dracula-glass-ui.md) | đã cài đặt |
| B42 | [B42-glass-bottom-bar.md](B42-glass-bottom-bar.md) | đã cài đặt |
| B43 | [B43-currency-panel.md](B43-currency-panel.md) | đã cài đặt |
| B45 | [B45-mockup-step.md](B45-mockup-step.md) | đã cài đặt |
| B46 | [B46-parallel-tester.md](B46-parallel-tester.md) | đã cài đặt |
