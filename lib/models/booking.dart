/// Model chứa thông tin đặt vé xem phim
class Booking {
  final String id;
  final int movieId;
  final String movieTitle;
  final String cinema;
  final String date;
  final String time;
  final List<String> seats;
  final double totalPrice;
  final String userEmail;
  final DateTime bookedAt;
  final String status; // 'pending' | 'confirmed'

  Booking({
    required this.id,
    required this.movieId,
    required this.movieTitle,
    required this.cinema,
    required this.date,
    required this.time,
    required this.seats,
    required this.totalPrice,
    required this.userEmail,
    required this.bookedAt,
    this.status = 'pending',
  });

  bool get isPending => status == 'pending';
  bool get isConfirmed => status == 'confirmed';

  /// Tạo Booking từ JSON
  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] ?? '',
      movieId: json['movieId'] ?? 0,
      movieTitle: json['movieTitle'] ?? '',
      cinema: json['cinema'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      seats: List<String>.from(json['seats'] ?? []),
      totalPrice: (json['totalPrice'] ?? 0).toDouble(),
      userEmail: json['userEmail'] ?? '',
      bookedAt:
          DateTime.parse(json['bookedAt'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? 'pending',
    );
  }

  /// Chuyển Booking thành JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'movieId': movieId,
        'movieTitle': movieTitle,
        'cinema': cinema,
        'date': date,
        'time': time,
        'seats': seats,
        'totalPrice': totalPrice,
        'userEmail': userEmail,
        'bookedAt': bookedAt.toIso8601String(),
      };
}
