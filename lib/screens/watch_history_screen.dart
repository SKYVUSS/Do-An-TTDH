import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/watch_history_service.dart';
import '../services/movie_service.dart';
import '../utils/constants.dart';
import '../widgets/movie_image.dart';

class WatchHistoryScreen extends StatefulWidget {
  const WatchHistoryScreen({Key? key}) : super(key: key);

  @override
  State<WatchHistoryScreen> createState() => _WatchHistoryScreenState();
}

class _WatchHistoryScreenState extends State<WatchHistoryScreen> {
  List<WatchHistoryEntry> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final user = await AuthService.getCurrentUser();
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    final list = await WatchHistoryService.getHistory(user.email);
    setState(() {
      _history = list;
      _loading = false;
    });
  }

  Future<void> _clearHistory() async {
    final user = await AuthService.getCurrentUser();
    if (user == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xóa lịch sử', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Bạn có chắc muốn xóa toàn bộ lịch sử xem?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await WatchHistoryService.clearHistory(user.email);
      setState(() => _history = []);
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xem';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Lịch sử xem',
          style: TextStyle(
            color: AppColors.secondary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Xóa lịch sử',
              onPressed: _clearHistory,
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.secondary))
          : _history.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.history,
                          size: 64, color: AppColors.textSecondary),
                      SizedBox(height: 16),
                      Text(
                        'Chưa có lịch sử xem',
                        style: AppTextStyles.heading2,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Xem một bộ phim để bắt đầu',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    final entry = _history[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 70,
                          height: 50,
                          child: MovieImage(
                            posterUrl: entry.posterUrl,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      title: Text(
                        entry.movieTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        _formatTime(entry.watchedAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.play_circle_outline,
                        color: AppColors.secondary,
                      ),
                      onTap: () async {
                        // Tìm movie đầy đủ và navigate sang detail
                        final movies = await MovieService.getMovies();
                        final movie = movies.firstWhere(
                          (m) => m.id == entry.movieId,
                          orElse: () => movies.first,
                        );
                        if (mounted) {
                          Navigator.pushNamed(context, '/detail',
                              arguments: movie);
                        }
                      },
                    );
                  },
                ),
    );
  }
}
