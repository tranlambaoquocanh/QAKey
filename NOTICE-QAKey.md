# QAKey

QAKey là bản sửa đổi của **OpenKey** (https://github.com/tuyenvm/OpenKey),
Copyright © 2019 Tuyen Mai, phát hành theo giấy phép GPL-3.0 (xem `LICENSE`).
Phần sửa đổi: Copyright © 2027 TLBQA.
QAKey cũng theo GPL-3.0 và không phải là bản chính thức của OpenKey.

## Ghi công khi chia sẻ lại

Điều khoản bổ sung theo mục 7(b) và 7(c) của GPL-3.0, áp dụng cho phần do TLBQA thêm vào:

- Giữ nguyên các dòng bản quyền, gồm "QAKey © 2027 TLBQA" và "OpenKey © 2019 Tuyen Mai", trong mã nguồn và ở nơi ứng dụng hiện thông tin bản quyền.
- Bản đã sửa đổi phải ghi rõ là bản sửa đổi từ QAKey của TLBQA, không được giới thiệu như bản gốc.

Additional terms under GPL-3.0 sections 7(b) and 7(c), for the material added by TLBQA: preserve the copyright notices "QAKey © 2027 TLBQA" and "OpenKey © 2019 Tuyen Mai" in the source and in the legal notices the app displays, and mark modified versions as modified from QAKey by TLBQA.

## Các thay đổi

Thay đổi từ 2027-01-01, dựa trên commit 89c2fd3:

- Sửa lỗi thừa chữ trong ô tìm kiếm Spotlight trên macOS mới.
- Đổi tên, mã định danh và biểu tượng app (biểu tượng vẽ bằng ChatGPT).
- Thay phần kiểm tra cập nhật của OpenKey bằng phần tự cập nhật từ trang GitHub của QAKey.
- Khởi động cùng máy dùng SMAppService (macOS 13 trở lên), mặc định tắt.
- Báo rõ khi có OpenKey hoặc QAKey khác đang chạy.
- Làm lại toàn bộ cửa sổ, menu và biểu tượng thanh menu bằng SwiftUI; bỏ storyboard cũ. Cần macOS 14 trở lên.
- Tự chạy ngay khi được cấp quyền Trợ năng, không phải mở lại app.
- Tự bật lại khi macOS tạm ngắt bộ gõ; sửa lỗi bộ nhớ khi kiểm tra ngôn ngữ bàn phím.
- Thêm danh sách ứng dụng loại trừ: QAKey tắt hẳn trong các ứng dụng đó.
- Thêm thông báo nổi khi chuyển Việt – Anh bằng phím tắt.
- Viết lại phần sửa dấu cho thanh địa chỉ Chrome, Edge, Brave, Cốc Cốc (trước là bản thử nghiệm): chỉ chạy trong thanh địa chỉ, không chạy trong trang web; mặc định bật.
