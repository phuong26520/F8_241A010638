# Lab F8 - Dữ liệu từ xa, quản lý trạng thái & build APK Flutter

## 1. Tên bài

F8 - Ứng dụng đọc tin tức từ API, quản lý trạng thái với ChangeNotifier và build APK release Flutter.

## 2. Thông tin sinh viên

Nguyễn Hoài Phương - MSSV 241A010638 - Lớp LTTTBDD - Môn INT4211.

## 3. Mô tả ngắn gọn

Ứng dụng gọi dữ liệu bài viết và thông tin tác giả từ API `jsonplaceholder.typicode.com` qua gói `http`. Tầng gọi mạng được tách riêng trong `DichVuApi`, trạng thái danh sách được quản lý tập trung bằng `ChangeNotifier` kết hợp `ListenableBuilder`, và màn hình chi tiết dùng `FutureBuilder` để tải thông tin tác giả. Ứng dụng tích hợp cả lưu bản sao ngoại tuyến bằng `sqflite` và phân trang khi cuộn, đồng thời khai báo quyền `INTERNET` trong manifest chính để APK release gọi mạng bình thường.

## 4. Cấu trúc chính

- `lib/models/bai_viet.dart`: mô hình `BaiViet` và `TacGia`, giải mã JSON an toàn với hàm chuyển đổi `_soNguyen`.
- `lib/data/dich_vu_api.dart`: lớp `DichVuApi` và ngoại lệ `LoiMang`, dựng URL bằng `Uri.replace(queryParameters:)`, đặt hạn chờ 15 giây, phân biệt lỗi mạng/timeout/404/5xx và giải mã UTF-8 bằng `utf8.decode(res.bodyBytes)`.
- `lib/data/csdl.dart`: lớp `Csdl` sử dụng `sqflite` để lưu và đọc bản sao danh sách bài viết ngoại tuyến kèm mốc thời gian lưu.
- `lib/state/kho_bai_viet.dart`: lớp `KhoBaiViet` kế thừa `ChangeNotifier`, quản lý enum `TrangThai` (ban đầu, đang tải, xong, lỗi), lọc theo từ khóa, làm mới giữ dữ liệu cũ, đọc/ghi bản sao ngoại tuyến và phân trang khi cuộn.
- `lib/main.dart`: giao diện `ManDanhSach` (tìm kiếm, 4 trạng thái, thông báo dữ liệu ngoại tuyến, `RefreshIndicator`, `ScrollController` tải thêm) và `ManChiTiet` (`FutureBuilder` gọi thông tin tác giả).
- `android/app/src/main/AndroidManifest.xml`: khai báo quyền `INTERNET` và `ACCESS_NETWORK_STATE`.
- `test/widget_test.dart`: kiểm thử `DichVuApi`, `KhoBaiViet` (phân trang, lưu/đọc ngoại tuyến) và widget chi tiết.

## 5. Các chức năng đã làm

- Tách toàn bộ URL và xử lý HTTP/JSON vào `DichVuApi`, màn hình không chứa URL.
- Bắt đủ các tình huống lỗi: mất kết nối mạng (`SocketException`), quá hạn chờ (`TimeoutException`), `404`, `5xx` và hiển thị thông điệp riêng cho từng loại.
- Giải mã JSON bằng `utf8.decode(res.bodyBytes)` và ép kiểu an toàn trong `fromJson`.
- Quản lý trạng thái bằng `ChangeNotifier` + `ListenableBuilder` bọc đúng phần `body` của danh sách.
- Xử lý đủ bốn trạng thái: đang chờ, lỗi (kèm nút Thử lại), danh sách rỗng và có dữ liệu.
- Kéo để làm mới bằng `RefreshIndicator`, giữ nguyên danh sách cũ và báo lỗi qua `SnackBar` nếu làm mới thất bại.
- Màn hình chi tiết gọi API lấy thông tin tác giả qua `FutureBuilder` với `Future` khởi tạo một lần trong `initState`, kiểm tra `mounted` trước khi dùng `context`.
- Khai báo quyền `INTERNET` trong `android/app/src/main/AndroidManifest.xml` để bản release gọi được mạng.

## 6. Bài nâng cao đã làm

### NC1 - Lưu bản sao ngoại tuyến bằng sqflite (nối F7)

Sử dụng lớp `Csdl` trong `lib/data/csdl.dart` dùng `sqflite` để lưu danh sách bài viết vào CSDL `bai_viet_ngoai_tuyen.db` sau khi `layDanhSach()` thành công. Khi gọi mạng thất bại và chưa có dữ liệu trên RAM, `KhoBaiViet` tự đọc dữ liệu từ SQLite và hiển thị kèm dòng thông báo `"Dữ liệu đã lưu lúc ..."` ở đầu danh sách.

### NC2 - Phân trang khi cuộn

Ở `DichVuApi.layDanhSach()`, URL truyền thêm tham số `_start` và `_limit` (mỗi trang 20 bài). Trong `KhoBaiViet`, hàm `taiThem()` sử dụng cờ `_dangTaiThem` riêng biệt với `TrangThai.dangTai` để không làm mất danh sách đang hiển thị khi nạp thêm trang kế tiếp. Tại `ManDanhSach`, `ScrollController` lắng nghe vị trí cuộn gần cuối danh sách (`maxScrollExtent - 200`) để tự động gọi `_kho.taiThem()` và hiển thị vòng xoay tải thêm ở cuối `ListView`.

## 7. Cách chạy và kiểm thử

Mở project bằng Android Studio hoặc VS Code, chạy `flutter pub get`, sau đó chạy ứng dụng trên thiết bị/AVD. Có thể làm sạch build, kiểm tra mã và đóng gói APK release bằng các lệnh:

- `flutter clean`
- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter build apk --release`
