# Backlog — <app_name>

Làm từ trên xuống, mỗi mục một commit. Quy tắc làm việc ở [CLAUDE.md](../CLAUDE.md), yêu cầu ở [REQUIREMENTS.md](REQUIREMENTS.md). Mã trong ngoặc là mục tương ứng của [AUDIT_REPORT.md](AUDIT_REPORT.md).

Nhãn loại việc quyết định agent: `cơ học` → `chore`, `cài đặt` → `implementer`, `thiết kế + cài đặt` → `designer` (và `architect` khi đụng cấu trúc chung), `implementer` song song với `tester` (WORKFLOW mục 3.5). Mục đụng giao diện (điều kiện ở WORKFLOW mục 3.3a) qua `ui-designer` trước, nhãn nào cũng vậy; khi đó `cơ học` làm như `cài đặt`. Mọi mục có code đều qua `reviewer`. Luồng đầy đủ ở [WORKFLOW.md](WORKFLOW.md); lệnh là `/next-item`.

Dòng có nhãn **người dùng** là việc chỉ người dùng làm được; agent không tự tick khi người dùng chưa báo kết quả. Có hai loại (định nghĩa ở [MANUAL_TEST.md](MANUAL_TEST.md)):

- **Sanity**: `/next-item` và `/fix-bug` thêm dòng này dưới mục vừa làm, kèm các ca gợi ý. Không bắt buộc và không chặn mục kế tiếp.
- **Smoke**: nằm trong mục phát hành; bắt buộc, `/release tag` chỉ chạy khi dòng này đạt.

## Mục lục

- **[Đang mở](#đang-mở)** — việc sẽ làm, xếp theo thứ tự
- [Phát hiện review](#phát-hiện-review) — việc phát sinh từ review và audit
- [Ý tưởng chưa chốt](todo/README.md) — ngoài backlog

| Phiên bản | Tính năng → mục | Mục phát hành |
| --- | --- | --- |

Quy tắc trình bày: mục đang mở luôn nằm ngoài khối gập. Phát hành xong thì chuyển các mục đã tick vào khối "Đã xong" của phần đó và thêm mã vào dòng `<summary>`; phần đó chưa có khối thì tạo `<details><summary>Đã xong: …</summary>`, đóng bằng `</details>`. Thêm yêu cầu `F..` thì thêm vào bảng trên.

## Đang mở

Chưa có mục nào. Thêm bằng `/requirement`.

## Phát hiện review

Chưa có.
