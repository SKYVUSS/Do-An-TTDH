class MovieRequest {
  final int id;
  final String userEmail;
  final String userName;
  final String requestedMovieTitle;
  final String preferredCinema;
  final String note;
  final String status;
  final int? assignedMovieId;
  final String? assignedMovieTitle;
  final String? assignedCinema;
  final String? assignedRoomName;
  final String? assignedShowDate;
  final String? assignedShowTime;
  final int? assignedShowtimeId;
  final String? rejectedReason;
  final DateTime createdAt;

  const MovieRequest({
    required this.id,
    required this.userEmail,
    required this.userName,
    required this.requestedMovieTitle,
    required this.preferredCinema,
    required this.note,
    required this.status,
    this.assignedMovieId,
    this.assignedMovieTitle,
    this.assignedCinema,
    this.assignedRoomName,
    this.assignedShowDate,
    this.assignedShowTime,
    this.assignedShowtimeId,
    this.rejectedReason,
    required this.createdAt,
  });

  bool get isPending => status == 'pending';
  bool get isAssigned => status == 'assigned';
  bool get isRejected => status == 'rejected';

  factory MovieRequest.fromJson(Map<String, dynamic> j) {
    return MovieRequest(
      id: (j['id'] ?? 0) as int,
      userEmail: (j['user_email'] ?? '') as String,
      userName: (j['user_name'] ?? j['user_email'] ?? '') as String,
      requestedMovieTitle: (j['requested_movie_title'] ?? '') as String,
      preferredCinema: (j['preferred_cinema'] ?? '') as String,
      note: (j['note'] ?? '') as String,
      status: (j['status'] ?? 'pending') as String,
      assignedMovieId: j['assigned_movie_id'] as int?,
      assignedMovieTitle: j['assigned_movie_title'] as String?,
      assignedCinema: j['assigned_cinema'] as String?,
      assignedRoomName: j['assigned_room_name'] as String?,
      assignedShowDate: j['assigned_show_date'] as String?,
      assignedShowTime: j['assigned_show_time'] as String?,
      assignedShowtimeId: j['assigned_showtime_id'] as int?,
      rejectedReason: j['rejected_reason'] as String?,
      createdAt: DateTime.tryParse((j['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
