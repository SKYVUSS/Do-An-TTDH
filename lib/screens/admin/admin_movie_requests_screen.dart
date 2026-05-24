import 'package:flutter/material.dart';

import '../../models/cinema.dart';
import '../../models/movie.dart';
import '../../models/movie_request.dart';
import '../../services/database_service.dart';
import '../../services/movie_service.dart';
import '../../utils/constants.dart';

class AdminMovieRequestsScreen extends StatefulWidget {
  const AdminMovieRequestsScreen({Key? key}) : super(key: key);

  @override
  State<AdminMovieRequestsScreen> createState() =>
      _AdminMovieRequestsScreenState();
}

class _AdminMovieRequestsScreenState extends State<AdminMovieRequestsScreen> {
  bool _loading = true;
  String _statusFilter = 'pending';
  List<MovieRequest> _requests = [];
  List<Movie> _movies = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        MovieService.getMovies(),
        DatabaseService.getMoviesFromDB(),
        DatabaseService.getAdminMovieRequests(
            status: _statusFilter == 'all' ? null : _statusFilter),
      ]);

      final merged = [
        ...results[0] as List<Movie>,
        ...results[1] as List<Movie>
      ];
      final byId = <int, Movie>{};
      for (final m in merged) {
        byId[m.id] = m;
      }

      if (!mounted) return;
      setState(() {
        _movies = byId.values.toList()
          ..sort((a, b) => a.title.compareTo(b.title));
        _requests = results[2] as List<MovieRequest>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<String> _roomsForCinema(String cinemaName) {
    final matched = cinemas.where((c) => c.name == cinemaName);
    final roomCount = matched.isEmpty ? 6 : matched.first.roomCount;
    return List.generate(roomCount, (i) => 'Room ${i + 1}');
  }

  Future<void> _assign(MovieRequest req) async {
    if (_movies.isEmpty) return;

    final formKey = GlobalKey<FormState>();
    int movieId = req.assignedMovieId ?? _movies.first.id;
    String cinema = req.assignedCinema ??
        (req.preferredCinema.isNotEmpty
            ? req.preferredCinema
            : cinemas.first.name);
    String roomName = req.assignedRoomName ?? 'Room 1';
    final dateCtrl =
        TextEditingController(text: req.assignedShowDate ?? _today());
    final timeCtrl =
        TextEditingController(text: req.assignedShowTime ?? '19:00');
    final priceCtrl = TextEditingController(text: '75000');

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) {
          final rooms = _roomsForCinema(cinema);
          if (!rooms.contains(roomName)) roomName = rooms.first;
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(
                req.isAssigned ? 'Sửa lịch chiếu' : 'Duyệt và gắn lịch chiếu',
                style: const TextStyle(color: AppColors.textPrimary)),
            content: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        value: movieId,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                            labelText: 'Phim gắn cho user'),
                        items: _movies
                            .map((m) => DropdownMenuItem<int>(
                                  value: m.id,
                                  child: Text(m.title,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppColors.textPrimary)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setLocal(() => movieId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: cinema,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration:
                            const InputDecoration(labelText: 'Rạp chiếu'),
                        items: cinemas
                            .map((c) => DropdownMenuItem<String>(
                                  value: c.name,
                                  child: Text(c.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppColors.textPrimary)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setLocal(() {
                            cinema = v;
                            roomName = _roomsForCinema(v).first;
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: roomName,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(labelText: 'Phòng'),
                        items: _roomsForCinema(cinema)
                            .map((r) => DropdownMenuItem<String>(
                                  value: r,
                                  child: Text(r,
                                      style: const TextStyle(
                                          color: AppColors.textPrimary)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setLocal(() => roomName = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: dateCtrl,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                            labelText: 'Ngày chiếu (dd/MM/yyyy)'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nhập ngày'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: timeCtrl,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                            labelText: 'Giờ chiếu (HH:mm)'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Nhập giờ' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(labelText: 'Giá vé'),
                        validator: (v) {
                          final p = double.tryParse(v ?? '');
                          if (p == null || p <= 0) return 'Giá không hợp lệ';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary),
                onPressed: () => Navigator.pop(context, true),
                child:
                    const Text('Duyệt', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true) return;
    if (!formKey.currentState!.validate()) return;

    final movie = _movies.firstWhere((m) => m.id == movieId);

    try {
      await DatabaseService.assignMovieRequest(
        req.id,
        assignment: {
          'movieId': movie.id,
          'movieTitle': movie.title,
          'cinema': cinema,
          'roomName': roomName,
          'showDate': dateCtrl.text.trim(),
          'showTime': timeCtrl.text.trim(),
          'price': double.tryParse(priceCtrl.text.trim()) ?? 75000,
        },
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã duyệt và gắn lịch chiếu cho user')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Duyệt thất bại: $e')),
      );
    }
  }

  Future<void> _reject(MovieRequest req) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Từ chối đề xuất',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration:
              const InputDecoration(labelText: 'Lý do từ chối (tuỳ chọn)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Từ chối', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await DatabaseService.rejectMovieRequest(req.id,
          reason: reasonCtrl.text.trim());
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Từ chối thất bại: $e')),
      );
    }
  }

  String _today() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
  }

  Color _statusColor(MovieRequest r) {
    if (r.isAssigned) return Colors.green;
    if (r.isRejected) return Colors.redAccent;
    return Colors.orange;
  }

  String _statusText(MovieRequest r) {
    if (r.isAssigned) return 'Đã duyệt';
    if (r.isRejected) return 'Từ chối';
    return 'Chờ duyệt';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 680;

                final filter = SizedBox(
                  width: compact ? double.infinity : 180,
                  child: DropdownButtonFormField<String>(
                    value: _statusFilter,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(labelText: 'Trạng thái'),
                    items: const [
                      DropdownMenuItem(
                          value: 'pending', child: Text('Chờ duyệt')),
                      DropdownMenuItem(
                          value: 'assigned', child: Text('Đã duyệt')),
                      DropdownMenuItem(
                          value: 'rejected', child: Text('Từ chối')),
                      DropdownMenuItem(value: 'all', child: Text('Tất cả')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _statusFilter = v);
                      _load();
                    },
                  ),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Đề xuất phim từ khách',
                          style: AppTextStyles.heading1),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: filter),
                          IconButton(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh,
                                color: AppColors.textSecondary),
                            tooltip: 'Làm mới',
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    const Text('Đề xuất phim từ khách',
                        style: AppTextStyles.heading1),
                    const Spacer(),
                    filter,
                    IconButton(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh,
                          color: AppColors.textSecondary),
                      tooltip: 'Làm mới',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.secondary))
                  : _requests.isEmpty
                      ? const Center(
                          child: Text('Không có đề xuất nào.',
                              style: TextStyle(color: AppColors.textSecondary)),
                        )
                      : ListView.separated(
                          itemCount: _requests.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final r = _requests[i];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          r.requestedMovieTitle,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color:
                                              _statusColor(r).withOpacity(0.2),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          _statusText(r),
                                          style: TextStyle(
                                            color: _statusColor(r),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${r.userName} (${r.userEmail})',
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12),
                                  ),
                                  Text(
                                    'Rạp mong muốn: ${r.preferredCinema}',
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12),
                                  ),
                                  if (r.note.isNotEmpty)
                                    Text(
                                      'Ghi chú: ${r.note}',
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12),
                                    ),
                                  if (r.isAssigned)
                                    Text(
                                      'Đã gắn: ${r.assignedMovieTitle ?? ''} • ${r.assignedCinema ?? ''} • ${r.assignedRoomName ?? ''} • ${r.assignedShowDate ?? ''} ${r.assignedShowTime ?? ''}',
                                      style: const TextStyle(
                                          color: Colors.green, fontSize: 12),
                                    ),
                                  if (r.isRejected &&
                                      (r.rejectedReason ?? '').isNotEmpty)
                                    Text(
                                      'Lý do từ chối: ${r.rejectedReason}',
                                      style: const TextStyle(
                                          color: Colors.redAccent,
                                          fontSize: 12),
                                    ),
                                  if (r.isPending || r.isAssigned) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      alignment: WrapAlignment.end,
                                      runSpacing: 8,
                                      spacing: 8,
                                      children: [
                                        if (r.isPending)
                                          OutlinedButton.icon(
                                            onPressed: () => _reject(r),
                                            icon: const Icon(Icons.close,
                                                color: Colors.red, size: 16),
                                            label: const Text('Từ chối',
                                                style: TextStyle(
                                                    color: Colors.red)),
                                          ),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppColors.secondary,
                                          ),
                                          onPressed: () => _assign(r),
                                          icon: Icon(
                                              r.isAssigned
                                                  ? Icons.edit
                                                  : Icons.check,
                                              size: 16),
                                          label: Text(r.isAssigned
                                              ? 'Sửa lịch'
                                              : 'Duyệt & gắn lịch'),
                                        ),
                                      ],
                                    )
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
