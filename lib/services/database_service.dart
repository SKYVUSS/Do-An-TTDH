import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../models/booking.dart';
import '../models/movie.dart';
import '../models/comment.dart';

/// Service gọi REST API kết nối MySQL
class DatabaseService {
  static String get _base {
    if (kIsWeb) return 'http://localhost:3000';
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  // ─── USERS ──────────────────────────────────────────────

  static Future<User?> getUserByEmail(String email) async {
    final res = await http.get(
      Uri.parse('$_base/api/user/${Uri.encodeComponent(email)}'),
    );
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw Exception('Lỗi server: ${res.statusCode}');
    return _jsonToUser(jsonDecode(res.body));
  }

  static Future<void> insertUser(User user) async {
    final res = await http.post(
      Uri.parse('$_base/api/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': user.email,
        'password': user.password,
        'name': user.name,
      }),
    );
    if (res.statusCode == 409) {
      throw Exception('Email đã được đăng ký.');
    }
    if (res.statusCode != 201) {
      throw Exception(jsonDecode(res.body)['error'] ?? 'Lỗi đăng ký');
    }
  }

  static Future<User?> loginUser(String email, String password) async {
    final res = await http.post(
      Uri.parse('$_base/api/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode == 401) {
      throw Exception('Email hoặc mật khẩu không đúng.');
    }
    if (res.statusCode != 200) {
      throw Exception(jsonDecode(res.body)['error'] ?? 'Lỗi đăng nhập');
    }
    return _jsonToUser(jsonDecode(res.body));
  }

  static Future<void> updateFavorites(String email, List<int> favorites) async {
    await http.put(
      Uri.parse('$_base/api/favorites'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'favorites': favorites}),
    );
  }

  // ─── BOOKINGS ───────────────────────────────────────────

  static Future<void> insertBooking(Booking booking) async {
    final res = await http.post(
      Uri.parse('$_base/api/bookings'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': booking.id,
        'movieId': booking.movieId,
        'movieTitle': booking.movieTitle,
        'cinema': booking.cinema,
        'date': booking.date,
        'time': booking.time,
        'seats': booking.seats,
        'totalPrice': booking.totalPrice,
        'userEmail': booking.userEmail,
        'bookedAt': booking.bookedAt.toIso8601String(),
      }),
    );
    if (res.statusCode != 201) {
      throw Exception(jsonDecode(res.body)['error'] ?? 'Lỗi đặt vé');
    }
  }

  static Future<List<Booking>> getBookingsByEmail(String email) async {
    final res = await http.get(
      Uri.parse('$_base/api/bookings/${Uri.encodeComponent(email)}'),
    );
    if (res.statusCode != 200) return [];
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => _jsonToBooking(e as Map<String, dynamic>)).toList();
  }

  static Future<void> deleteBooking(String id) async {
    await http.delete(Uri.parse('$_base/api/bookings/$id'));
  }

  /// Lấy ghế đã đặt cho 1 suất chiếu. Trả về map {seatId: 'pending'|'confirmed'}
  static Future<Map<String, String>> getBookedSeatsForSlot({
    required int movieId,
    required String cinema,
    required String date,
    required String time,
  }) async {
    final uri = Uri.parse('$_base/api/bookings/seats').replace(
      queryParameters: {
        'movieId': movieId.toString(),
        'cinema': cinema,
        'date': date,
        'time': time,
      },
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) return {};
    final Map<String, dynamic> raw = jsonDecode(res.body);
    return raw.map((k, v) => MapEntry(k, v.toString()));
  }

  // ─── ADMIN ──────────────────────────────────────

  static Future<Map<String, dynamic>> getAdminStats() async {
    final res = await http.get(Uri.parse('$_base/api/admin/stats'));
    if (res.statusCode != 200) return {};
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<List<User>> getAllUsers() async {
    final res = await http.get(Uri.parse('$_base/api/admin/users'));
    if (res.statusCode != 200) return [];
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => _jsonToUser(e as Map<String, dynamic>)).toList();
  }

  static Future<void> toggleUserActive(String email) async {
    await http.put(
      Uri.parse('$_base/api/admin/users/${Uri.encodeComponent(email)}/toggle'),
    );
  }

  static Future<List<Booking>> getAllBookings() async {
    final res = await http.get(Uri.parse('$_base/api/admin/bookings'));
    if (res.statusCode != 200) return [];
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => _jsonToBooking(e as Map<String, dynamic>)).toList();
  }

  static Future<void> confirmBooking(String id) async {
    await http.put(
      Uri.parse('$_base/api/admin/bookings/${Uri.encodeComponent(id)}/confirm'),
    );
  }

  // ─── MOVIES DB ──────────────────────────────────────────

  static Future<List<Movie>> getMoviesFromDB() async {
    final res = await http.get(Uri.parse('$_base/api/movies_db'));
    if (res.statusCode != 200) return [];
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => _jsonToMovieDB(e as Map<String, dynamic>)).toList();
  }

  static Future<int> addMovieToDB(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$_base/api/movies_db'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (res.statusCode != 201) {
      throw Exception(jsonDecode(res.body)['error'] ?? 'Lỗi thêm phim');
    }
    return (jsonDecode(res.body)['id'] as int?) ?? 0;
  }

  static Future<void> updateMovieInDB(int id, Map<String, dynamic> data) async {
    await http.put(
      Uri.parse('$_base/api/movies_db/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
  }

  static Future<void> deleteMovieFromDB(int id) async {
    await http.delete(Uri.parse('$_base/api/movies_db/$id'));
  }

  // ─── COMMENTS ───────────────────────────────────────────

  static Future<List<Comment>> getComments(int movieId) async {
    final res =
        await http.get(Uri.parse('$_base/api/comments?movieId=$movieId'));
    final list = jsonDecode(res.body) as List;
    return list
        .map((e) => Comment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Comment> addComment({
    required int movieId,
    required String userEmail,
    required String userName,
    required String content,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/api/comments'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'movieId': movieId,
        'userEmail': userEmail,
        'userName': userName,
        'content': content,
      }),
    );
    return Comment.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<void> deleteComment(int id) async {
    await http.delete(Uri.parse('$_base/api/comments/$id'));
  }

  // ─── HELPERS ────────────────────────────────────────────

  static Movie _jsonToMovieDB(Map<String, dynamic> j) {
    List<String> parseList(dynamic v) {
      if (v is List) return List<String>.from(v);
      if (v is String && v.isNotEmpty) {
        try {
          final decoded = jsonDecode(v);
          if (decoded is List) return List<String>.from(decoded);
        } catch (_) {}
        return v
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return [];
    }

    return Movie(
      id: j['id'] ?? 0,
      title: j['title'] ?? '',
      rating: j['rating'] ?? '0.0',
      year: j['year'] ?? '',
      genres: parseList(j['genres']),
      description: j['description'] ?? '',
      duration: j['duration'] ?? '',
      country: j['country'] ?? '',
      directors: [],
      actors: [],
      videoUrl: j['video_url'] ?? '',
      posterUrl: j['poster_url'] ?? '',
    );
  }

  static User _jsonToUser(Map<String, dynamic> j) {
    final favRaw = j['favorites'];
    List<int> favorites = [];
    if (favRaw is List) {
      favorites = favRaw.map((e) => (e as num).toInt()).toList();
    } else if (favRaw is String) {
      favorites =
          (jsonDecode(favRaw) as List).map((e) => (e as num).toInt()).toList();
    }
    return User(
      email: j['email'] ?? '',
      password: j['password'] ?? '',
      name: j['name'],
      favoriteMovies: favorites,
      role: j['role'] ?? 'customer',
      isActive: (j['is_active'] ?? 1) == 1,
    );
  }

  static Booking _jsonToBooking(Map<String, dynamic> j) {
    final seatsRaw = j['seats'];
    final seats = seatsRaw is List
        ? List<String>.from(seatsRaw)
        : List<String>.from(jsonDecode(seatsRaw as String));
    return Booking(
      id: j['id'] ?? '',
      movieId: (j['movie_id'] ?? 0) as int,
      movieTitle: j['movie_title'] ?? '',
      cinema: j['cinema'] ?? '',
      date: j['date'] ?? '',
      time: j['time'] ?? '',
      seats: seats,
      totalPrice: (j['total_price'] as num).toDouble(),
      userEmail: j['user_email'] ?? '',
      bookedAt:
          DateTime.parse(j['booked_at'] ?? DateTime.now().toIso8601String()),
      status: j['status'] ?? 'confirmed',
    );
  }
}
