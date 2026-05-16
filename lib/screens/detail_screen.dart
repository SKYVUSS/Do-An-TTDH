import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../models/comment.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/watch_history_service.dart';
import '../utils/constants.dart';
import '../widgets/movie_image.dart';
import '../widgets/video_player_widget.dart';
import 'booking_screen.dart';
import 'movie_request_screen.dart';

/// Màn hình chi tiết phim
class DetailScreen extends StatefulWidget {
  final Movie movie;

  const DetailScreen({
    Key? key,
    required this.movie,
  }) : super(key: key);

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
  }

  Future<void> _checkIfFavorite() async {
    final user = await AuthService.getCurrentUser();
    if (user != null) {
      setState(() {
        _isFavorite = user.favoriteMovies.contains(widget.movie.id);
      });
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      if (_isFavorite) {
        await AuthService.removeFavorite(widget.movie.id);
      } else {
        await AuthService.addFavorite(widget.movie.id);
      }
      setState(() {
        _isFavorite = !_isFavorite;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFavorite
                ? 'Thêm vào danh sách yêu thích'
                : 'Xóa khỏi danh sách yêu thích',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đăng nhập để lưu phim yêu thích'),
        ),
      );
    }
  }

  void _playTrailer() async {
    // Ghi lịch sử xem nếu đã đăng nhập
    final user = await AuthService.getCurrentUser();
    if (user != null) {
      await WatchHistoryService.addHistory(
        userEmail: user.email,
        movieId: widget.movie.id,
        movieTitle: widget.movie.title,
        posterUrl: widget.movie.posterUrl,
      );
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerWidget(
          videoUrl: widget.movie.videoUrl,
          title: widget.movie.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text(widget.movie.title),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: AppColors.secondary,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh poster và nút phát trailer
            Stack(
              children: [
                SizedBox(
                  height: 300,
                  width: double.infinity,
                  child: MovieImage(
                    posterUrl: widget.movie.posterUrl,
                    fit: BoxFit.cover,
                  ),
                ),
                // Lớp phủ gradient
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                ),
                // Nút phát
                Positioned.fill(
                  child: Center(
                    child: GestureDetector(
                      onTap: _playTrailer,
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                ),
                // Nhãn Xem Trailer
                Positioned(
                  bottom: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Xem Trailer',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tên phim
                  Text(
                    widget.movie.title,
                    style: AppTextStyles.heading1,
                  ),
                  const SizedBox(height: 8),
                  // Điểm đánh giá & Năm
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          widget.movie.rating,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        widget.movie.year,
                        style: AppTextStyles.bodyLarge,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        widget.movie.duration,
                        style: AppTextStyles.bodyLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Thể loại
                  Text(
                    'Thể loại',
                    style: AppTextStyles.heading3,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: widget.movie.genres
                        .map(
                          (genre) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.accentColor,
                              ),
                            ),
                            child: Text(
                              genre,
                              style: const TextStyle(
                                color: AppColors.accentColor,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  // Mô tả
                  Text(
                    'Mô tả',
                    style: AppTextStyles.heading3,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.movie.description,
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  // Quốc gia
                  Text(
                    'Quốc gia: ${widget.movie.country}',
                    style: AppTextStyles.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  // Đạo diễn
                  if (widget.movie.directors.isNotEmpty) ...[
                    Text(
                      'Đạo diễn: ${widget.movie.directors.join(', ')}',
                      style: AppTextStyles.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                  ],
                  // Diễn viên
                  if (widget.movie.actors.isNotEmpty) ...[
                    Text(
                      'Diễn viên',
                      style: AppTextStyles.heading3,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.movie.actors.join(', '),
                      style: AppTextStyles.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 24),
                  // Nút xem phim
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                      ),
                      onPressed: _playTrailer,
                      icon: const Icon(Icons.play_circle_fill,
                          color: Colors.white),
                      label: const Text(
                        'Xem Trailer',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Nút đặt vé
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.secondary),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                BookingScreen(movie: widget.movie),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.confirmation_number_outlined,
                        color: AppColors.secondary,
                      ),
                      label: const Text(
                        'Đặt vé',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B1B1B),
                        side: const BorderSide(color: AppColors.accentColor),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MovieRequestScreen(
                              initialMovieTitle: widget.movie.title,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.campaign_outlined,
                        color: AppColors.accentColor,
                      ),
                      label: const Text(
                        'Đề xuất phim cho rạp',
                        style: TextStyle(
                          color: AppColors.accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // ─ BÌNH LUẬN ───────────────────────────
                  _CommentSection(movieId: widget.movie.id),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── COMMENT SECTION ──────────────────────────────────────

class _CommentSection extends StatefulWidget {
  final int movieId;
  const _CommentSection({required this.movieId});

  @override
  State<_CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<_CommentSection> {
  List<Comment> _comments = [];
  bool _loading = true;
  String? _userEmail;
  String? _userName;
  final _ctrl = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    try {
      final userFuture = AuthService.getCurrentUser();
      final commentsFuture = DatabaseService.getComments(widget.movieId);
      final user = await userFuture;
      List<Comment> comments = [];
      try {
        comments = await commentsFuture;
      } catch (_) {}
      if (mounted) {
        setState(() {
          _userEmail = user?.email;
          _userName = user?.name;
          _comments = comments;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _userEmail == null) return;
    setState(() => _sending = true);
    try {
      final comment = await DatabaseService.addComment(
        movieId: widget.movieId,
        userEmail: _userEmail!,
        userName: _userName ?? _userEmail!,
        content: text,
      );
      _ctrl.clear();
      setState(() {
        _comments.insert(0, comment);
        _sending = false;
      });
    } catch (_) {
      setState(() => _sending = false);
    }
  }

  Future<void> _delete(Comment c) async {
    await DatabaseService.deleteComment(c.id);
    setState(() => _comments.removeWhere((x) => x.id == c.id));
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bình luận', style: AppTextStyles.heading3),
        const SizedBox(height: 12),
        // Ô nhập bình luận
        if (_userEmail != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Viết bình luận...',
                    hintStyle: const TextStyle(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style:
                    IconButton.styleFrom(backgroundColor: AppColors.secondary),
                onPressed: _sending ? null : _submit,
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Đăng nhập để viết bình luận',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          const SizedBox(height: 16),
        ],
        // Danh sách bình luận
        if (_loading)
          const Center(
              child: CircularProgressIndicator(color: AppColors.secondary))
        else if (_comments.isEmpty)
          const Text('Chưa có bình luận nào.',
              style: TextStyle(color: AppColors.textSecondary))
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _comments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final c = _comments[i];
              final isOwn = c.userEmail == _userEmail;
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_circle,
                            color: AppColors.textSecondary, size: 20),
                        const SizedBox(width: 6),
                        Text(c.userName,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13)),
                        const Spacer(),
                        Text(_timeAgo(c.createdAt),
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 11)),
                        if (isOwn) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => _delete(c),
                            child: const Icon(Icons.close,
                                size: 16, color: AppColors.textSecondary),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(c.content,
                        style: const TextStyle(
                            color: AppColors.textPrimary, fontSize: 14)),
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}
