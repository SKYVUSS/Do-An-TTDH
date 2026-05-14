# Movie App - Ứng Dụng Xem Phim

Ứng dụng xem phim được xây dựng bằng **Flutter/Dart**, cho phép người dùng duyệt, tìm kiếm và xem trailer các bộ phim.

### Tính Năng

### Tính năng chính:
- **Trang chủ** với banner carousel tự động cuộn
- **Danh sách phim** theo các danh mục: Xu Hướng, Phổ Biến, Đề Xuất
- **Tìm kiếm phim** theo tên
- **Xem chi tiết phim**: thông tin, thể loại, diễn viên, đạo diễn
- **Xem Trailer** video cho mỗi phim
- **Đăng ký/Đăng nhập** tài khoản
- **Danh sách yêu thích** - lưu phim yêu thích
- **Hồ sơ người dùng**

### Công nghệ sử dụng:
- **Flutter** - Framework UI đa nền tảng
- **Dart** - Ngôn ngữ lập trình
- **video_player** & **chewie** - Phát video
- **shared_preferences** - Lưu trữ dữ liệu local
- **Node.js** - Media Server

### Cài Đặt & Chạy

### Yêu cầu hệ thống:
- **Flutter SDK** 3.10.6 / **Dart SDK** 3.0.6
- **Node.js** >= 14.0
- **Android Studio** với Android Emulator (AVD: Medium Phone API 36.1)
- Hệ điều hành: **Windows** (đã kiểm thử)

### Bước 1: Cài đặt Flutter dependencies
```bash
cd bai_tap_lon_ung_dung
flutter pub get
```

### Bước 2: Khởi động Media Server (hình ảnh + video)
Mở terminal và chạy:
```bash
node image_server.js
```
Server khởi động tại `http://localhost:8888`. **Phải chạy trước khi mở app.**

### Bước 3: Khởi động API Server (đăng nhập, đặt vé)
Mở terminal khác và chạy:
```bash
node api_server.js
```
API server chạy tại `http://localhost:3000`.

### Bước 4: Khởi động Android Emulator
Mở Android Studio → Device Manager → nhấn **Play** để khởi động emulator.
Hoặc dùng lệnh (PowerShell):
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Medium_Phone_API_36.1
```
Chờ emulator boot hoàn tất (~2-3 phút).

### Bước 5: Chạy ứng dụng Flutter
```bash
# Chạy trên Android Emulator
flutter run -d emulator-5554

# Chạy trên Chrome (web)
flutter run -d chrome
```

> **Lưu ý Windows Firewall:** Lần đầu chạy trên emulator, cần mở port 8888:
> ```powershell
> New-NetFirewallRule -DisplayName "Flutter Media Server 8888" -Direction Inbound -Protocol TCP -LocalPort 8888 -Action Allow
> ```

### Xử lý lỗi thường gặp

**1. Ảnh/Video không hiển thị trên emulator:**
- Kiểm tra `node image_server.js` đã chạy chưa
- Mở port 8888 trong Windows Firewall (xem lệnh ở trên)
- Emulator dùng `http://10.0.2.2:8888`, Chrome dùng `http://localhost:8888`

**2. Lỗi đăng nhập / đặt vé:**
- Kiểm tra `node api_server.js` đã chạy chưa (port 3000)

**3. Lỗi "Cleartext HTTP traffic not permitted":**
- Đã cấu hình sẵn `android:usesCleartextTraffic="true"` trong AndroidManifest.xml

**4. Lỗi cổng đã được sử dụng:**
```bash
# Tìm process dùng port 8888
netstat -ano | findstr :8888
# Kill process theo PID
taskkill /PID <pid> /F
```

### Cấu Trúc Thư Mục

```
lib/
├── main.dart                 # Entry point
├── models/
│   ├── movie.dart           # Model phim
│   └── user.dart            # Model người dùng
├── screens/
│   ├── home_screen.dart     # Màn hình trang chủ
│   ├── detail_screen.dart   # Màn hình chi tiết phim
│   ├── search_screen.dart   # Màn hình tìm kiếm
│   ├── favorite_screen.dart # Màn hình yêu thích
│   ├── profile_screen.dart  # Màn hình hồ sơ
│   ├── login_screen.dart    # Màn hình đăng nhập
│   └── register_screen.dart # Màn hình đăng ký
├── services/
│   ├── movie_service.dart   # Service quản lý phim
│   └── auth_service.dart    # Service xác thực
├── widgets/
│   ├── movie_image.dart     # Widget hiển thị ảnh phim
│   ├── movie_card.dart      # Widget card phim
│   └── video_player_widget.dart # Widget phát video trailer
├── utils/
│   └── constants.dart       # Hằng số, màu sắc, styles
└── assets/
    └── movies.json          # Dữ liệu phim
```

### Screenshots

| Trang Chủ | Chi Tiết Phim | Xem Trailer |
|-----------|---------------|-------------|
| Banner carousel, danh sách phim | Thông tin chi tiết, poster | Video player với controls |

### Ghi Chú Kỹ Thuật

- **Media Server:** App cần media server (Node.js) để phục vụ ảnh và video
- **HTTP Traffic:** Android yêu cầu cấu hình `usesCleartextTraffic` cho HTTP
- **Platform Detection:** App tự động detect platform để dùng đúng địa chỉ server
  - Android Emulator: `10.0.2.2:8888` 
  - Web/iOS: `localhost:8888`
- **Dữ liệu:** Phim được lưu trong `assets/movies.json`

### Tác Giả

**Nhóm 8** - Bài tập lớn môn Đa nền tảng

### License

MIT License
