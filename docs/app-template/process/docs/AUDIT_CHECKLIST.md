# Audit checklist — <app_name>

Bộ tiêu chí audit cho project `<app_name>`.

> Nguyên tắc chung: mọi đề xuất (đặc biệt SOLID / design pattern) phải trả lời được câu hỏi *"có đáng không?"* với quy mô của app. Tránh over-engineering.

## Phạm vi

- **Nền tảng mục tiêu**: theo [REQUIREMENTS.md](REQUIREMENTS.md) mục 1. Mục nào chỉ liên quan nền tảng khác → ghi `N/A`, trừ khi quyết định thêm nền tảng đó.
- **Không audit**: code sinh tự động, thư mục build, quy trình git.

## Cách ghi kết quả

Kết quả ghi vào `AUDIT_REPORT.md` (cùng thư mục), mỗi mục của checklist đúng một dòng, dùng đúng mã mục (`4.2`, …). Phát hiện không thuộc mục nào thì ghép vào mục gần nhất, không tự thêm mã mới.

| Mục | Trạng thái | Mức độ | Vị trí | Đề xuất |
| --- | --- | --- | --- | --- |
| 4.2 | Issue | High | `file:dòng` | … |

- **Trạng thái**: `OK` / `Issue` / `N/A` / `Won't fix` (kèm lý do).
- **Mức độ**:
  - **High** — sai dữ liệu hiển thị, crash, lỗi không thể phục hồi, lộ secret.
  - **Medium** — UX kém (thông báo lỗi khó hiểu, thiếu retry), khó bảo trì, thiếu test cho nhánh lỗi.
  - **Low** — style, đặt tên, lint, tài liệu.
- **Thứ tự sửa**: High → Medium → Low; trong cùng mức, ưu tiên mục đã có test bảo vệ hoặc dễ viết test trước. Mỗi bước sửa là một ý (một commit); không gộp các mục độc lập.
- **Bằng chứng**: kết luận về hành vi của API phải dựa trên response thật của đúng endpoint app gọi, không suy ra từ tài liệu hay endpoint khác. Tái hiện bằng response giả trong test chỉ chứng minh app xử lý ra sao *nếu* API trả như vậy.

## Quyết định có chủ đích (không báo là lỗi)

Chưa có.

---

## 1–8. Phần kỹ thuật

Mục 1 đến 8 (kiến trúc, thiết kế, quy ước, lỗi, state, giao diện, test, dependency và bảo mật) cùng các lệnh hỗ trợ ở [AUDIT_CHECKLIST_TECHNICAL.md](AUDIT_CHECKLIST_TECHNICAL.md), cùng số mục. Lệnh và thư mục: [TECHNICAL.md](TECHNICAL.md).

## 9. Tài liệu

- [ ] **9.1** README: cách chạy, API dùng, kiến trúc, cách chạy test, coding convention, các quyết định có chủ đích ở trên. Trạng thái yêu cầu trong REQUIREMENTS.md mục 2 ("Có từ …" / "Chờ …") khớp bản đã phát hành gần nhất.
