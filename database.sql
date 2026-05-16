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