/// Model bình luận phim
class Comment {
  final int id;
  final int movieId;
  final String userEmail;
  final String userName;
  final String content;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.movieId,
    required this.userEmail,
    required this.userName,
    required this.content,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> j) {
    return Comment(
      id: j['id'] ?? 0,
      movieId: j['movie_id'] ?? 0,
      userEmail: j['user_email'] ?? '',
      userName: j['user_name'] ?? j['user_email'] ?? '',
      content: j['content'] ?? '',
      createdAt: j['created_at'] != null
          ? DateTime.tryParse(j['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
