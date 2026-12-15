# Luồng làm việc — bitcoin_ticker

Tài liệu này mô tả một thay đổi đi từ ý tưởng đến bản phát hành qua những giai đoạn nào, ai làm, và điều kiện nào phải đạt mới được sang giai đoạn sau.

Người dùng tham gia ở **hai cổng**: duyệt yêu cầu ở đầu và chạy sanity test ở cuối. Mọi giai đoạn ở giữa do AI làm và tự kiểm bằng cổng tự động.

## 1. Tổng quan

| # | Giai đoạn | Ai làm | Đầu vào | Đầu ra | Cổng để đi tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 | Yêu cầu | **Người dùng** + model lớn (`/requirement`) | Ý tưởng | Mục `F..` trong [REQUIREMENTS.md](REQUIREMENTS.md), bước sanity cùng mã trong [SANITY_TEST.md](SANITY_TEST.md), mục `B..` trong [BACKLOG.md](BACKLOG.md) | **Người dùng duyệt** |
| 2 | Thiết kế | Agent `designer` (model lớn) | Mục backlog | Bản thiết kế trong [design/](design/README.md) | Không vi phạm [ARCHITECTURE.md](ARCHITECTURE.md) và [CONVENTIONS.md](CONVENTIONS.md) |
| 3 | Code | Agent `implementer` (model trung) hoặc `chore` (model nhỏ) | Bản thiết kế | Code + test, một commit | `bash tool/check.sh` xanh |
| 4 | Review | Agent `reviewer` (model lớn, phiên riêng) | Commit vừa tạo | Danh sách phát hiện | Không còn phát hiện High hoặc Medium |
| 5 | Test | Tự động (`/release`) | Mã nguồn đã review | Kết quả integration test trên Windows | Xanh |
| 6 | Build | Tự động (`/release`) | Mã nguồn đã test | Bản release trong `dist/` | Build thành công |
| 7 | Sanity | **Người dùng** | Bản release | SANITY_TEST.md đã tick, một dòng trong bảng kết quả | **Người dùng chấp nhận** |
| 8 | Phát hành | Tự động (`/release`) | Sanity đạt | Tag git `bitcoin_ticker-v<phiên bản>` | — |

Giai đoạn 2–4 lặp cho từng mục backlog (`/next-item`). Giai đoạn 5–8 chạy một lần cho mỗi bản phát hành, sau khi xong một nhóm mục.

## 2. Chi tiết từng giai đoạn

### 2.1 Yêu cầu

- Mỗi yêu cầu có mã `F<số>` và **tiêu chí chấp nhận kiểm được**: một người chưa đọc code vẫn nói được đạt hay không đạt.
- Viết bước sanity cùng mã **ngay lúc này**, trước khi có code. Khi duyệt yêu cầu, người dùng đã thấy mình sẽ kiểm gì ở cuối.
- Yêu cầu phi chức năng phải có số đo (thời gian, số request, tỉ lệ), không dùng từ "nhanh", "an toàn".
- Chia thành mục backlog đủ nhỏ để làm trong một phiên và một commit.
- Yêu cầu đã duyệt chỉ đổi khi người dùng duyệt lại.

### 2.2 Thiết kế

- Chỉ cần cho mục loại `thiết kế + cài đặt`. Mục `cơ học` và `cài đặt` đơn giản bỏ qua giai đoạn này.
- Bản thiết kế theo mẫu ở [design/README.md](design/README.md), tối đa khoảng 60 dòng. Phần **Quyết định đáng chú ý** viết cho người dùng đọc lướt: package mới, thay đổi state, thay đổi dữ liệu lưu trên máy.
- Đọc [LESSONS.md](LESSONS.md) trước khi thiết kế.
- Thiết kế không được nới yêu cầu. Nếu tiêu chí chấp nhận không khả thi thì dừng và quay lại giai đoạn 1.

### 2.3 Code

- Theo [CONVENTIONS.md](CONVENTIONS.md) và [TESTING.md](TESTING.md). Test trước, code sau.
- Một mục backlog = một commit. Tài liệu liên quan (ARCHITECTURE, BACKLOG) sửa trong cùng commit.
- Thay đổi người dùng nhìn thấy được thì trong cùng commit: thêm một dòng vào mục "Chưa phát hành" của [CHANGELOG.md](CHANGELOG.md) và sửa [USER_MANUAL.md](USER_MANUAL.md) cho khớp.
- Bị chặn thì dừng và báo, không commit dở, không nới tiêu chí.

### 2.4 Review

- Người review không phải phiên đã viết code, và chỉ có quyền đọc.
- Soát theo thứ tự: đúng yêu cầu chưa → có lỗi logic không → test có kiểm hành vi thật không → có vi phạm kiến trúc, quy ước không → có thừa không.
- Mức độ dùng thang của [AUDIT_CHECKLIST.md](AUDIT_CHECKLIST.md). High và Medium phải sửa (commit riêng `... Address review of <mục>`), Low ghi vào BACKLOG nếu đáng làm.

### 2.5 Test, build, sanity, phát hành

- `/release` chạy: cổng chất lượng → integration test trên Windows → tăng `version` trong `pubspec.yaml` → chuyển mục "Chưa phát hành" của CHANGELOG thành phiên bản mới → `flutter build windows --release` → nén thành `dist/bitcoin_ticker-<phiên bản>-windows.zip` → in checklist sanity.
- File zip kèm `USER_MANUAL.md` và `CHANGELOG.md`.
- Người dùng đọc mục của phiên bản trong CHANGELOG để biết cái gì mới, rồi chạy [SANITY_TEST.md](SANITY_TEST.md) trên bản trong `dist/`, không phải bản debug.
- Sanity đạt: commit phiên bản, gắn tag. Sanity không đạt: mỗi bước hỏng là một bug, đi theo luồng ở mục 3, rồi build lại.
- "Phát hành" của app này dừng ở file zip và tag. Không có trình cài đặt, không ký số, không đưa lên Store.

## 3. Luồng sửa bug

Dùng `/fix-bug`. Chi tiết và mẫu ghi chép ở [bugs/README.md](bugs/README.md).

1. **Ghi nhận**: mở một debug log trong `docs/bugs/`, ghi triệu chứng và cách tái hiện.
2. **Tái hiện bằng test**: viết test đỏ vì đúng triệu chứng đó. Chưa có test đỏ thì chưa sửa.
3. **Tìm nguyên nhân gốc**: ghi lại cả giả thuyết sai.
4. **Sửa**: thay đổi nhỏ nhất làm test xanh; cổng chất lượng xanh.
5. **Rút bài học**: nếu bug cho thấy một điều agent sau cần biết, thêm một dòng vào [LESSONS.md](LESSONS.md). Nếu máy kiểm được thì thêm lint hoặc test thay vì viết lời dặn.
6. **Bổ sung sanity**: bug lọt đến tay người dùng thì thêm hoặc sửa một bước trong SANITY_TEST.md.

## 4. Chọn model

| Loại việc | Model | Agent |
| --- | --- | --- |
| Chốt yêu cầu, điều phối, điều tra bug khó | Model của phiên chính | — |
| Thiết kế | Opus, effort `xhigh` | `designer` |
| Review, audit | Opus, effort `high` | `reviewer` |
| Viết code và test theo thiết kế đã có | Opus, effort `medium` | `implementer` |
| Đổi tên, chuyển file, sửa tài liệu, tăng phiên bản | Haiku | `chore` |

Model và effort của từng agent khai báo trong `.claude/agents/*.md`; đổi ở đó, không đổi trong đề bài.

Nguyên tắc tiết kiệm token:

- Một mục backlog một phiên. Xong thì commit, phiên sau bắt đầu sạch.
- Trạng thái nằm trong file (BACKLOG, bản thiết kế, debug log), không nằm trong hội thoại.
- Agent chỉ đọc tài liệu cần cho giai đoạn của nó (bảng "Đọc gì, khi nào" trong [CLAUDE.md](../CLAUDE.md)).
- Việc lặp lại và tất định thì viết thành script trong `tool/`, không để model làm tay.

## 5. "Xong" nghĩa là gì

Một mục backlog xong khi đủ cả năm điều:

1. Mọi tiêu chí "Xong khi" của mục đều đạt, có lệnh và kết quả làm bằng chứng.
2. `bash tool/check.sh` xanh.
3. Review không còn phát hiện High hoặc Medium.
4. Tài liệu bị ảnh hưởng đã cập nhật trong cùng commit, kể cả CHANGELOG và USER_MANUAL khi người dùng thấy được thay đổi.
5. Mục đã được tick trong BACKLOG.md.

Một bản phát hành xong khi mọi mục của nó xong, integration test xanh, và người dùng đã ghi "Đạt" vào bảng kết quả của SANITY_TEST.md.
