# Sửa bug — quy trình và ghi chép

Mỗi bug thật để lại hai thứ: một **debug log** (hồ sơ đầy đủ, ít khi đọc lại) và, nếu đáng, một dòng trong [LESSONS.md](../LESSONS.md) (ngắn, agent nào cũng đọc). Luồng tổng quát nằm ở [WORKFLOW.md](../WORKFLOW.md) mục 3; lệnh là `/fix-bug`.

## Khi nào mở debug log

- Hành vi sai so với REQUIREMENTS.md, dù do người dùng báo, sanity hoặc smoke test không đạt, hay agent tự phát hiện.
- Test đỏ mà nguyên nhân không rõ sau lần xem đầu tiên.

Không cần debug log cho: lỗi gõ nhầm sửa trong một phút, lint, test đỏ do chính thay đổi đang làm dở.

## Quy trình

1. **Mở log** `docs/bugs/<YYYY-MM-DD>-<tên-ngắn>.md`, điền Triệu chứng và Cách tái hiện trước khi đọc code.
2. **Tái hiện ổn định.** Chưa tái hiện được thì chưa đoán nguyên nhân.
3. **Viết test đỏ** ở tầng thấp nhất còn thấy được triệu chứng ([TESTING.md](../TESTING.md)).
4. **Điều tra** theo bảng giả thuyết: mỗi lần chỉ đổi một thứ, ghi cả giả thuyết sai.
5. **Sửa nguyên nhân gốc**, không sửa triệu chứng. Thay đổi nhỏ nhất làm test xanh.
6. **Kiểm chứng**: test mới xanh, `bash tool/check.sh` xanh, và chạy lại đúng cách tái hiện ban đầu.
7. **Rút bài học** và quyết định đầu ra (mục cuối của log).
8. **Commit**: bản sửa, test, debug log và dòng LESSONS trong cùng một commit.

## Mẫu debug log

Bảy mục, theo skill `debug-log` nếu phiên có skill đó.

```markdown
# <Triệu chứng trong một câu>

- Ngày: YYYY-MM-DD · Phát hiện bởi: người dùng / sanity hoặc smoke, ca ST-.. / agent · Mức độ: High / Medium / Low
- Yêu cầu bị ảnh hưởng: F..

## 1. Triệu chứng
Thấy gì, mong đợi gì. Chép nguyên văn thông báo lỗi.

## 2. Cách tái hiện
Các bước đánh số, môi trường (bản build, mạng, kích thước cửa sổ). Tỉ lệ tái hiện.

## 3. Giả thuyết và thí nghiệm
| # | Giả thuyết | Thí nghiệm | Kết quả | Kết luận |
| --- | --- | --- | --- | --- |

## 4. Nguyên nhân gốc
Cơ chế gây ra lỗi, chỉ tới file và dòng. Vì sao test hiện có không bắt được.

## 5. Cách sửa và kiểm chứng
Đã đổi gì, vì sao cách này. Test nào giờ bảo vệ. Lệnh đã chạy và kết quả.

## 6. Nhìn lại
Điều gì làm mất thời gian. Dấu hiệu nào lẽ ra phải thấy sớm hơn.

## 7. Đầu ra
- [ ] Test tái hiện: `test/...`
- [ ] Bài học trong LESSONS.md (hoặc ghi "không có gì mới")
- [ ] Lint hoặc test mới chặn cả lớp lỗi này (nếu làm được)
- [ ] Ca kiểm thử thủ công mới hoặc siết lại (nếu bug đã lọt tới người dùng)
- [ ] Bảng lỗi trong ARCHITECTURE.md mục 5 (nếu message hoặc cách xử lý đổi)
```

## Mức độ

Dùng thang của [AUDIT_CHECKLIST.md](../AUDIT_CHECKLIST.md): **High** là sai dữ liệu hiển thị, crash, không phục hồi được; **Medium** là trải nghiệm kém hoặc thiếu test cho nhánh lỗi; **Low** là trình bày, tài liệu.

## Danh sách

| Ngày | Bug | Mức độ | Bài học |
| --- | --- | --- | --- |
| 2026-12-26 | [Trình đọc màn hình không thấy bảng chọn, lỗi `ui::AXTree`](2026-12-26-panel-missing-from-screen-readers.md) | Medium | `ModalBarrier` không đi cùng `OverlayPortal` |
