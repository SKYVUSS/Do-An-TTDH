import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/booking.dart';

/// Service quản lý đặt vé xem phim
class BookingService {
  static const String _bookingsKey = 'all_bookings';

  /// Tạo đặt vé mới
  static Future<void> createBooking(Booking booking) async {
    final prefs = await SharedPreferences.getInstance();
    final String? json = prefs.getString(_bookingsKey);
    List<Booking> bookings = [];
    if (json != null) {
      final List<dynamic> decoded = jsonDecode(json);
      bookings = decoded.map((b) => Booking.fromJson(b)).toList();
    }
    bookings.add(booking);
    await prefs.setString(
      _bookingsKey,
      jsonEncode(bookings.map((b) => b.toJson()).toList()),
    );
  }

  /// Lấy danh sách vé của người dùng
  static Future<List<Booking>> getUserBookings(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final String? json = prefs.getString(_bookingsKey);
    if (json == null) return [];
    final List<dynamic> decoded = jsonDecode(json);
    return decoded
        .map((b) => Booking.fromJson(b))
        .where((b) => b.userEmail == email)
        .toList();
  }

  /// Hủy vé theo id
  static Future<void> cancelBooking(String bookingId) async {
    final prefs = await SharedPreferences.getInstance();
    final String? json = prefs.getString(_bookingsKey);
    if (json == null) return;
    final List<dynamic> decoded = jsonDecode(json);
    final List<Booking> bookings =
        decoded.map((b) => Booking.fromJson(b)).toList();
    bookings.removeWhere((b) => b.id == bookingId);
    await prefs.setString(
      _bookingsKey,
      jsonEncode(bookings.map((b) => b.toJson()).toList()),
    );
  }
}
