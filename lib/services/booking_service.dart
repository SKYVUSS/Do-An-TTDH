import '../models/booking.dart';
import 'database_service.dart';

/// Service quản lý đặt vé xem phim
class BookingService {
  /// Tạo đặt vé mới
  static Future<void> createBooking(Booking booking) async {
    await DatabaseService.insertBooking(booking);
  }

  /// Lấy danh sách vé của người dùng
  static Future<List<Booking>> getUserBookings(String email) async {
    return DatabaseService.getBookingsByEmail(email);
  }

  /// Hủy vé theo id
  static Future<void> cancelBooking(String bookingId) async {
    await DatabaseService.deleteBooking(bookingId);
  }
}
