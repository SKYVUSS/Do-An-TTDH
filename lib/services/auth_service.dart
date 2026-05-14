import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'database_service.dart';

/// Service xác thực người dùng
class AuthService {
  static const String _loggedInUserKey = 'logged_in_user';

  /// Đăng ký tài khoản mới
  static Future<void> register(String email, String password,
      {String? name}) async {
    final existing = await DatabaseService.getUserByEmail(email);
    if (existing != null) {
      throw Exception('Email đã được đăng ký.');
    }

    final newUser = User(
      email: email,
      password: password,
      name: name,
      favoriteMovies: [],
    );

    await DatabaseService.insertUser(newUser);

    // Tự động đăng nhập sau khi đăng ký
    await login(email, password);
  }

  /// Đăng nhập
  static Future<User> login(String email, String password) async {
    final user = await DatabaseService.loginUser(email, password);
    if (user == null) throw Exception('Email hoặc mật khẩu không đúng.');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_loggedInUserKey, jsonEncode(user.toJson()));

    return user;
  }

  /// Lấy thông tin người dùng hiện tại
  static Future<User?> getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userJson = prefs.getString(_loggedInUserKey);
      if (userJson == null) return null;
      final Map<String, dynamic> decoded = jsonDecode(userJson);
      // Lấy user mới nhất từ DB (cập nhật favorites, ...)
      // Nếu DB không kết nối được (ví dụ Android emulator), dùng cache
      try {
        final dbUser =
            await DatabaseService.getUserByEmail(decoded['email'] ?? '');
        if (dbUser != null) return dbUser;
      } catch (_) {}
      return User.fromJson(decoded);
    } catch (e) {
      return null;
    }
  }

  /// Đăng xuất
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_loggedInUserKey);
  }

  /// Thêm phim vào danh sách yêu thích
  static Future<void> addFavorite(int movieId) async {
    final user = await getCurrentUser();
    if (user == null) throw Exception('Chưa đăng nhập');

    if (!user.favoriteMovies.contains(movieId)) {
      final updated = [...user.favoriteMovies, movieId];
      await DatabaseService.updateFavorites(user.email, updated);

      // Cập nhật session
      final prefs = await SharedPreferences.getInstance();
      final updatedUser = User(
        email: user.email,
        password: user.password,
        name: user.name,
        favoriteMovies: updated,
      );
      await prefs.setString(_loggedInUserKey, jsonEncode(updatedUser.toJson()));
    }
  }

  /// Xóa phim khỏi danh sách yêu thích
  static Future<void> removeFavorite(int movieId) async {
    final user = await getCurrentUser();
    if (user == null) throw Exception('Chưa đăng nhập');

    final updated = user.favoriteMovies.where((id) => id != movieId).toList();
    await DatabaseService.updateFavorites(user.email, updated);

    // Cập nhật session
    final prefs = await SharedPreferences.getInstance();
    final updatedUser = User(
      email: user.email,
      password: user.password,
      name: user.name,
      favoriteMovies: updated,
    );
    await prefs.setString(_loggedInUserKey, jsonEncode(updatedUser.toJson()));
  }
}
