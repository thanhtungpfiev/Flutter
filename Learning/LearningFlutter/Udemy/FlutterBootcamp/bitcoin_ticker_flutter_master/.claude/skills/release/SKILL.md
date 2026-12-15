---
name: release
description: Chuẩn bị một bản phát hành Windows của bitcoin_ticker - cổng chất lượng, đồng bộ tài liệu, audit, test end-to-end, build release, nén zip vào dist/, rồi đưa checklist sanity cho người dùng; gắn tag sau khi người dùng báo sanity đạt. Giai đoạn 7-12 của docs/WORKFLOW.md.
argument-hint: "[phiên bản, ví dụ 1.1.0] hoặc: tag"
disable-model-invocation: true
---

# Phát hành

Tham số: $ARGUMENTS

Phiên bản hiện tại và tag gần nhất:

!`grep -n "^version:" pubspec.yaml || true`

!`git tag --list "bitcoin_ticker-v*" --sort=-creatordate | head -3 || true`

Các mục backlog còn mở:

!`grep -n "^- \[ \]" docs/BACKLOG.md | head -10 || true`

Lệnh này có hai lượt. Lượt một tạo bản build và dừng lại chờ người dùng chạy sanity. Lượt hai (`/release tag`) chỉ chạy sau khi người dùng nói sanity đạt.

## Lượt một: tạo bản build

1. **Xác định phiên bản.** Dùng phiên bản được truyền vào. Nếu không có: đề xuất theo thay đổi kể từ tag gần nhất (tính năng mới tăng số giữa, chỉ sửa lỗi tăng số cuối) và hỏi người dùng xác nhận.
2. **Điều kiện đầu vào.** `docs/BACKLOG.md` phải có mục `Phát hành <phiên bản>` với một dòng sanity mang nhãn **người dùng**; chưa có thì thêm. Tick từng dòng con của mục đó khi bước tương ứng xong; dòng **người dùng** chỉ tick sau khi người dùng nói kết quả. Cây làm việc sạch. Mọi mục backlog khác thuộc bản này đã tick. Nếu không: dừng và nêu rõ còn gì.
3. **Cổng chất lượng**: `bash tool/check.sh` phải xanh.
4. **Đồng bộ tài liệu**: giao agent `doc-writer`. Nó báo có chỗ code lệch REQUIREMENTS thì dừng, đó là bug (`/fix-bug`).
5. **Audit**: bản có tính năng mới thì giao agent `auditor` (như lệnh `/audit`) và commit báo cáo. Nó báo `CHƯA SẴN SÀNG` thì dừng: các phát hiện đã thành mục backlog, làm xong rồi chạy lại `/release`. Bản chỉ sửa lỗi được bỏ qua bước này nếu lần audit gần nhất chưa quá một bản phát hành.
6. **End-to-end**: nếu có thư mục `integration_test/`, chạy `fvm.bat flutter test integration_test -d windows`. Đỏ thì đợi một phút, chạy lại một lần; vẫn đỏ thì dừng và coi là bug (`/fix-bug`).
7. **Tăng phiên bản** trong `pubspec.yaml` (`version: <phiên bản>+<số build tăng 1>`). Trong `docs/CHANGELOG.md`: đổi tiêu đề "Chưa phát hành" thành `<phiên bản> — chờ sanity test`, thêm dòng nêu các bước sanity cần kiểm, và mở lại một mục "Chưa phát hành" rỗng phía trên. Sửa dòng "Áp dụng cho phiên bản" ở đầu `docs/USER_MANUAL.md`. Đối chiếu nhanh USER_MANUAL với CHANGELOG: mục nào trong CHANGELOG mà hướng dẫn chưa phản ánh thì dừng và báo. Chưa commit.
8. **Build**: nếu có `tool/release.sh` thì chạy nó. Nếu chưa có: `fvm.bat flutter build windows --release`, rồi nén toàn bộ nội dung `build/windows/x64/runner/Release/` thành `dist/bitcoin_ticker-<phiên bản>-windows.zip`, kèm bản sao `docs/USER_MANUAL.md` và `docs/CHANGELOG.md` ở gốc file zip. `dist/` không được đưa vào git.
9. **Kiểm bản build**: file zip tồn tại, bên trong có `bitcoin_ticker.exe` và thư mục `data/`. In kích thước file.
10. **Giao cho người dùng** và dừng:
   - Đường dẫn đầy đủ của file zip.
   - Những gì thay đổi kể từ tag trước (`git log --oneline <tag trước>..HEAD -- .`), gom theo yêu cầu `F..`.
   - Những bước nào trong `docs/SANITY_TEST.md` là mới hoặc đã đổi ở bản này.
   - Lời nhắc: giải nén ra ngoài project, chạy theo `docs/SANITY_TEST.md`, rồi quay lại nói kết quả.

## Lượt hai: `/release tag`

Chỉ làm khi người dùng đã nói rõ sanity đạt trong hội thoại này.

1. Ghi một dòng vào bảng Kết quả của `docs/SANITY_TEST.md` (ngày, phiên bản, Đạt, người chạy) theo lời người dùng. Trong `docs/CHANGELOG.md` thay "chờ sanity test" bằng ngày hôm nay.
2. Commit `pubspec.yaml`, `docs/SANITY_TEST.md`, `docs/CHANGELOG.md` và `docs/USER_MANUAL.md`: `Udemy bitcoin ticker Release <phiên bản>`.
3. Hỏi người dùng xác nhận rồi mới gắn tag có chú thích: `git tag -a bitcoin_ticker-v<phiên bản> -m "bitcoin_ticker <phiên bản>"`.
4. Không push commit hay tag trừ khi người dùng yêu cầu.

## Khi sanity không đạt

Hoàn lại thay đổi phiên bản trong `pubspec.yaml`, `docs/CHANGELOG.md` và `docs/USER_MANUAL.md`. Mỗi bước hỏng là một bug: chạy `/fix-bug <số bước>`. Sửa xong thì chạy lại lượt một từ đầu với cùng phiên bản.
