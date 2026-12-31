# <display_name>

<app_summary>.

## Chạy

Lệnh chuẩn bị, chạy app và test một file: [TECHNICAL.md](docs/TECHNICAL.md) mục 1.

## Kiểm tra chất lượng

```bash
bash tool/check.sh
```

Script chạy lần lượt các bước kiểm và dừng ngay ở bước hỏng. Ngưỡng ở [REQUIREMENTS.md](docs/REQUIREMENTS.md) mục 4.

## Tài liệu

| Tài liệu | Nội dung |
| --- | --- |
| [USER_MANUAL.md](docs/USER_MANUAL.md) | Hướng dẫn sử dụng cho người dùng cuối |
| [CHANGELOG.md](docs/CHANGELOG.md) | Thay đổi theo từng phiên bản, cho người phát triển |
| [release-notes/](docs/release-notes/README.md) | Release note song ngữ của từng bản, đi kèm gói phát hành và GitHub Release |
| [WORKFLOW.md](docs/WORKFLOW.md) | Các giai đoạn từ yêu cầu đến phát hành, ai làm gì |
| [TECHNICAL.md](docs/TECHNICAL.md) | Lệnh, thư mục, quy tắc kỹ thuật, đóng gói |
| [CONVENTIONS.md](docs/CONVENTIONS.md) | Quy ước code từng lớp |
| [UI_GUIDELINES.md](docs/UI_GUIDELINES.md) | Màu, cỡ chữ, khoảng cách, mẫu thông báo lỗi đang có |
| [TESTING.md](docs/TESTING.md) | Các tầng test và quy tắc viết test |
| [MANUAL_TEST.md](docs/MANUAL_TEST.md) | Các ca kiểm thử thủ công: sanity sau từng thay đổi, smoke trước mỗi bản phát hành |
| [test-runs/](docs/test-runs/README.md) | Kết quả từng lần chạy smoke test |
| [LESSONS.md](docs/LESSONS.md) | Bài học rút ra từ bug và audit |
| [bugs/](docs/bugs/README.md) | Quy trình sửa bug và các debug log |
| [design/](docs/design/README.md) | Bản thiết kế của từng mục backlog |
| [REQUIREMENTS.md](docs/REQUIREMENTS.md) | App phải làm gì và ngưỡng chất lượng |
| [requirements/](docs/requirements/README.md) | Tiêu chí chấp nhận của từng yêu cầu, theo chủ đề |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Các layer, luồng dữ liệu, xử lý lỗi, lý do thiết kế |
| [BACKLOG.md](docs/BACKLOG.md) | Việc tiếp theo, làm từ trên xuống, mỗi mục một commit |
| [todo/](docs/todo/README.md) | Ý tưởng chưa chốt, ghi nhanh |
| [CLAUDE.md](CLAUDE.md) | Quy tắc làm việc và định dạng commit |
| [AUDIT_CHECKLIST.md](docs/AUDIT_CHECKLIST.md) | Tiêu chí rà soát và các quyết định có chủ đích |
| [AUDIT_CHECKLIST_TECHNICAL.md](docs/AUDIT_CHECKLIST_TECHNICAL.md) | Phần kỹ thuật của checklist rà soát |
| [AUDIT_REPORT.md](docs/AUDIT_REPORT.md) | Kết quả audit và trạng thái từng phát hiện |

## Quy ước

Quy tắc làm việc và định dạng commit: xem [CLAUDE.md](CLAUDE.md).
