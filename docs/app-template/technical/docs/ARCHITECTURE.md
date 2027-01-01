# Kiến trúc — <app_name>

Tài liệu mô tả kiến trúc **hiện tại** của app `<app_name>`: các layer, luồng dữ liệu, xử lý lỗi, DI và các quyết định thiết kế. Khuôn kiến trúc chung của repo là file `docs/flutter-clean-architecture-template.md` ở gốc repo; tài liệu này chỉ ghi phần riêng của app.

Quy tắc giữ file này: chỉ mô tả thứ đã có trong code. Sửa trong cùng commit với thay đổi. Giữ nguyên số và tên các mục, vì agent trỏ tới theo số. Chỗ chưa có nội dung ghi `Chưa có.`

## 1. Tổng quan

<app_summary>.

| Thành phần | Lựa chọn |
| --- | --- |
| Nền tảng | <target_platform> |
| Kiến trúc | Clean Architecture, feature-first |

### Tech stack

| Thành phần | Phiên bản | Dùng cho |
| --- | --- | --- |
| Flutter (FVM, `.fvmrc`) | <flutter_version> | SDK |

Thư viện của app: Chưa có. Thêm thư viện thì ghi một dòng ở đây và một dòng ở mục 7.

## 2. Các layer và hướng phụ thuộc

Khuôn: `docs/flutter-clean-architecture-template.md` ở gốc repo (gói, cấu trúc thư mục, mẫu từng lớp). Lệch khỏi khuôn thì ghi lý do ở mục 7. Hướng phụ thuộc: `presentation → domain ← data`; quy tắc từng lớp ở [CONVENTIONS.md](CONVENTIONS.md).

Khuôn khác [TECHNICAL.md](TECHNICAL.md) mục 4 hoặc [CONVENTIONS.md](CONVENTIONS.md) thì theo hai file này, không cần ghi lý do. Các chỗ mẫu code của khuôn làm khác:

- `errorMessage` ghép status code vào message rồi đưa ra UI: UI chỉ hiện `Failure.message`.
- `message: e.toString()`: không đưa `e.toString()` vào message.
- `json['id'] as String`: dữ liệu ngoài kiểm kiểu tường minh, không ép `as`.
- Import tương đối (`import '../...'`): trong `lib/` chỉ import dạng `package:`.
- Constructor `.empty()` cho test: không thêm constructor chỉ để test gọi.

Code `domain` và `data` chỉ nằm trong `lib/features/<feature>/`; cách chia theo layer mà khuôn cho phép ở app nhỏ làm cổng đỏ.

Sơ đồ lớp: Chưa có.

### Cấu trúc thư mục

Chưa có.

## 3. Luồng dữ liệu

Chưa có.

## 4. State

Chưa có.

## 5. Xử lý lỗi

Data source ném exception; repository bắt và đổi thành `Failure`; Cubit đưa `Failure.message` vào state. Mỗi tình huống lỗi một dòng:

| Tình huống | Data source ném | Repository trả | Message hiển thị |
| --- | --- | --- | --- |

Chưa có.

## 6. Dependency injection

| Đăng ký | Kiểu (`factory`, `lazySingleton`) | Vì sao |
| --- | --- | --- |

Chưa có.

## 7. Quyết định thiết kế

| Quyết định | Lý do | Phương án đã loại |
| --- | --- | --- |

Chưa có.

## 8. Mở rộng

Chưa có.

## 9. Testing

Tầng và quy tắc viết test: [TESTING.md](TESTING.md). Bảng dưới liệt kê test đang có.

| Layer | File test | Kiểm tra |
| --- | --- | --- |

Chưa có.
