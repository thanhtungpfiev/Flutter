---
name: release
description: Chuẩn bị một bản phát hành của <app_name> - cổng chất lượng, đồng bộ tài liệu, audit, test end-to-end, build release, đóng gói vào dist/, rồi giao smoke test cho người dùng; gắn tag sau khi người dùng báo smoke test đạt. Giai đoạn 7-12 của docs/WORKFLOW.md.
argument-hint: "[phiên bản, ví dụ 1.1.0] hoặc: tag"
disable-model-invocation: true
---

# Phát hành

Tham số: $ARGUMENTS

Tag gần nhất:

!`git tag --list "<app_name>-v*" --sort=-creatordate | head -3 || true`

Các mục backlog còn mở:

!`grep -n "^- \[ \]" docs/BACKLOG.md | head -10 || true`

Phiên bản hiện tại đọc trong file khai phiên bản (`docs/TECHNICAL.md` mục 7).

Lệnh này có hai lượt. Lượt một tạo bản build và dừng lại chờ người dùng chạy smoke test. Lượt hai (`/release tag`) chỉ chạy sau khi người dùng nói smoke test đạt.

## Lượt một: tạo bản build

1. **Xác định phiên bản.** Dùng phiên bản được truyền vào. Nếu không có: đề xuất theo thay đổi kể từ tag gần nhất (tính năng mới tăng số giữa, chỉ sửa lỗi tăng số cuối) và hỏi người dùng xác nhận.
2. **Điều kiện đầu vào.** `docs/BACKLOG.md` phải có mục `Phát hành <phiên bản>` với một dòng smoke test mang nhãn **người dùng**; chưa có thì thêm. Tick từng dòng con của mục đó khi bước tương ứng xong; dòng **người dùng** chỉ tick sau khi người dùng nói kết quả. Cây làm việc sạch. Mọi mục backlog khác thuộc bản này đã tick. Nếu không: dừng và nêu rõ còn gì.
3. **Cổng chất lượng**: `bash tool/check.sh` phải xanh.
4. **Đồng bộ tài liệu**: giao agent `doc-writer`. Nó báo có chỗ code lệch REQUIREMENTS thì dừng, đó là bug (`/fix-bug`).
5. **Audit**: bản có tính năng mới thì giao agent `auditor` (như lệnh `/audit`) và commit báo cáo. Nó báo `CHƯA SẴN SÀNG` thì dừng: các phát hiện đã thành mục backlog, làm xong rồi chạy lại `/release`. Bản chỉ sửa lỗi được bỏ qua bước này nếu lần audit gần nhất chưa quá một bản phát hành.
6. **End-to-end**: nếu có thư mục end-to-end, chạy lệnh test end-to-end (`docs/TECHNICAL.md` mục 1), bắt đầu bằng `cd <đường dẫn tuyệt đối của app> &&` (lý do, nếu có, ở mục 8). Đỏ thì đợi một phút, chạy lại một lần; vẫn đỏ thì dừng và coi là bug (`/fix-bug`).
7. **Tăng phiên bản** trong file khai phiên bản, theo cách tăng nêu ở `docs/TECHNICAL.md` mục 7. Trong `docs/CHANGELOG.md`: đổi tiêu đề "Chưa phát hành" thành `<phiên bản> — chờ smoke test`, thêm dòng nêu số ca smoke test cần chạy, và mở lại một mục "Chưa phát hành" rỗng phía trên. Sửa dòng "Áp dụng cho phiên bản" ở đầu `docs/USER_MANUAL.md`. Đối chiếu nhanh USER_MANUAL với CHANGELOG: mục nào trong CHANGELOG mà hướng dẫn chưa phản ánh thì dừng và báo.
   **Release note song ngữ**: viết `docs/release-notes/<phiên bản>.md` theo mẫu ở `docs/release-notes/README.md`. Nguồn: mục vừa đổi tên của CHANGELOG, phần cài đặt của USER_MANUAL. Bỏ mọi chi tiết nội bộ: mã `F..`/`B..`/`ST-..`, smoke test, audit, tên agent. Bản tiếng Anh dịch sát bản tiếng Việt, không thêm hay bớt ý; chuỗi trên UI (nút, message lỗi) giữ nguyên tiếng Anh ở cả hai bản. Đây là file người dùng nhận trong gói và thấy trên GitHub; CHANGELOG là lịch sử cho người phát triển và không vào gói. Chưa commit.
8. **Build**: `bash tool/release.sh <phiên bản>`. Script build bản release rồi đóng gói vào `dist/` (tên và nội dung gói ở `docs/TECHNICAL.md` mục 7), kèm ở gốc gói: bản sao `docs/USER_MANUAL.md`, và bản sao `docs/release-notes/<phiên bản>.md` đổi tên thành `RELEASE_NOTES.md`; nó dừng trước khi build nếu thiếu release note, nếu phiên bản lệch phiên bản đã khai (bước 7 chưa làm), hoặc nếu tag `<app_name>-v<phiên bản>` đã có (bản đã phát hành, gói của nó không được đổi: chọn phiên bản mới), hoặc nếu không kiểm tra được tag (`cannot check git tags`). Script đỏ vì lỗi đã biết của công cụ build (mục 7) thì chạy lại đúng một lần. Vẫn đỏ, hoặc đỏ vì lỗi khác, thì dừng và báo. `dist/` không được đưa vào git.
9. **Kiểm bản build**: gói tồn tại, bên trong có đủ nội dung nêu ở `docs/TECHNICAL.md` mục 7, `USER_MANUAL.md` và `RELEASE_NOTES.md`, không có `CHANGELOG.md`. In kích thước file.
   Tạo file kết quả `docs/test-runs/smoke-<phiên bản>-<ngày hôm nay>.md` theo mẫu ở `docs/test-runs/README.md`: một dòng cho mỗi ca đang `Áp dụng`, cột kết quả để trống; thêm một dòng vào bảng "Các lần chạy". Chưa commit.
10. **Giao cho người dùng** và dừng:
   - Đường dẫn đầy đủ của gói.
   - Những gì thay đổi kể từ tag trước (`git log --oneline <tag trước>..HEAD -- .`), gom theo yêu cầu `F..`.
   - Đường dẫn file kết quả vừa tạo trong `docs/test-runs/`.
   - Đường dẫn `docs/release-notes/<phiên bản>.md`: người dùng đọc nó như một phần của bản build (ca ST-NF-01). Release note sai là smoke test không đạt, vì nó nằm trong gói.
   - Những ca nào trong `docs/MANUAL_TEST.md` là mới hoặc đã đổi ở bản này, và số ca theo từng mức ưu tiên.
   - Lời nhắc: giải nén ra ngoài project, chạy các ca đang áp dụng, điền file kết quả (hoặc quay lại nói kết quả từng ca).

## Lượt hai: `/release tag`

Chỉ làm khi người dùng đã điền file kết quả hoặc đã nói kết quả từng ca trong hội thoại này.

1. Hoàn tất file kết quả trong `docs/test-runs/` theo lời người dùng: không tự điền `Đạt` cho ca họ chưa nhắc tới, hỏi lại. Áp điều kiện đạt ở `docs/MANUAL_TEST.md` mục 4: còn ca Cao không đạt thì ghi kết luận `KHÔNG ĐẠT`, commit file kết quả (`<commit_prefix> Record smoke test of <phiên bản>`) và chuyển sang mục "Khi smoke test không đạt". Ca Trung bình không đạt thì hỏi người dùng quyết định từng ca và ghi quyết định vào kết luận. Đạt: ghi kết luận `ĐẠT`, cập nhật bảng "Các lần chạy", và trong `docs/CHANGELOG.md` thay "chờ smoke test" bằng ngày hôm nay.
2. Commit file khai phiên bản, file kết quả và `docs/test-runs/README.md`, `docs/CHANGELOG.md`, `docs/USER_MANUAL.md` và `docs/release-notes/<phiên bản>.md`: `<commit_prefix> Release <phiên bản>`.
3. Hỏi người dùng xác nhận rồi mới gắn tag có chú thích: `git tag -a <app_name>-v<phiên bản> -m "<app_name> <phiên bản>"`.
4. **Đổi trạng thái yêu cầu**: trong bảng ở `docs/REQUIREMENTS.md` mục 2, đổi các yêu cầu `F..` của bản vừa có tag từ `Chờ <phiên bản>` thành `Có từ <phiên bản>`. Trong `docs/requirements/`, bảng "Đang ghi → Thành" của yêu cầu đó đã áp dụng hết thì bỏ; còn dòng chưa áp dụng thì dừng và báo. Không sửa tiêu chí nào khác. Người dùng duyệt trước khi sửa. Commit riêng `<commit_prefix> Sync docs with code`, để nó đi cùng lần push nhánh ở bước đẩy lên GitHub. Bản không có yêu cầu mới thì bỏ qua bước này.
5. **Release note**: dùng nguyên `docs/release-notes/<phiên bản>.md` đã viết ở lượt một và đã nằm trong gói. Không viết lại, không sửa: GitHub phải hiện đúng thứ người dùng đã kiểm.
6. **Đẩy lên GitHub**, chỉ khi người dùng đồng ý, và hỏi riêng từng bước vì đây là việc ra bên ngoài:
   1. Push nhánh hiện tại và tag: `git push origin <nhánh>` rồi `git push origin refs/tags/<app_name>-v<phiên bản>`. Phải push tag trước bước sau, nếu không `gh` sẽ tự tạo một tag nhẹ khác ở đầu nhánh.
   2. Tạo release **nháp**: `gh release create <app_name>-v<phiên bản> <gói trong dist/> --verify-tag --draft --title "<app_name> <phiên bản>" --notes-file docs/release-notes/<phiên bản>.md`. Đưa link cho người dùng xem.
   3. Kiểm bằng `gh api repos/<owner>/<repo>/releases`: tag đúng, file đính kèm cùng kích thước với file trong `dist/`.
   4. Người dùng duyệt thì publish: `gh release edit <app_name>-v<phiên bản> --draft=false`. Repo chứa nhiều app thì hỏi người dùng bản này có được gắn nhãn "Latest" không; không thì thêm `--latest=false`.
7. Không push hay tạo release nào ngoài các bước người dùng đã đồng ý ở trên.

## Khi smoke test không đạt

Hoàn lại thay đổi phiên bản trong file khai phiên bản, `docs/CHANGELOG.md` và `docs/USER_MANUAL.md`, và bỏ `docs/release-notes/<phiên bản>.md` chưa commit. File kết quả đã commit giữ nguyên làm bản ghi. Mỗi ca Cao không đạt là một bug: chạy `/fix-bug <mã ca>`. Sửa xong thì chạy lại lượt một từ đầu với cùng phiên bản; lần chạy lại có file kết quả mới và phải chạy toàn bộ các ca.
