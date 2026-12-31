# Bản thiết kế

Mỗi mục backlog loại `thiết kế + cài đặt` có một file `docs/design/<mã mục>-<tên-ngắn>.md`. Agent `designer` viết, agent `architect` soát khi thiết kế đụng cấu trúc chung, agent `implementer` làm theo, agent `reviewer` đối chiếu. Mục đụng giao diện ([WORKFLOW.md](../WORKFLOW.md) mục 3.3a) thì `ui-designer` tạo file và viết phần "Giao diện" trước, kể cả mục `cài đặt`.

Bản thiết kế trả lời "làm thế nào" cho một yêu cầu đã duyệt. Nó không thêm, bớt hay nới yêu cầu. Tối đa khoảng 60 dòng: đủ để người cài đặt không phải tự quyết điều gì quan trọng, không đủ dài để chép lại code.

## Mẫu

```markdown
# <Mã mục> — <Tên>

Yêu cầu: F.. trong REQUIREMENTS.md · Trạng thái: nháp / đã chốt / đã cài đặt · Ảnh hưởng kiến trúc: có / không / chưa xét

## Quyết định đáng chú ý
Viết cho người dùng đọc lướt, 3–6 dòng. Thư viện mới (tên, phiên bản, vì sao, đã kiểm tra hỗ trợ nền tảng phát hành).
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
- Cỡ chữ lớn (tới mức lớn nhất của nền tảng phát hành): cái gì phải đọc trọn, cái gì được rút gọn.
- Người dùng quyết: từng điểm, `chờ người dùng` hoặc `người dùng chọn <phương án>, <ngày>`; phương án đã loại; chỗ khác mockup và lý do, nếu yêu cầu có mockup.

## Thay đổi theo lớp
| Lớp | File | Thêm / sửa | Nội dung |
| --- | --- | --- | --- |

Chữ ký của interface và state mới viết ra đầy đủ. Không viết thân hàm.

## Luồng
Các bước đánh số cho từng tình huống: bình thường, lỗi, biên.

## Điểm chạm cho test
Chỉ khi mục có yêu cầu `F..`. Tối đa khoảng 15 dòng. `tester` chỉ được đọc mục này, nên nó phải tự đủ. Không ghi hành vi, cách cài đặt, hay giá trị mong đợi ngoài chuỗi hiển thị nói dưới đây.
- Tìm phần tử: tên thành phần giao diện và file, khoá, chú thích hoặc nhãn trợ năng của phần tử mới hay đổi.
- Chữ ký công khai mới hay đổi mà test cần để dựng app và thay biên ngoài: constructor, kiểu đăng ký ở file dựng app.
- Chuỗi hiển thị đã chốt ở phần "Giao diện" mà REQUIREMENTS không ghi: chép nguyên văn, để `tester` không phải đoán chữ.
- Helper của test: file, chữ ký, một câu nó làm gì. `implementer` viết.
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

Mockup người dùng đã chọn nằm ở thư mục `mockups/` cạnh file này, tên `<mã yêu cầu>-<tên-ngắn>.html` kèm ảnh chụp `.png` cùng tên. Mỗi file HTML tự chạy, không cần mạng. Mockup chỉ minh họa; REQUIREMENTS và bản thiết kế là chuẩn khi lệch.

Khi nào vẽ: [WORKFLOW.md](../WORKFLOW.md) mục 3.1a. Mockup mới phải có:

- **Phần "Về mockup này"** (gập lại được): mã và tên yêu cầu, ngày người dùng chọn, link tới REQUIREMENTS, những gì bấm thử được, chỗ nào là số giả.
- **Một cửa sổ app**, đúng px, tự thu nhỏ cho vừa trình duyệt; không xếp nhiều khung gần giống nhau. Kéo góc cửa sổ thì đổi cỡ, bố cục đổi theo ngưỡng ở UI_GUIDELINES mục Cửa sổ, và không nhỏ hơn cỡ tối thiểu. Yêu cầu có nhiều màn hình thì chuyển màn hình ngay trong cửa sổ đó. Bố cục chỉ gặp khi tăng cỡ chữ của hệ điều hành thì để `ui-designer`.
- **Thanh điều khiển** ở đầu trang, luôn thấy cùng cửa sổ: trạng thái; mỗi cỡ bố cục một nút, nút nhỏ nhất đúng cỡ tối thiểu; và thứ bên ngoài app mà yêu cầu phụ thuộc (ví dụ hệ điều hành đang sáng hay tối).
- **Trạng thái**: các link `#binh-thuong`, `#dang-tai`, `#loi`, `#chua-co-du-lieu`, `#du-lieu-cu`. Mở file kèm phần `#...` là vào thẳng trạng thái đó. Trạng thái hoặc cỡ không áp dụng vẫn có tên trên thanh, không bấm được, ghi `không áp dụng: <lý do>`.
- **Bấm được**: thao tác chính của yêu cầu chạy được trong cửa sổ, bằng số giả.
- **Luồng nhiều bước**: một sơ đồ luồng ngay dưới thanh điều khiển, vẽ bằng HTML hoặc SVG trong chính file: ô là bước, mũi tên là thao tác, có cả nhánh huỷ và nhánh lỗi. Các bước cũng bấm qua được trong cửa sổ.

Ảnh `.png` chụp trang mở bằng `#tong-quan`: chế độ này xếp vài khung cố định ở trạng thái bình thường, ít nhất cỡ mở app và cỡ tối thiểu, để xem nhanh không cần bấm.

Cột "Bản thiết kế" của yêu cầu mới ghi `chưa có`; `ui-designer` thay bằng link khi tạo bản thiết kế.

| Yêu cầu | Mockup | Bản thiết kế |
| --- | --- | --- |

## Danh sách

| Mục | File | Trạng thái |
| --- | --- | --- |
