<p align="center"><img src="electron/app/icon.png" alt="PetMouse" width="90"></p>
<h1 align="center">PetMouse</h1>

<p align="center">
  <a href="README.md">English</a> · <a href="README.vi.md">Tiếng Việt</a>
</p>

[![MIT](https://img.shields.io/badge/license-MIT-318664)](LICENSE)
[![macOS & Windows](https://img.shields.io/badge/macOS%20arm64%20%7C%20Windows%20x64-302929)](https://github.com/tobiccino/petmouse/releases)
[![Version](https://img.shields.io/github/v/release/tobiccino/petmouse)](https://github.com/tobiccino/petmouse/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/tobiccino/petmouse/total)](https://github.com/tobiccino/petmouse/releases)
[![Buy me a coffee on Ko-fi](https://img.shields.io/badge/Ko--fi-Buy_me_a_coffee-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/tobiccino)

Chọn một thú cưng đi theo con trỏ. Rê chậm để pet đi bộ, lướt nhanh để pet chạy đuổi theo, cuộn chuột để pet lăn tròn. Khi bạn dừng tay vài giây, pet sẽ cuộn mình ngủ.

![PetMouse đi bộ và chạy](docs/assets/Run.gif)

## Tải ứng dụng

[**macOS · Apple Silicon**](https://github.com/tobiccino/petmouse/releases/latest/download/PetMouse-macOS-arm64.zip) · [**Windows · x64**](https://github.com/tobiccino/petmouse/releases/latest/download/PetMouse-Windows-x64.zip) · [Tất cả phiên bản](https://github.com/tobiccino/petmouse/releases)

Thoát hẳn phiên bản cũ từ menu cạnh đồng hồ trước khi mở bản mới. Không cần cài riêng Node.js hoặc .NET.

- **Mac:** giải nén và chuyển `PetMouse.app` vào Applications. Bản Mac ký ad hoc, chưa được Apple công chứng.
- **Windows:** giải nén **toàn bộ thư mục**, sau đó mở `PetMouse.exe` bên trong. Bản Windows chưa ký số, được biên dịch trên Mac và cần chạy thử trên Windows.

Đóng cửa sổ cài đặt chỉ ẩn cửa sổ. Nhấn **Option + Shift + P** trên Mac hoặc **Alt + Shift + P** trên Windows để tạm dừng hoặc tiếp tục. Muốn thoát hẳn, chọn **Thoát PetMouse** trong menu cạnh đồng hồ.

![Tổng quan PetMouse](docs/assets/Home.png)

## Làm quen với pet

![Thư viện 33 pet](docs/assets/Pets.png)

- **Thú cưng:** chọn 33 pet trong 6 nhóm. Đổi màu lông, mắt, đường viền, bóng và kích thước. Chia sẻ mẫu bằng tệp `.petmouse`.
- **Sân chơi:** thử nhấp trái, phải, giữa, cuộn, lắc chuột và kéo cuộn len. Thanh âm lượng trong sân chơi chỉ mô phỏng, không thay đổi âm lượng máy.
- **Khung hình / Tỉ lệ 1:1:** xem 16 trạng thái theo từng khung hình hoặc ở kích thước thật.
- **Cài đặt:** bật tắt 11 phản ứng, chọn chấm tròn, dấu chân hoặc con trỏ hệ thống. Có thể giữ con trỏ chữ I khi chọn văn bản, đổi phím tắt, chỉnh tiếng kêu và bật chạy khi đăng nhập.

## Quyền riêng tư và giới hạn

PetMouse xử lý sự kiện chuột và thay đổi âm lượng ngay trên máy, không gửi dữ liệu đầu vào lên mạng. Nút ủng hộ mở Ko-fi bằng trình duyệt. Một số công cụ chụp màn hình vẫn có thể thấy pet, hãy tạm dừng nếu cần ẩn hoàn toàn. Con trỏ tùy chỉnh trên Mac dùng tính năng không công khai của WindowServer nên có thể bị ảnh hưởng khi cập nhật macOS.

Khi chưa có thiết lập, ứng dụng thử đọc cài đặt 2.x. Bản mới lưu `preferences.json` trong `~/Library/Application Support/PetMouse` hoặc `%APPDATA%\PetMouse`. Chỉ nên bật tự khởi động cho một phiên bản.

## Build từ mã nguồn

Cần Node.js 22.12+ và npm. Để biên dịch cầu nối macOS cần Mac Apple Silicon và Xcode Command Line Tools. Cầu nối Windows cần .NET SDK 10. Giữ cả thư mục `Sources/PetMouse/` và `Windows/` vì các cầu nối dùng lại một phần mã nguồn native.

```sh
cd electron
npm ci
npm test
npm start
```

Chạy `npm run dist:mac` hoặc `npm run dist:win` trong `electron/`. Để đóng gói cả hai trên Mac, cài đủ hai bộ công cụ rồi chạy `npm run dist`. Tệp ZIP nằm trong `dist/Electron/`.

[Đóng góp](CONTRIBUTING.md) · [Lịch sử phiên bản](CHANGELOG.md) · [Bản native 2.x](docs/native.vi.md)

## Giấy phép và ghi công

[MIT](LICENSE) © 2026 [Tobiccino](https://github.com/tobiccino). Phần âm thanh trên Windows dùng [NAudio](Windows/NAudio.LICENSE.txt). Các thành phần bên thứ ba giữ giấy phép riêng.

Nếu thấy PetMouse hữu ích, bạn có thể [mời mình một ly cà phê trên Ko-fi](https://ko-fi.com/tobiccino).
