# PetMouse 2.1.1 · Windows x64

Giải nén toàn bộ **PetMouse-Windows-x64.zip** vào một thư mục có quyền đọc/ghi, rồi chạy **PetMouse.exe**. Không cần cài .NET, không cần chạy bằng quyền quản trị. Dành cho Windows 10/11 x64. Đây là bản chưa ký số, Windows có thể hiện SmartScreen. Không tắt các cơ chế bảo vệ của Windows.

- Pet đi theo chuột bên ngoài ứng dụng. Trong cửa sổ PetMouse, chọn **Sân chơi** để tương tác trực tiếp. Các trang khác dùng hình xem trước.
- Tạm dừng/tiếp tục: **Alt + Shift + P**. Đổi tổ hợp ở Cài đặt → Chung. Nếu trùng phím gõ tiếng Việt, thử **Ctrl + Alt + P**.
- Đóng cửa sổ chỉ thu xuống khay hệ thống. Bấm biểu tượng mèo gần đồng hồ để mở lại. Bấm phải → **Thoát PetMouse** để thoát.
- Chọn ảnh góc phải để đổi pet, màu lông, viền, bóng và cỡ. Nhấn ‹ / › để xem thêm pet cùng nhóm. Dùng **Xuất mẫu** trên Mac hoặc Windows, rồi kéo tệp .petmouse vào cửa sổ bản kia. Không dùng tệp .catcursor.
- Cài đặt → Con trỏ: chấm tròn, dấu chân hoặc Windows. Nếu Windows không cho ẩn mũi tên, app giữ con trỏ hệ thống. Khi dùng con trỏ tùy chỉnh có thể thấy hai tiến trình PetMouse: tiến trình phụ chờ ứng dụng thoát để khôi phục con trỏ nếu cần. Không thay đổi bộ con trỏ trong Registry.
- Cài đặt → Con trỏ → **Dùng con trỏ chữ I trên văn bản** (mặc định bật): trả lại con trỏ chọn chữ khi ứng dụng dùng nó. Ra ngoài, chấm tròn hoặc dấu chân tự hiện lại. Pet vẫn đi theo chuột.
- Cài đặt → Hành động cho phép bật/tắt từng phản ứng. Phím L trong Sân chơi bật/tắt tư thế chờ tải. Nhấp hai lần vào 2027.txt trong Sân chơi để xem hướng dẫn. Kéo và ném cuộn len. Phản ứng kéo vật ngoài desktop dựa trên khoảng di chuyển khi giữ nút trái.
- Bấm Âm lượng trong Sân chơi để thử; kéo thanh dọc hoặc dùng mũi tên sau khi chọn thanh. Thanh thử không thay đổi âm lượng hệ thống. Thay đổi âm lượng đầu ra thực cũng kích hoạt phản ứng trên desktop nếu thiết bị hỗ trợ Windows Core Audio.
- Khung hình và Tỉ lệ 1:1 có đủ 16 trạng thái. Esc để đóng bảng hoặc quay lại Tổng quan.
- Thiết lập lưu tại %LOCALAPPDATA%\PetMouse\settings.json. Chỉ khi bạn bật **Mở khi đăng nhập**, ứng dụng mới đăng ký chạy nền cho người dùng hiện tại. Hãy tắt tùy chọn này trước khi chuyển thư mục hoặc xóa ứng dụng.
- Không bảo đảm hiển thị trên màn hình bảo mật UAC hoặc ứng dụng toàn màn hình độc quyền. Việc loại lớp nổi khỏi ảnh chụp phụ thuộc công cụ và phiên bản Windows. Tạm dừng để chắc chắn ẩn pet khi chia sẻ màn hình.

Bản này biên dịch chéo trên macOS, chưa chạy thử trên Windows. Có kèm .NET Windows Desktop và NAudio. Xem các tệp giấy phép đi kèm.

Thư viện có 33 thú cưng. Corgi, Shiba Inu, Gấu trúc đỏ, Cáo đỏ, Hamster và Thỏ bông được chuyển từ MeowCursor của Lergo55 theo giấy phép MIT (MeowCursor.LICENSE.txt).
