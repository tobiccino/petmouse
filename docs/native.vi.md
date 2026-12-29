# PetMouse 2.1.1 · Bản native cũ

> Tài liệu lưu trữ cho bản 2.x. Các tệp trong `dist/` được tạo khi build cục bộ. Xem [bản Electron hiện tại](../README.vi.md).

Thú cưng đi cạnh con trỏ trên macOS 13 trở lên. Mở `dist/PetMouse.app` hoặc giải nén `dist/PetMouse.zip` rồi mở ứng dụng. Bản build sẵn dành cho Apple Silicon. Đây là ứng dụng độc lập viết bằng Swift, lấy cảm hứng từ [video hổ và cừu](https://x.com/qiunai_ai/status/2136288306367472041); đồ họa vector và tiếng kêu được tạo trong ứng dụng.

![Mèo mun và cừu](assets/PetMouse.gif)

![Sáu pet mới](assets/MeowPets.png)

Bản 2.1 bổ sung Corgi, Shiba Inu, Gấu trúc đỏ, Cáo đỏ, Hamster và Thỏ bông, chuyển từ [MeowCursor của Lergo55](https://github.com/Lergo55/meow-cursor/tree/628a56574b9fb72641bfe6cf67e670fbc4bda783) theo [giấy phép MIT](../ThirdParty/MeowCursor.LICENSE.txt). Màu sắc, hình vẽ vector và tiếng kêu đã được điều chỉnh cho bộ chuyển động của PetMouse. Mã 0–26 không thay đổi, các mẫu mới dùng mã 27–32 trên cả hai nền tảng.

![33 thú cưng](assets/Pets.png)

![Đi bộ và chạy theo con trỏ](assets/Run.gif)

## Bản Windows song song

- Chép `dist/PetMouse-Windows-x64.zip` sang Windows 10/11 x64, giải nén và mở `PetMouse.exe`. Xem [hướng dẫn Windows](../Windows/README.md). Không cần cài .NET trên máy chạy.
- Mã C# WinForms nằm tại `Windows/`. Để đóng gói lại trên macOS, cài .NET SDK 10, rồi chạy `bash build-windows.sh`. Trên Windows dùng `dotnet publish Windows/PetMouse.csproj -c Release -o dist/PetMouse-Windows-x64`.
- Mã pet và định dạng tệp mẫu dùng chung với Mac. Phần vẽ, chuyển động và tổng hợp âm thanh là bản chuyển mã từ Swift; khi đổi logic cần cập nhật cả hai thư mục.

## Tùy chỉnh

- **Tổng quan** có công tắc bật/tắt, 6 động tác xem thử và ảnh lớn của thú cưng. Đóng bản CatMouse trước khi mở PetMouse. Hai bản dùng chung mã định danh để giữ thiết lập cũ.
- **Tùy chỉnh thú cưng** hoặc bấm ảnh góc phải để chọn pet trong 6 nhóm, chỉnh cỡ, đổi màu lông, viền mắt, viền ngoài và bóng. Màu, viền và bóng được lưu riêng cho mỗi pet. Kích thước dùng chung.
- **Xuất mẫu** lưu tên, loại pet, ngoại hình và cỡ vào tệp JSON `.petmouse`. Dùng **Thêm**, thả tệp vào cửa sổ hoặc mở tệp bằng PetMouse. Mẫu dùng bộ chuyển động có sẵn, không nạp mã, hình động ngoài hay tệp `.catcursor` của sản phẩm khác.
- **Cài đặt → Con trỏ → Dùng con trỏ chữ I trên văn bản** (mặc định bật): khi ứng dụng hiện con trỏ chọn chữ, PetMouse nhường chỗ cho nó. Rê ra ngoài để dùng lại chấm tròn hoặc dấu chân. Pet vẫn đi theo chuột. Nếu ứng dụng giữ mũi tên trên một đoạn chữ, PetMouse vẫn dùng chấm hoặc dấu chân.
- **Hiện trong ảnh chụp** dùng `NSWindow.sharingType`; công cụ dùng ScreenCaptureKit có thể bỏ qua yêu cầu này. Nên tạm dừng khi cần chắc chắn ẩn pet.
- **Hành động**: tắt riêng 11 nhóm phản ứng. **Chung**: nghe thử, đổi âm lượng, bật chạy ngoài sân chơi, mở khi đăng nhập và chọn phím tạm dừng toàn hệ thống (mặc định ⌥⇧P). Khởi động cùng máy mặc định tắt. Nên đặt ứng dụng vào Applications trước khi bật; macOS có thể yêu cầu duyệt trong Mục đăng nhập.

## Thử nhanh

- Mở **Thú cưng**, lọc theo nhóm, di chuột lên một ô để xem thử rồi bấm chọn. Mèo mun là mặc định khi chưa lưu lựa chọn. Dáng mèo được dựng từ ảnh mẫu người dùng cung cấp. Các pet khác là bản vẽ riêng theo danh mục, không bao gồm các tệp trả phí của Cat Cursor.
- Thanh dưới có 11 thao tác. Dùng mục **Hoạt ảnh** trong **Khung hình** hoặc **Tỉ lệ 1:1** để xem cả 16 trạng thái, kể cả các bước chuyển giữa đi, chạy, ngồi, nằm, ngủ và thức dậy. Bấm một trong 12 khung để xem ở kích thước thật.
- Rê chậm để đi bộ, rê nhanh để pet chạy đuổi theo chấm. Bấm **Di chuyển** trong sân chơi và giữ yên chuột để xem thử ba sải chạy.
- Khi rê chậm, nhịp bước thay đổi theo tốc độ. Pet giữ nhịp qua các khoảng ngắt ngắn, hạ chân khi dừng và ngồi sau khoảng 1,2 giây.
- Khi rê nhanh liên tục, pet tăng tốc theo con trỏ để tránh tụt lại trên màn hình rộng. Trên macOS 14 trở lên với màn hình trên 60 Hz, ứng dụng đồng bộ với màn hình khi pet di chuyển và trở về nhịp thấp hơn khi nghỉ.
- Nhấp trái hoặc phải để vồ bằng chân tương ứng (370 ms); nhấp đúp lặp lại cùng bên. Nhấn nút giữa để chụp bằng cả hai chân (450 ms). Cuộn ngang hoặc dọc để cuộn tròn. Lắc nhẹ để xoay vui, lắc mạnh để ngã.
- Dừng chuột khoảng 1,2 giây để ngồi, sau 3,6 giây pet ngủ. Di chuột để đánh thức. Nhấn **L** trong sân chơi hoặc bấm **Tải · L** để bật/tắt tư thế chờ tải. Đây là trạng thái mô phỏng, không theo dõi việc tải dữ liệu của ứng dụng khác.
- Trong **Sân chơi**, bấm **Âm lượng** để thử tăng 20 điểm phần trăm (giảm 20 nếu mức hiện tại trên 80%), rồi tự trở về mức cũ. Kéo thanh vàng bên trái hoặc chọn thanh và bấm ↑/↓ để chỉnh từng 2 điểm. Đây là âm lượng mô phỏng, không thay đổi âm lượng máy.
- Tăng hoặc giảm âm lượng macOS để thú cưng kêu ngay cả khi đang đi/chạy. Bóng thoại thay đổi kích thước theo âm lượng. Thanh ngoài sân chơi chỉ hiển thị, không chặn chuột. Thiết bị HDMI, USB hoặc Bluetooth không cung cấp mức âm lượng qua Core Audio có thể không kích hoạt tính năng này.
- Kéo và thả cuộn len để ném. Nhấp đúp hoặc bấm phải vào 2027.txt để đọc hướng dẫn. Kéo nền trống không kích hoạt tư thế ôm vật. Ngoài sân chơi, chỉ nhận phiên kéo do macOS báo qua thay đổi số phiên của drag pasteboard, không đọc nội dung. Ứng dụng tự xử lý kéo nội bộ có thể không phát tín hiệu này.
- Nút tùy chỉnh cho phép đổi cỡ, âm thanh, tạm dừng và tắt theo chuột bên ngoài sân chơi. Lựa chọn thú, cỡ, âm thanh và chế độ desktop được lưu cục bộ.
- **Đóng cửa sổ không thoát ứng dụng.** Dùng biểu tượng dấu chân trên thanh menu để mở lại, tạm dừng hoặc thoát.

## Phạm vi

Mặc định **Thay con trỏ bằng chấm đen** được bật trong sân chơi và khi chạy nền. Chấm bám trực tiếp vào điểm bấm, độc lập với chuyển động của pet. Hai lớp trong suốt nằm trên menu thông thường, không lấy focus hoặc chặn click. Tắt tùy chọn này trong menu dấu chân để giữ pet và dùng con trỏ gốc. Tạm dừng hoặc thoát sẽ trả lại quyền hiển thị con trỏ cho macOS.

Tính năng thay con trỏ khi chạy nền sử dụng thuộc tính WindowServer không công khai `SetsCursorInBackground` của riêng kết nối PetMouse. Nếu API không khả dụng, ứng dụng giữ con trỏ hệ thống khi chạy nền. Hành vi có thể thay đổi theo phiên bản macOS. Cửa sổ hệ thống được bảo vệ có thể che thú cưng. App đăng ký riêng tổ hợp phím tạm dừng, không ghi nội dung gõ, không ghi màn hình và không gửi dữ liệu qua mạng.

## Build và kiểm tra

Cần Xcode hoặc Command Line Tools có Swift 5.9 trở lên. Không cần thư viện bên ngoài.

```sh
swift test
bash build.sh
open dist/PetMouse.app
```

Script tạo bản native cho kiến trúc máy build, ký ad hoc và đóng gói ZIP. Bản này chưa ký Developer ID hay notarize để phân phối qua Internet.

Chạy từng lệnh dưới đây khi cần. Smoke test yêu cầu phiên đồ họa, chế độ theo chuột ngoài sân chơi đang bật và nên đóng PetMouse đang chạy trước. Test nhấp vào chính cửa sổ thử nghiệm, không di chuyển con trỏ hệ thống.

```sh
dist/PetMouse.app/Contents/MacOS/PetMouse --smoke-test -sound NO -desktop YES
swift run PetMouse --preview dist
swift run PetMouse --gif dist/PetMouse.gif
```

Lệnh preview xuất nội dung 5 tab và 4 bảng tùy chỉnh; trong sân chơi, thú cưng và con trỏ nằm trong hai cửa sổ riêng. Dùng `--compact-preview` để kiểm tra giao diện nhỏ nhất.
