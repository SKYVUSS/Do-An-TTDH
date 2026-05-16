class Showtime {
  final int id;
  final int movieId;
  final String movieTitle;
  final String cinema;
  final String roomName;
  final String showDate;
  final String showTime;
  final double price;

  const Showtime({
    required this.id,
    required this.movieId,
    required this.movieTitle,
    required this.cinema,
    required this.roomName,
    required this.showDate,
    required this.showTime,
    required this.price,
  });

  factory Showtime.fromJson(Map<String, dynamic> j) => Showtime(
        id: j['id'] ?? 0,
        movieId: j['movie_id'] ?? 0,
        movieTitle: j['movie_title'] ?? '',
        cinema: j['cinema'] ?? '',
        roomName: j['room_name'] ?? 'Room 1',
        showDate: j['show_date'] ?? '',
        showTime: j['show_time'] ?? '',
        price: (j['price'] ?? 75000).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'movieId': movieId,
        'movieTitle': movieTitle,
        'cinema': cinema,
        'roomName': roomName,
        'showDate': showDate,
        'showTime': showTime,
        'price': price,
      };
}
