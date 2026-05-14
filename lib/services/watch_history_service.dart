import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Một mục trong lịch sử xem phim
class WatchHistoryEntry {
  final int movieId;
  final String movieTitle;
  final String posterUrl;
  final DateTime watchedAt;

  WatchHistoryEntry({
    required this.movieId,
    required this.movieTitle,
    required this.posterUrl,
    required this.watchedAt,
  });

  factory WatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    return WatchHistoryEntry(
      movieId: json['movieId'],
      movieTitle: json['movieTitle'],
      posterUrl: json['posterUrl'],
      watchedAt: DateTime.parse(json['watchedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'movieId': movieId,
        'movieTitle': movieTitle,
        'posterUrl': posterUrl,
        'watchedAt': watchedAt.toIso8601String(),
      };
}

/// Service quản lý lịch sử xem phim (lưu local bằng SharedPreferences)
class WatchHistoryService {
  static String _key(String email) => 'watch_history_$email';

  /// Thêm phim vào lịch sử xem
  static Future<void> addHistory({
    required String userEmail,
    required int movieId,
    required String movieTitle,
    required String posterUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(userEmail);
    final raw = prefs.getString(key);
    List<WatchHistoryEntry> list = [];
    if (raw != null) {
      final decoded = jsonDecode(raw) as List;
      list = decoded.map((e) => WatchHistoryEntry.fromJson(e)).toList();
    }

    // Xóa bản ghi cũ của cùng phim nếu có
    list.removeWhere((e) => e.movieId == movieId);

    // Thêm vào đầu danh sách
    list.insert(
      0,
      WatchHistoryEntry(
        movieId: movieId,
        movieTitle: movieTitle,
        posterUrl: posterUrl,
        watchedAt: DateTime.now(),
      ),
    );

    // Giữ tối đa 50 mục
    if (list.length > 50) list = list.sublist(0, 50);

    await prefs.setString(
        key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  /// Lấy danh sách lịch sử xem
  static Future<List<WatchHistoryEntry>> getHistory(String userEmail) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(userEmail));
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List;
    return decoded.map((e) => WatchHistoryEntry.fromJson(e)).toList();
  }

  /// Xóa toàn bộ lịch sử xem
  static Future<void> clearHistory(String userEmail) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(userEmail));
  }
}
