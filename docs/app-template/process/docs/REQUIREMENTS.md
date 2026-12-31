# Yêu cầu — <app_name>

Tài liệu này chốt app phải làm gì và đạt ngưỡng nào. Kiến trúc nằm ở [ARCHITECTURE.md](ARCHITECTURE.md), việc cần làm nằm ở [BACKLOG.md](BACKLOG.md).

## 1. Mục đích và phạm vi

<app_summary>. Nền tảng phát hành: <target_platform>.

| Trong phạm vi | Ngoài phạm vi |
| --- | --- |
| <target_platform> | Chưa có. |

## 2. Yêu cầu chức năng

Trang này cho biết app có gì và yêu cầu nào đang chờ. Tiêu chí chấp nhận của từng yêu cầu nằm trong [requirements/](requirements/README.md), chia theo chủ đề; mỗi tiêu chí kiểm được. Tài liệu khác ghi "REQUIREMENTS" là nói cả trang này lẫn các file đó.

| Mã | Yêu cầu | Trạng thái | Tiêu chí |
| --- | --- | --- | --- |

Yêu cầu đang chờ có thể đổi một yêu cầu đã có. Khi đó mục của nó có bảng "Đang ghi → Thành"; mục backlog nào đổi hành vi thì sửa tiêu chí cũ ở cùng commit. Bảng được bỏ ở bước `/release tag`, sau khi mọi dòng của nó đã áp dụng.

## 3. Yêu cầu phi chức năng

### Hiệu năng

Chưa có. Yêu cầu thêm vào đây phải có số đo.

### Bảo mật

- Kết nối ra ngoài chỉ dùng HTTPS. Không có secret, API key hay token trong code và trong git.
- Mọi dữ liệu từ ngoài vào (response API, dữ liệu đã lưu trên máy) phải được kiểm tra kiểu tường minh trước khi dùng.
- Message cho người dùng không chứa chi tiết kỹ thuật (stack trace, tên exception, URL, status code).
- Chỉ lưu cục bộ dữ liệu không nhạy cảm.
- Dependency: không thêm thư viện khi chưa cần; lệnh xem thư viện lỗi thời (`docs/TECHNICAL.md` mục 1) không có bản major bị bỏ lỡ mà không ghi lý do.

### Dễ kiểm thử

- Mọi dependency bên ngoài (mạng, timeout, đồng hồ, timer, kho lưu trữ) được truyền qua constructor, test thay được mà không cần bộ chứa DI.
- Viết test trước khi viết code (đỏ → xanh) cho mọi thay đổi hành vi.
- Độ phủ dòng của `domain` + `data` từ **90%** trở lên. File trong hai thư mục này không xuất hiện trong báo cáo độ phủ được bỏ qua nếu thuần khai báo (interface trừu tượng, hằng số); file vắng mặt khác làm cổng đỏ, bất kể tỉ lệ.
- Mỗi lớp có test; thư mục unit test theo cùng cấu trúc với mã nguồn.

### Dễ bảo trì

- Phân tích tĩnh không còn bất kỳ thông báo nào (kể cả mức thông tin), với bộ lint nghiêm của project.
- Format không đổi file nào.
- Phiên bản SDK được ghim cụ thể, không dùng kênh trôi.
- Thay đổi cấu trúc hoặc hành vi thì cập nhật ARCHITECTURE.md trong cùng commit.

### Dễ mở rộng

- `domain` không import framework giao diện, thư viện mạng, lưu trữ, hay bất cứ thứ gì ở lớp dữ liệu và giao diện.
- Thêm nguồn dữ liệu hay cache mới không phải sửa `domain` và lớp giao diện (trừ khi yêu cầu hiển thị thay đổi).
- Không thêm tầng, interface hay pattern khi chưa có nhu cầu thật (xem nguyên tắc ở AUDIT_CHECKLIST.md).

## 4. Cổng chất lượng

Một lệnh duy nhất, chạy từ thư mục app, phải xanh trước mỗi commit:

```bash
bash tool/check.sh
```

Lệnh này chạy lần lượt: kiểm tra format, phân tích tĩnh (coi mọi thông báo là lỗi), test unit kèm độ phủ, test integration kèm độ phủ, rồi kiểm tra độ phủ dòng của `domain` + `data` theo hai báo cáo: unit ít nhất 90%, integration ít nhất 70%. Chi tiết theo công nghệ: [TECHNICAL.md](TECHNICAL.md).
