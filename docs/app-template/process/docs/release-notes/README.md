# Release note

Mỗi bản phát hành một file `<phiên bản>.md` ở đây, do `/release` viết từ mục tương ứng của [CHANGELOG.md](../CHANGELOG.md). File này đi kèm gói phát hành (đổi tên thành `RELEASE_NOTES.md`) và là nội dung của GitHub Release.

Mỗi ngôn ngữ một khối `<details>` thu gọn được, tiếng Anh mở sẵn. GitHub không có tab, và tiêu đề trong release note không có mã neo, nên link kiểu `#tiếng-việt` không nhảy được; đừng dùng. Giữ một dòng trống sau `<summary>` và trước `</details>`, thiếu thì Markdown bên trong không được hiển thị.

## Mẫu

```markdown
<details open>
<summary><b>English</b></summary>

<Một câu: app là gì, bản này có gì chính.>

### Installation

1. Unzip the release package anywhere and run the program inside. Keep all the files and folders next to it.
2. <Những gì máy cần có, ví dụ kết nối Internet. Không cần gì thêm thì ghi rõ.>

The full user guide (Vietnamese) is `USER_MANUAL.md` inside the package.

### What's new

- <các dòng Thêm / Đổi / Sửa của CHANGELOG, mỗi ý một dòng>

### Known limitations

- <các dòng Giới hạn đã biết của CHANGELOG>

</details>

<details>
<summary><b>Tiếng Việt</b></summary>

<cùng nội dung, cùng thứ tự, bằng tiếng Việt: Cài đặt · Có gì mới · Giới hạn đã biết>

</details>
```
