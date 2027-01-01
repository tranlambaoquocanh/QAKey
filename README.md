<p align="center"><img src="docs/images/icon.png" width="160" alt="Biểu tượng QAKey"></p>
<h1 align="center">QAKey</h1>
<p align="center">Bộ gõ tiếng Việt cho Mac</p>
<p align="center"><a href="https://github.com/tranlambaoquocanh/QAKey/releases/latest"><img src="docs/images/tai-ve.svg" width="260" alt="Tải QAKey cho Mac"></a></p>
<p align="center">Bấm nút trên, rồi chọn file <b>.dmg</b> trong mục Assets. Cần chip Apple (M1 trở lên), macOS 14 trở lên.</p>
<p align="center"><a href="#english">English below</a></p>

![Cài đặt chung](docs/images/light-general.png)

> QAKey là ứng dụng cá nhân của TLBQA, được phát triển từ [OpenKey](https://github.com/tuyenvm/OpenKey) và chia sẻ miễn phí, không nhằm mục đích thương mại.

## Tính năng

- Kiểu gõ Telex, VNI, Simple Telex và nhiều bảng mã.
- Biểu tượng thanh menu cho biết đang gõ gì: **V** là tiếng Việt, **E** là tiếng Anh.
- Chuyển Việt – Anh bằng phím tắt (mặc định ⌥ Z), có thông báo nổi ở cuối màn hình.
- Danh sách ứng dụng loại trừ: QAKey tắt hẳn trong các ứng dụng đó.
- Gõ tắt, chuyển mã văn bản, nhớ chế độ gõ theo từng ứng dụng.
- Giao diện sáng và tối.
- Tự cập nhật: có bản mới thì bấm **Cập nhật** trong Cài đặt → Giới thiệu.

| Cách gõ | Ứng dụng |
|---|---|
| ![Cách gõ](docs/images/light-typing.png) | ![Ứng dụng](docs/images/light-apps.png) |

## Cài đặt

Cần Mac chip Apple (M1 trở lên) và macOS 14 trở lên.

1. Tải file `.dmg` mới nhất trong mục [Releases](../../releases/latest).
2. Thoát bộ gõ đang dùng, mở file `.dmg` rồi kéo QAKey vào thư mục Applications.
3. Mở QAKey. App chưa đăng ký với Apple nên lần đầu macOS sẽ chặn: vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật**, kéo xuống phần Bảo mật, bấm **Vẫn mở**.
4. Làm theo cửa sổ hướng dẫn để bật QAKey trong mục **Trợ năng**. Bộ gõ cần quyền này để nhận phím bạn gõ.

## Tự build

Chỉ cần Command Line Tools của Apple, không cần Xcode.

```bash
./build-qakey.sh
```

App nằm ở `../build/QAKey.app`. Đóng gói thành file `.dmg`:

```bash
./make-dmg.sh
```

## Bản quyền và giấy phép

- QAKey © 2027 TLBQA
- Phát triển từ [OpenKey](https://github.com/tuyenvm/OpenKey) © 2019 Tuyen Mai

Phát hành theo [GNU GPL v3.0](LICENSE), không kèm bảo hành. Khi chia sẻ lại hoặc sửa đổi, vui lòng giữ nguyên thông tin bản quyền và ghi đầy đủ tên tác giả. Chi tiết và danh sách thay đổi ở [NOTICE-QAKey.md](NOTICE-QAKey.md).

---

## English

QAKey is a free Vietnamese input method for Mac. It needs Apple silicon (M1 or later) and macOS 14 or later. The app's interface is in Vietnamese.

> QAKey is a personal app by TLBQA, developed from [OpenKey](https://github.com/tuyenvm/OpenKey) and shared for free, with no commercial purpose.

- Telex, VNI and Simple Telex typing, with several character encodings.
- The menu bar icon shows the current mode: **V** for Vietnamese, **E** for English. Press ⌥ Z to switch.
- Excluded apps, text shortcuts, encoding conversion, light and dark appearance, in-app updates.

**Install**

1. Download the `.dmg` file from the [latest release](../../releases/latest).
2. Quit any other Vietnamese input method, open the `.dmg` and drag QAKey into Applications.
3. Open QAKey. The app is not registered with Apple, so macOS blocks it the first time: go to **System Settings → Privacy & Security**, scroll down to Security and click **Open Anyway**.
4. Follow the on-screen guide to turn on QAKey under **Accessibility**. An input method needs this permission to receive the keys you type.

**License**

QAKey © 2027 TLBQA. Developed from OpenKey © 2019 Tuyen Mai. Released under the [GNU GPL v3.0](LICENSE), without warranty. If you share or modify it, please keep the copyright notices and credit the authors in full. See [NOTICE-QAKey.md](NOTICE-QAKey.md).
