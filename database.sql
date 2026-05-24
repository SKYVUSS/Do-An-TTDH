ALTER TABLE users ADD COLUMN role VARCHAR(20) NOT NULL DEFAULT 'customer';
ALTER TABLE users ADD COLUMN is_active TINYINT(1) NOT NULL DEFAULT 1;

INSERT IGNORE INTO users (email, password, name, role)
VALUES ('admin@movieapp.com', 'admin123', 'Quản lý', 'admin');
SELECT * FROM users;
CREATE TABLE IF NOT EXISTS movies_db (
  id INT PRIMARY KEY AUTO_INCREMENT,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  year VARCHAR(10) DEFAULT '',
  rating VARCHAR(10) DEFAULT '0.0',
  duration VARCHAR(20) DEFAULT '',
  country VARCHAR(100) DEFAULT '',
  genres VARCHAR(500) DEFAULT '[]',
  poster_url VARCHAR(500) DEFAULT '',
  video_url VARCHAR(500) DEFAULT '',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) AUTO_INCREMENT = 10000;

CREATE TABLE IF NOT EXISTS showtimes (
  id INT PRIMARY KEY AUTO_INCREMENT,
  movie_id INT NOT NULL,
  movie_title VARCHAR(255) NOT NULL,
  cinema VARCHAR(255) NOT NULL,
  room_name VARCHAR(50) NOT NULL DEFAULT 'Room 1',
  show_date VARCHAR(20) NOT NULL,
  show_time VARCHAR(10) NOT NULL,
  price DECIMAL(10,2) NOT NULL DEFAULT 75000,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS movie_requests (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_email VARCHAR(255) NOT NULL,
  user_name VARCHAR(255) NOT NULL,
  requested_movie_title VARCHAR(255) NOT NULL,
  preferred_cinema VARCHAR(255) NOT NULL,
  note TEXT,
  status VARCHAR(20) NOT NULL DEFAULT 'pending',
  assigned_movie_id INT NULL,
  assigned_movie_title VARCHAR(255) NULL,
  assigned_cinema VARCHAR(255) NULL,
  assigned_room_name VARCHAR(50) NULL,
  assigned_show_date VARCHAR(20) NULL,
  assigned_show_time VARCHAR(10) NULL,
  assigned_showtime_id INT NULL,
  rejected_reason TEXT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);


ALTER TABLE bookings ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'pending';
SET SQL_SAFE_UPDATES = 0;
UPDATE bookings SET status = 'confirmed';
SET SQL_SAFE_UPDATES = 1;
CREATE TABLE IF NOT EXISTS movies_db (
  id INT PRIMARY KEY AUTO_INCREMENT,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  year VARCHAR(10) DEFAULT '',
  rating VARCHAR(10) DEFAULT '0.0',
  duration VARCHAR(20) DEFAULT '',
  country VARCHAR(100) DEFAULT '',
  genres VARCHAR(1000) DEFAULT '[]',
  poster_url VARCHAR(500) DEFAULT '',
  video_url VARCHAR(500) DEFAULT '',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) AUTO_INCREMENT = 10000;

-- ─── DỮ LIỆU KHÔNG GIAN: BẢNG RẠP CHIẾU PHIM (GIS) ────────────────────────
-- Sử dụng kiểu POINT (geometry) của MySQL để lưu tọa độ GPS chuẩn GIS
CREATE TABLE IF NOT EXISTS cinemas (
  id          INT PRIMARY KEY AUTO_INCREMENT,
  name        VARCHAR(255)  NOT NULL,
  address     VARCHAR(500)  NOT NULL,
  city        VARCHAR(100)  NOT NULL,
  district    VARCHAR(100)  NOT NULL,
  location    POINT         NOT NULL COMMENT 'Tọa độ GPS (kinh độ, vĩ độ) — kiểu dữ liệu không gian GIS',
  time_slots  JSON          NOT NULL,
  room_count  INT           NOT NULL DEFAULT 1,
  SPATIAL INDEX idx_location (location)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Xóa dữ liệu cũ nếu có (để chạy lại không bị lỗi)
DELETE FROM cinemas;

-- Nhập dữ liệu rạp với tọa độ GPS dạng POINT(kinh_do vi_do)
INSERT INTO cinemas (name, address, city, district, location, time_slots, room_count) VALUES
('CGV Aeon Tân Phú',         '30 Bờ Bao Tân Thắng, Sơn Kỳ, Tân Phú, TP.HCM',     'TP. Hồ Chí Minh', 'Tân Phú',      ST_GeomFromText('POINT(106.6283 10.7909)'), '["09:10","10:20","11:30","14:00","15:15","16:20","18:50","20:10","22:30"]', 7),
('CGV Lý Chính Thắng',       '3 Lý Chính Thắng, Võ Thị Sáu, Quận 3, TP.HCM',      'TP. Hồ Chí Minh', 'Quận 3',       ST_GeomFromText('POINT(106.6889 10.7826)'), '["09:10","11:30","13:50","16:10","18:30","20:50","22:35","23:10"]',        7),
('Beta Cinemas Giải Phóng',  '142 Giải Phóng, Phương Liệt, Thanh Xuân, TP.HCM',    'TP. Hồ Chí Minh', 'Tân Bình',     ST_GeomFromText('POINT(106.6650 10.7570)'), '["09:30","11:45","14:15","16:45","19:00","21:30"]',                        6),
('Galaxy Nguyễn Du',         '116 Nguyễn Du, Bến Thành, Quận 1, TP.HCM',           'TP. Hồ Chí Minh', 'Quận 1',       ST_GeomFromText('POINT(106.6980 10.7769)'), '["10:00","12:30","15:00","17:30","20:00","22:15"]',                        6),
('Lotte Cinema Gò Vấp',      '242 Nguyễn Văn Lượng, P.17, Gò Vấp, TP.HCM',        'TP. Hồ Chí Minh', 'Gò Vấp',       ST_GeomFromText('POINT(106.6730 10.8380)'), '["09:00","11:15","13:30","15:45","18:00","20:30","22:45"]',                7),
('CGV Vincom Bà Triệu',      '191 Bà Triệu, Lê Đại Hành, Hai Bà Trưng, Hà Nội',   'Hà Nội',          'Hai Bà Trưng', ST_GeomFromText('POINT(105.8479 21.0138)'), '["09:15","11:00","13:30","15:45","18:00","20:15","22:30"]',                7),
('CGV Aeon Mall Long Biên',  'Số 2 Cổ Linh, Long Biên, Hà Nội',                    'Hà Nội',          'Long Biên',    ST_GeomFromText('POINT(105.8930 21.0375)'), '["09:00","10:30","12:45","15:00","17:15","19:30","21:45"]',                7),
('Lotte Cinema Hà Nội',      '54 Liễu Giai, Ba Đình, Hà Nội',                      'Hà Nội',          'Ba Đình',      ST_GeomFromText('POINT(105.8175 21.0314)'), '["09:30","11:45","14:00","16:15","18:30","20:45","23:00"]',                6),
('BHD Star Phạm Ngọc Thạch', '275 Phạm Ngọc Thạch, Đống Đa, Hà Nội',              'Hà Nội',          'Đống Đa',      ST_GeomFromText('POINT(105.8430 21.0203)'), '["10:00","12:15","14:30","16:45","19:00","21:15"]',                        6),
('Galaxy Mipec Long Biên',   '02 Long Biên 1, Long Biên, Hà Nội',                  'Hà Nội',          'Long Biên',    ST_GeomFromText('POINT(105.8760 21.0420)'), '["09:45","12:00","14:15","16:30","18:45","21:00","22:30"]',                7),
('Mega GS Cinemas Trần Duy Hưng', '75 Trần Duy Hưng, Cầu Giấy, Hà Nội',           'Hà Nội',          'Cầu Giấy',     ST_GeomFromText('POINT(105.7990 21.0076)'), '["10:15","12:30","14:45","17:00","19:15","21:30"]',                        6);
