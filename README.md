# Đồ Án TTĐH - Ứng Dụng Xem Phim

Ứng dụng xem phim được xây dựng bằng **Flutter/Dart**, cho phép người dùng duyệt, tìm kiếm, xem trailer phim và tìm rạp chiếu gần nhất trên bản đồ GIS.

---

## Tính Năng

- **Trang chủ** với banner carousel tự động cuộn
- **Danh sách phim** theo danh mục: Xu Hướng, Phổ Biến, Đề Xuất, Mới Phát Hành...
- **Tìm kiếm phim** theo tên
- **Xem chi tiết phim**: thông tin, thể loại, diễn viên, đạo diễn
- **Xem Trailer** video (hỗ trợ HTTP Range / 206 Partial Content)
- **Đăng ký / Đăng nhập** tài khoản
- **Danh sách yêu thích** - lưu phim yêu thích
- **Hồ sơ người dùng**
- **Bản đồ rạp chiếu (GIS)** - tìm rạp theo vị trí GPS, vùng đệm bán kính, chỉ đường OSRM

## Công Nghệ Sử Dụng

| Thành phần | Công nghệ |
|---|---|
| UI Framework | Flutter / Dart |
| Backend API | Node.js + Express |
| Cơ sở dữ liệu | MySQL 8+ (với SPATIAL INDEX) |
| Bản đồ | flutter_map + OpenStreetMap |
| Định tuyến | OSRM (Open Source Routing Machine) |
| Video | video_player + chewie (HTTP Range support) |
| Lưu cục bộ | shared_preferences |
| Cấu hình | dotenv (.env) |

---

## Yêu Cầu Hệ Thống

- **Flutter SDK** 3.10.6+ / **Dart SDK** 3.0.6+
- **Node.js** >= 14.0
- **MySQL** 8.0+ (hỗ trợ spatial)
- **Android Studio** với AVD: `Medium_Phone_API_36.1` (hoặc Chrome để chạy web)
- Hệ điều hành: **Windows** (đã kiểm thử)

---

## Cài Đặt & Chạy

### Bước 1 — Cài đặt dependencies

```bash
# Flutter packages
flutter pub get

# Node.js packages
npm install
```

### Bước 2 — Tạo file `.env`

Sao chép file mẫu và điền mật khẩu MySQL của bạn:

```bash
copy .env.example .env
```

Mở `.env` và chỉnh sửa:

```env
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=mật_khẩu_mysql_của_bạn
DB_NAME=movie_app
API_PORT=3000
MEDIA_PORT=8888
```

### Bước 3 — Khởi tạo cơ sở dữ liệu MySQL

Mở **MySQL Workbench** và chạy file `database.sql`:

```
File → Open SQL Script → chọn database.sql → Execute (⚡)
```

File này tạo database `movie_app`, bảng users, movies, cinemas (với POINT geometry) và dữ liệu mẫu.

### Bước 4 — Chạy ứng dụng

**Cách nhanh nhất:** Double-click file `start.bat`

Nó sẽ tự động:
1. Kiểm tra `.env` tồn tại
2. Cài `npm install` nếu chưa có `node_modules`
3. Mở cửa sổ **Media Server** (port 8888)
4. Mở cửa sổ **API Server** (port 3000)
5. Chạy `flutter run -d chrome`

---

**Hoặc chạy thủ công** (mở 3 terminal riêng):

**Terminal 1 — Media Server:**
```bash
node image_server.js
```
> Phục vụ ảnh và video tại `http://localhost:8888`

**Terminal 2 — API Server:**
```bash
node api_server.js
```
> REST API tại `http://localhost:3000`

**Terminal 3 — Flutter:**
```bash
# Chạy trên Chrome (web)
flutter run -d chrome

# Chạy trên Android Emulator
flutter run -d emulator-5554
```

> **Khởi động Android Emulator:**
> Mở Android Studio → Device Manager → nhấn **Play** bên cạnh `Medium_Phone_API_36.1`.
> Hoặc dùng lệnh PowerShell:
> ```powershell
> & "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Medium_Phone_API_36.1
> ```

---

## Xử Lý Lỗi Thường Gặp

**1. Ảnh/Video không hiển thị trên emulator:**
- Kiểm tra `node image_server.js` đã chạy chưa
- Mở port 8888 trong Windows Firewall:
  ```powershell
  New-NetFirewallRule -DisplayName "Flutter Media Server 8888" -Direction Inbound -Protocol TCP -LocalPort 8888 -Action Allow
  ```
- Emulator dùng `http://10.0.2.2:8888`, Chrome dùng `http://localhost:8888`

**2. Lỗi đăng nhập / API không phản hồi:**
- Kiểm tra `node api_server.js` đã chạy chưa (port 3000)
- Kiểm tra MySQL đang chạy và thông tin trong `.env` đúng

**3. Lỗi kết nối MySQL (`ER_ACCESS_DENIED` hoặc `ECONNREFUSED`):**
- Đảm bảo MySQL Service đang chạy
- Kiểm tra `DB_PASSWORD` trong `.env` khớp với mật khẩu MySQL

**4. Bản đồ rạp không hiển thị rạp nào:**
- Đảm bảo đã chạy `database.sql` để tạo bảng `cinemas`
- Kiểm tra API: truy cập `http://localhost:3000/api/cinemas/geojson` trong trình duyệt — phải trả về 11 rạp

**5. Lỗi `Cleartext HTTP traffic not permitted` (Android):**
- Đã cấu hình sẵn `android:usesCleartextTraffic="true"` trong `AndroidManifest.xml`

**6. Lỗi cổng đã được sử dụng:**
```bash
# Tìm process dùng port 8888 hoặc 3000
netstat -ano | findstr :8888
# Kill process theo PID
taskkill /PID <pid> /F
```

---

## API Endpoints

| Method | Endpoint | Mô tả |
|---|---|---|
| POST | `/api/login` | Đăng nhập |
| POST | `/api/register` | Đăng ký |
| GET | `/api/movies` | Danh sách phim |
| GET | `/api/cinemas/geojson` | Tất cả rạp (GeoJSON) |
| GET | `/api/cinemas/geojson/nearby?lat=&lng=&radius=` | Rạp trong bán kính (km) |

---

## Cấu Trúc Thư Mục

```
├── lib/
│   ├── main.dart
│   ├── models/          # movie.dart, user.dart, cinema.dart
│   ├── screens/         # home, detail, search, login, cinema_map...
│   ├── services/        # movie_service, auth_service
│   ├── widgets/         # movie_card, video_player_widget...
│   └── utils/           # constants.dart
├── assets/
│   └── movies.json      # Dữ liệu phim tĩnh
├── api_server.js        # REST API (port 3000)
├── image_server.js      # Media server (port 8888)
├── database.sql         # Schema + dữ liệu mẫu MySQL
├── start.bat            # Khởi động nhanh toàn bộ hệ thống
├── .env                 # Cấu hình cục bộ (KHÔNG commit)
└── .env.example         # Mẫu cấu hình
```

---

## Ghi Chú Kỹ Thuật

- **Platform Detection:** App tự động nhận diện môi trường để dùng đúng địa chỉ server
  - Android Emulator: `10.0.2.2:8888` / `10.0.2.2:3000`
  - Web (Chrome): `localhost:8888` / `localhost:3000`
- **Video playback:** Server hỗ trợ HTTP Range request (206 Partial Content) để Chrome phát video mượt
- **GIS:** Bảng `cinemas` dùng kiểu `POINT` và `SPATIAL INDEX` của MySQL 8, truy vấn bằng `ST_Distance_Sphere`

---

## Tác Giả

**Nhóm 8** - Đồ Án TTĐH

## License

MIT License
