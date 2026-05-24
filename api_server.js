/**
 * REST API Server kết nối MySQL
 * Cổng: 3000
 * 
 * Cách dùng:
 *   npm install mysql2
 *   node api_server.js
 */

require('dotenv').config();
const http = require('http');
const mysql = require('mysql2/promise');

const PORT = process.env.API_PORT || 3000;

// ─── KẾT NỐI MYSQL ─────────────────────────────────────────
// Cấu hình trong file .env (xem .env.example)
const pool = mysql.createPool({
  host:     process.env.DB_HOST     || 'localhost',
  user:     process.env.DB_USER     || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME     || 'movie_app',
  waitForConnections: true,
  connectionLimit: 10,
  charset: 'utf8mb4',
});

// ─── HELPERS ───────────────────────────────────────────────
function setCORS(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
}

function sendJSON(res, status, data) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(data));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', chunk => (body += chunk));
    req.on('end', () => {
      try { resolve(body ? JSON.parse(body) : {}); }
      catch (e) { reject(e); }
    });
    req.on('error', reject);
  });
}

// ─── ROUTER ────────────────────────────────────────────────
async function handleRequest(req, res) {
  setCORS(res);
  if (req.method === 'OPTIONS') { res.writeHead(204); res.end(); return; }

  const url = req.url.split('?')[0];

  try {
    // POST /api/register
    if (req.method === 'POST' && url === '/api/register') {
      const { email, password, name } = await readBody(req);
      if (!email || !password) return sendJSON(res, 400, { error: 'Thiếu email hoặc mật khẩu' });

      const [rows] = await pool.query('SELECT email FROM users WHERE email = ?', [email]);
      if (rows.length > 0) return sendJSON(res, 409, { error: 'Email đã được đăng ký.' });

      await pool.query(
        'INSERT INTO users (email, password, name) VALUES (?, ?, ?)',
        [email, password, name || null]
      );
      return sendJSON(res, 201, { message: 'Đăng ký thành công' });
    }

    // POST /api/login
    if (req.method === 'POST' && url === '/api/login') {
      const { email, password } = await readBody(req);
      const [rows] = await pool.query(
        'SELECT email, name, favorites, role, is_active FROM users WHERE email = ? AND password = ?',
        [email, password]
      );
      if (rows.length === 0) return sendJSON(res, 401, { error: 'Email hoặc mật khẩu không đúng.' });

      const user = rows[0];
      if (!user.is_active) return sendJSON(res, 403, { error: 'Tài khoản đã bị khóa.' });
      user.favorites = typeof user.favorites === 'string'
        ? JSON.parse(user.favorites) : (user.favorites || []);
      return sendJSON(res, 200, user);
    }

    // GET /api/user/:email
    if (req.method === 'GET' && url.startsWith('/api/user/')) {
      const email = decodeURIComponent(url.replace('/api/user/', ''));
      const [rows] = await pool.query(
        'SELECT email, name, favorites, role, is_active FROM users WHERE email = ?',
        [email]
      );
      if (rows.length === 0) return sendJSON(res, 404, { error: 'Không tìm thấy user' });

      const user = rows[0];
      user.favorites = typeof user.favorites === 'string'
        ? JSON.parse(user.favorites) : (user.favorites || []);
      return sendJSON(res, 200, user);
    }

    // PUT /api/favorites
    if (req.method === 'PUT' && url === '/api/favorites') {
      const { email, favorites } = await readBody(req);
      await pool.query(
        'UPDATE users SET favorites = ? WHERE email = ?',
        [JSON.stringify(favorites), email]
      );
      return sendJSON(res, 200, { message: 'Cập nhật thành công' });
    }

    // GET /api/bookings/seats?movieId=X&cinema=Y&date=Z&time=W
    if (req.method === 'GET' && url === '/api/bookings/seats') {
      const parsedUrl = new URL(req.url, 'http://localhost');
      const movieId = parsedUrl.searchParams.get('movieId');
      const cinema = decodeURIComponent(parsedUrl.searchParams.get('cinema') || '');
      const date = parsedUrl.searchParams.get('date');
      const time = parsedUrl.searchParams.get('time');
      const [rows] = await pool.query(
        'SELECT seats, status FROM bookings WHERE movie_id=? AND cinema=? AND date=? AND time=?',
        [movieId, cinema, date, time]
      );
      const result = {};
      for (const row of rows) {
        const seats = typeof row.seats === 'string' ? JSON.parse(row.seats) : row.seats;
        for (const seat of seats) {
          result[seat] = row.status || 'confirmed';
        }
      }
      return sendJSON(res, 200, result);
    }

    // GET /api/bookings/:email
    if (req.method === 'GET' && url.startsWith('/api/bookings/')) {
      const email = decodeURIComponent(url.replace('/api/bookings/', ''));
      const [rows] = await pool.query(
        'SELECT * FROM bookings WHERE user_email = ? ORDER BY booked_at DESC',
        [email]
      );
      const bookings = rows.map(r => ({
        ...r,
        seats: typeof r.seats === 'string' ? JSON.parse(r.seats) : r.seats,
        total_price: parseFloat(r.total_price),
        booked_at: r.booked_at instanceof Date ? r.booked_at.toISOString() : r.booked_at,
      }));
      return sendJSON(res, 200, bookings);
    }

    // POST /api/bookings
    if (req.method === 'POST' && url === '/api/bookings') {
      const b = await readBody(req);
      await pool.query(
        `INSERT INTO bookings
          (id, movie_id, movie_title, cinema, date, time, seats, total_price, user_email, booked_at, status)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending')`,
        [
          b.id, b.movieId, b.movieTitle, b.cinema, b.date, b.time,
          JSON.stringify(b.seats), b.totalPrice, b.userEmail, b.bookedAt,
        ]
      );
      return sendJSON(res, 201, { message: 'Đặt vé thành công, chờ quản lý xác nhận' });
    }

    // DELETE /api/bookings/:id
    if (req.method === 'DELETE' && url.startsWith('/api/bookings/')) {
      const id = url.replace('/api/bookings/', '');
      await pool.query('DELETE FROM bookings WHERE id = ?', [id]);
      return sendJSON(res, 200, { message: 'Hủy vé thành công' });
    }

    // ─── ADMIN ENDPOINTS ───────────────────────────────────

    // GET /api/admin/stats
    if (req.method === 'GET' && url === '/api/admin/stats') {
      const [[{ totalUsers }]] = await pool.query(
        "SELECT COUNT(*) as totalUsers FROM users WHERE role = 'customer'"
      );
      const [[{ totalBookings }]] = await pool.query(
        'SELECT COUNT(*) as totalBookings FROM bookings'
      );
      const [[{ totalRevenue }]] = await pool.query(
        'SELECT COALESCE(SUM(total_price), 0) as totalRevenue FROM bookings'
      );
      const [recentBookings] = await pool.query(
        'SELECT b.id, b.movie_title, b.cinema, b.date, b.time, b.total_price, b.user_email, b.booked_at, u.name as user_name FROM bookings b LEFT JOIN users u ON b.user_email = u.email ORDER BY b.booked_at DESC LIMIT 5'
      );
      return sendJSON(res, 200, {
        totalUsers,
        totalBookings,
        totalRevenue: parseFloat(totalRevenue),
        recentBookings: recentBookings.map(r => ({
          ...r,
          total_price: parseFloat(r.total_price),
          booked_at: r.booked_at instanceof Date ? r.booked_at.toISOString() : r.booked_at,
        })),
      });
    }

    // GET /api/admin/users
    if (req.method === 'GET' && url === '/api/admin/users') {
      const [rows] = await pool.query(
        'SELECT email, name, role, is_active, created_at FROM users ORDER BY created_at DESC'
      );
      return sendJSON(res, 200, rows);
    }

    // PUT /api/admin/users/:email/toggle
    if (req.method === 'PUT' && /^\/api\/admin\/users\/.+\/toggle$/.test(url)) {
      const email = decodeURIComponent(url.replace('/api/admin/users/', '').replace('/toggle', ''));
      await pool.query('UPDATE users SET is_active = NOT is_active WHERE email = ? AND role != ?', [email, 'admin']);
      return sendJSON(res, 200, { message: 'Cập nhật thành công' });
    }

    // GET /api/admin/bookings
    if (req.method === 'GET' && url === '/api/admin/bookings') {
      const [rows] = await pool.query(
        'SELECT b.*, u.name as user_name FROM bookings b LEFT JOIN users u ON b.user_email = u.email ORDER BY b.booked_at DESC'
      );
      const bookings = rows.map(r => ({
        ...r,
        seats: typeof r.seats === 'string' ? JSON.parse(r.seats) : r.seats,
        total_price: parseFloat(r.total_price),
        booked_at: r.booked_at instanceof Date ? r.booked_at.toISOString() : r.booked_at,
        status: r.status || 'confirmed',
      }));
      return sendJSON(res, 200, bookings);
    }

    // PUT /api/admin/bookings/:id/confirm
    if (req.method === 'PUT' && /^\/api\/admin\/bookings\/.+\/confirm$/.test(url)) {
      const id = url.replace('/api/admin/bookings/', '').replace('/confirm', '');
      await pool.query("UPDATE bookings SET status = 'confirmed' WHERE id = ?", [id]);
      return sendJSON(res, 200, { message: 'Xác nhận đặt vé thành công' });
    }

    // ─── MOVIES DB ─────────────────────────────────────────

    // GET /api/movies_db
    if (req.method === 'GET' && url === '/api/movies_db') {
      const [rows] = await pool.query('SELECT * FROM movies_db ORDER BY created_at DESC');
      return sendJSON(res, 200, rows.map(r => ({
        ...r,
        genres: typeof r.genres === 'string' ? JSON.parse(r.genres) : (r.genres || []),
      })));
    }

    // POST /api/movies_db
    if (req.method === 'POST' && url === '/api/movies_db') {
      const m = await readBody(req);
      if (!m.title) return sendJSON(res, 400, { error: 'Thiếu tên phim' });
      const [result] = await pool.query(
        'INSERT INTO movies_db (title, description, year, rating, duration, country, genres, poster_url, video_url) VALUES (?,?,?,?,?,?,?,?,?)',
        [m.title, m.description||'', m.year||'', m.rating||'0.0', m.duration||'', m.country||'',
         JSON.stringify(m.genres||[]), m.poster_url||'', m.video_url||'']
      );
      return sendJSON(res, 201, { id: result.insertId, message: 'Thêm phim thành công' });
    }

    // PUT /api/movies_db/:id
    if (req.method === 'PUT' && /^\/api\/movies_db\/\d+$/.test(url)) {
      const id = parseInt(url.split('/').pop());
      const m = await readBody(req);
      await pool.query(
        'UPDATE movies_db SET title=?, description=?, year=?, rating=?, duration=?, country=?, genres=?, poster_url=?, video_url=? WHERE id=?',
        [m.title, m.description||'', m.year||'', m.rating||'0.0', m.duration||'', m.country||'',
         JSON.stringify(m.genres||[]), m.poster_url||'', m.video_url||'', id]
      );
      return sendJSON(res, 200, { message: 'Cập nhật thành công' });
    }

    // DELETE /api/movies_db/:id
    if (req.method === 'DELETE' && /^\/api\/movies_db\/\d+$/.test(url)) {
      const id = parseInt(url.split('/').pop());
      await pool.query('DELETE FROM movies_db WHERE id = ?', [id]);
      return sendJSON(res, 200, { message: 'Xóa phim thành công' });
    }

    // ─── SHOWTIMES ─────────────────────────────────────────

    // GET /api/showtimes
    if (req.method === 'GET' && url === '/api/showtimes') {
      const [rows] = await pool.query('SELECT * FROM showtimes ORDER BY show_date, show_time');
      return sendJSON(res, 200, rows.map(r => ({ ...r, price: parseFloat(r.price) })));
    }

    // GET /api/showtimes/movie/:id
    if (req.method === 'GET' && url.startsWith('/api/showtimes/movie/')) {
      const movieId = parseInt(url.split('/').pop());
      const [rows] = await pool.query(
        'SELECT * FROM showtimes WHERE movie_id = ? ORDER BY show_date, show_time', [movieId]
      );
      return sendJSON(res, 200, rows.map(r => ({ ...r, price: parseFloat(r.price) })));
    }

    // POST /api/showtimes
    if (req.method === 'POST' && url === '/api/showtimes') {
      const s = await readBody(req);
      const [result] = await pool.query(
        'INSERT INTO showtimes (movie_id, movie_title, cinema, room_name, show_date, show_time, price) VALUES (?,?,?,?,?,?,?)',
        [s.movieId, s.movieTitle, s.cinema, s.roomName || 'Room 1', s.showDate, s.showTime, s.price||75000]
      );
      return sendJSON(res, 201, { id: result.insertId, message: 'Thêm lịch chiếu thành công' });
    }

    // PUT /api/showtimes/:id
    if (req.method === 'PUT' && /^\/api\/showtimes\/\d+$/.test(url)) {
      const id = parseInt(url.split('/').pop());
      const s = await readBody(req);
      await pool.query(
        'UPDATE showtimes SET movie_id=?, movie_title=?, cinema=?, room_name=?, show_date=?, show_time=?, price=? WHERE id=?',
        [s.movieId, s.movieTitle, s.cinema, s.roomName || 'Room 1', s.showDate, s.showTime, s.price||75000, id]
      );
      return sendJSON(res, 200, { message: 'Cập nhật thành công' });
    }

    // DELETE /api/showtimes/:id
    if (req.method === 'DELETE' && /^\/api\/showtimes\/\d+$/.test(url)) {
      const id = parseInt(url.split('/').pop());
      await pool.query('DELETE FROM showtimes WHERE id = ?', [id]);
      return sendJSON(res, 200, { message: 'Xóa lịch chiếu thành công' });
    }

    // ─── MOVIE REQUESTS ───────────────────────────────────

    // GET /api/movie-requests?email=user@a.com
    if (req.method === 'GET' && url === '/api/movie-requests') {
      const parsedUrl = new URL(req.url, 'http://localhost');
      const email = parsedUrl.searchParams.get('email');
      if (!email) return sendJSON(res, 400, { error: 'Thiếu email' });
      const [rows] = await pool.query(
        'SELECT * FROM movie_requests WHERE user_email = ? ORDER BY created_at DESC',
        [email]
      );
      return sendJSON(res, 200, rows);
    }

    // POST /api/movie-requests
    if (req.method === 'POST' && url === '/api/movie-requests') {
      const b = await readBody(req);
      if (!b.userEmail || !b.requestedMovieTitle || !b.preferredCinema) {
        return sendJSON(res, 400, { error: 'Thiếu dữ liệu đề xuất' });
      }
      const [result] = await pool.query(
        `INSERT INTO movie_requests
          (user_email, user_name, requested_movie_title, preferred_cinema, note, status)
         VALUES (?, ?, ?, ?, ?, 'pending')`,
        [
          b.userEmail,
          b.userName || b.userEmail,
          b.requestedMovieTitle,
          b.preferredCinema,
          b.note || '',
        ]
      );
      return sendJSON(res, 201, { id: result.insertId, message: 'Đã gửi đề xuất' });
    }

    // GET /api/admin/movie-requests?status=pending
    if (req.method === 'GET' && url === '/api/admin/movie-requests') {
      const parsedUrl = new URL(req.url, 'http://localhost');
      const status = parsedUrl.searchParams.get('status');
      let rows;
      if (status) {
        [rows] = await pool.query(
          'SELECT * FROM movie_requests WHERE status = ? ORDER BY created_at DESC',
          [status]
        );
      } else {
        [rows] = await pool.query(
          'SELECT * FROM movie_requests ORDER BY created_at DESC'
        );
      }
      return sendJSON(res, 200, rows);
    }

    // PUT /api/admin/movie-requests/:id/assign
    if (req.method === 'PUT' && /^\/api\/admin\/movie-requests\/\d+\/assign$/.test(url)) {
      const requestId = parseInt(url.split('/')[4]);
      const b = await readBody(req);

      if (!b.movieId || !b.movieTitle || !b.cinema || !b.roomName || !b.showDate || !b.showTime) {
        return sendJSON(res, 400, { error: 'Thiếu dữ liệu gắn lịch chiếu' });
      }

      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();

        const [reqRows] = await conn.query('SELECT * FROM movie_requests WHERE id = ? FOR UPDATE', [requestId]);
        if (!reqRows.length) {
          await conn.rollback();
          return sendJSON(res, 404, { error: 'Không tìm thấy đề xuất' });
        }
        
        const existingReq = reqRows[0];
        let showtimeId = null;

        if (existingReq.status === 'assigned' && existingReq.assigned_showtime_id) {
            // Update existing showtime
            showtimeId = existingReq.assigned_showtime_id;
            await conn.query(
                `UPDATE showtimes
                    SET movie_id = ?, movie_title = ?, cinema = ?, room_name = ?, show_date = ?, show_time = ?, price = ?
                 WHERE id = ?`,
                [b.movieId, b.movieTitle, b.cinema, b.roomName, b.showDate, b.showTime, b.price || 75000, showtimeId]
            );
        } else {
            // Insert new showtime
            const [showtimeResult] = await conn.query(
              `INSERT INTO showtimes
                (movie_id, movie_title, cinema, room_name, show_date, show_time, price)
               VALUES (?, ?, ?, ?, ?, ?, ?)`,
              [b.movieId, b.movieTitle, b.cinema, b.roomName, b.showDate, b.showTime, b.price || 75000]
            );
            showtimeId = showtimeResult.insertId;
        }

        await conn.query(
          `UPDATE movie_requests
              SET status = 'assigned',
                  assigned_movie_id = ?,
                  assigned_movie_title = ?,
                  assigned_cinema = ?,
                  assigned_room_name = ?,
                  assigned_show_date = ?,
                  assigned_show_time = ?,
                  assigned_showtime_id = ?,
                  rejected_reason = NULL,
                  updated_at = CURRENT_TIMESTAMP
            WHERE id = ?`,
          [
            b.movieId,
            b.movieTitle,
            b.cinema,
            b.roomName,
            b.showDate,
            b.showTime,
            showtimeId,
            requestId,
          ]
        );

        await conn.commit();
        return sendJSON(res, 200, {
          message: 'Đã duyệt đề xuất và gắn lịch chiếu',
          showtimeId: showtimeId,
        });
      } catch (e) {
        await conn.rollback();
        throw e;
      } finally {
        conn.release();
      }
    }

    // PUT /api/admin/movie-requests/:id/reject
    if (req.method === 'PUT' && /^\/api\/admin\/movie-requests\/\d+\/reject$/.test(url)) {
      const requestId = parseInt(url.split('/')[4]);
      const b = await readBody(req);
      await pool.query(
        `UPDATE movie_requests
            SET status = 'rejected',
                rejected_reason = ?,
                updated_at = CURRENT_TIMESTAMP
          WHERE id = ?`,
        [b.reason || '', requestId]
      );
      return sendJSON(res, 200, { message: 'Đã từ chối đề xuất' });
    }

    // ─── COMMENTS ──────────────────────────────────────────

    // GET /api/comments?movieId=X
    if (req.method === 'GET' && url.startsWith('/api/comments')) {
      const movieId = new URL('http://x' + url).searchParams.get('movieId');
      if (!movieId) return sendJSON(res, 400, { error: 'Thiếu movieId' });
      const [rows] = await pool.query(
        'SELECT * FROM comments WHERE movie_id = ? ORDER BY created_at DESC',
        [parseInt(movieId)]
      );
      return sendJSON(res, 200, rows);
    }

    // POST /api/comments
    if (req.method === 'POST' && url === '/api/comments') {
      const b = await readBody(req);
      if (!b.movieId || !b.content || !b.userEmail) return sendJSON(res, 400, { error: 'Thiếu dữ liệu' });
      const [result] = await pool.query(
        'INSERT INTO comments (movie_id, user_email, user_name, content) VALUES (?,?,?,?)',
        [b.movieId, b.userEmail, b.userName || b.userEmail, b.content]
      );
      const [rows] = await pool.query('SELECT * FROM comments WHERE id = ?', [result.insertId]);
      return sendJSON(res, 201, rows[0]);
    }

    // DELETE /api/comments/:id
    if (req.method === 'DELETE' && /^\/api\/comments\/\d+$/.test(url)) {
      const id = parseInt(url.split('/').pop());
      await pool.query('DELETE FROM comments WHERE id = ?', [id]);
      return sendJSON(res, 200, { message: 'Đã xóa bình luận' });
    }

    // ─── DỮ LIỆU KHÔNG GIAN (GIS) ─────────────────────────

    // GET /api/cinemas/geojson — Trả về toàn bộ rạp dạng GeoJSON FeatureCollection
    if (req.method === 'GET' && url === '/api/cinemas/geojson') {
      const [rows] = await pool.query(
        `SELECT id, name, address, city, district,
                ST_X(location) AS lng, ST_Y(location) AS lat,
                time_slots, room_count
         FROM cinemas ORDER BY city, name`
      );
      const geojson = {
        type: 'FeatureCollection',
        features: rows.map(r => ({
          type: 'Feature',
          geometry: {
            type: 'Point',
            coordinates: [r.lng, r.lat],
          },
          properties: {
            id:         r.id,
            name:       r.name,
            address:    r.address,
            city:       r.city,
            district:   r.district,
            time_slots: typeof r.time_slots === 'string' ? JSON.parse(r.time_slots) : r.time_slots,
            room_count: r.room_count,
          },
        })),
      };
      res.writeHead(200, { 'Content-Type': 'application/geo+json; charset=utf-8' });
      return res.end(JSON.stringify(geojson));
    }

    // GET /api/cinemas/geojson/nearby?lat=X&lng=Y&radius=R
    // Truy vấn không gian: tìm rạp trong bán kính R km từ điểm (lat, lng)
    if (req.method === 'GET' && url.startsWith('/api/cinemas/geojson/nearby')) {
      const p = new URL(req.url, 'http://localhost');
      const lat    = parseFloat(p.searchParams.get('lat'));
      const lng    = parseFloat(p.searchParams.get('lng'));
      const radius = parseFloat(p.searchParams.get('radius') || '5'); // km
      if (isNaN(lat) || isNaN(lng)) return sendJSON(res, 400, { error: 'Thiếu lat/lng' });

      const [rows] = await pool.query(
        `SELECT id, name, address, city, district,
                ST_X(location) AS lng, ST_Y(location) AS lat,
                time_slots, room_count,
                ROUND(ST_Distance_Sphere(location, ST_GeomFromText(?)) / 1000, 2) AS distance_km
         FROM cinemas
         WHERE ST_Distance_Sphere(location, ST_GeomFromText(?)) <= ?
         ORDER BY distance_km`,
        [`POINT(${lng} ${lat})`, `POINT(${lng} ${lat})`, radius * 1000]
      );
      const geojson = {
        type: 'FeatureCollection',
        query: { lat, lng, radius_km: radius },
        features: rows.map(r => ({
          type: 'Feature',
          geometry: { type: 'Point', coordinates: [r.lng, r.lat] },
          properties: {
            id:          r.id,
            name:        r.name,
            address:     r.address,
            city:        r.city,
            district:    r.district,
            time_slots:  typeof r.time_slots === 'string' ? JSON.parse(r.time_slots) : r.time_slots,
            room_count:  r.room_count,
            distance_km: r.distance_km,
          },
        })),
      };
      res.writeHead(200, { 'Content-Type': 'application/geo+json; charset=utf-8' });
      return res.end(JSON.stringify(geojson));
    }

    sendJSON(res, 404, { error: 'Endpoint không tồn tại' });
  } catch (err) {
    console.error(err);
    sendJSON(res, 500, { error: 'Lỗi server: ' + err.message });
  }
}

// ─── KHỞI ĐỘNG ─────────────────────────────────────────────
async function initDB() {
  await pool.query(`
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
    )
  `);
  try {
    await pool.query(
      "ALTER TABLE showtimes ADD COLUMN room_name VARCHAR(50) NOT NULL DEFAULT 'Room 1'"
    );
  } catch (_) {
    // Ignore when column already exists.
  }

  await pool.query(`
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
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS comments (
      id INT AUTO_INCREMENT PRIMARY KEY,
      movie_id INT NOT NULL,
      user_email VARCHAR(255) NOT NULL,
      user_name VARCHAR(255) NOT NULL,
      content TEXT NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);
  console.log('DB: bảng comments sẵn sàng');
}
initDB().catch(console.error);

const server = http.createServer(handleRequest);
server.listen(PORT, () => {
  console.log(`API Server đang chạy tại http://localhost:${PORT}`);
  console.log('Endpoints:');
  console.log('  POST   /api/register');
  console.log('  POST   /api/login');
  console.log('  GET    /api/user/:email');
  console.log('  PUT    /api/favorites');
  console.log('  GET    /api/bookings/:email');
  console.log('  POST   /api/bookings');
  console.log('  DELETE /api/bookings/:id');
  console.log('  GET    /api/admin/stats');
  console.log('  GET    /api/admin/users');
  console.log('  PUT    /api/admin/users/:email/toggle');
  console.log('  GET    /api/admin/bookings');
});
