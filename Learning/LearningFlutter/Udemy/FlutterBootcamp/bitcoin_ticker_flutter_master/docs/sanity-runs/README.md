# Kết quả sanity test

Mỗi lần chạy [SANITY_TEST.md](../SANITY_TEST.md) để lại một file ở đây: `<phiên bản>-<YYYY-MM-DD>.md`. File đã ghi thì không sửa lại; chạy lại sau khi sửa bug là một file mới (cùng phiên bản, ngày mới, hoặc thêm hậu tố `-2` nếu cùng ngày).

`/release` tạo file với mọi ca đang `Áp dụng`, cột kết quả để trống. Người dùng điền trực tiếp, hoặc nói kết quả để phiên chính điền thay. `/release tag` đọc file này để quyết định có gắn tag không.

## Mẫu

```markdown
# Kết quả sanity — <phiên bản> — <YYYY-MM-DD>

| | |
| --- | --- |
| Bản build | `dist/bitcoin_ticker-<phiên bản>-windows.zip`, build từ commit `<mã>` |
| Môi trường | Windows <phiên bản>, mạng <công ty qua proxy / nhà> |
| Người chạy | |
| Đặc tả | SANITY_TEST.md tại commit `<mã>` |

| Ca | Ưu tiên | Kết quả | Thực tế (chỉ ghi khi không đạt hoặc không chạy được) | Bug |
| --- | --- | --- | --- | --- |
| ST-NF-01 | Cao | | | |

Kết quả ghi một trong ba: `Đạt`, `Không đạt` (kèm số thao tác sai và nguyên văn thứ đã thấy), `Không chạy được` (kèm lý do).

## Quan sát khác

Điều bất thường thấy được ngoài các ca.

## Kết luận

`ĐẠT` / `KHÔNG ĐẠT` — số ca đạt trên tổng, các ca Cao không đạt, quyết định của người dùng về từng ca Trung bình không đạt.
```

## Các lần chạy

| Ngày | Phiên bản | Kết luận | File |
| --- | --- | --- | --- |
| 2026-12-15 | 1.0.0 | Chưa chạy | [1.0.0-2026-12-15.md](1.0.0-2026-12-15.md) |
