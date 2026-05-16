import 'package:flutter/material.dart';

import '../../models/cinema.dart';
import '../../models/movie.dart';
import '../../models/showtime.dart';
import '../../services/database_service.dart';
import '../../services/movie_service.dart';
import '../../utils/constants.dart';

class AdminShowtimesScreen extends StatefulWidget {
  const AdminShowtimesScreen({Key? key}) : super(key: key);

  @override
  State<AdminShowtimesScreen> createState() => _AdminShowtimesScreenState();
}

class _AdminShowtimesScreenState extends State<AdminShowtimesScreen> {
  bool _loading = true;
  List<Showtime> _showtimes = [];
  List<Movie> _movies = [];
  String _filterCinema = 'Tất cả';
  String _filterRoom = 'Tất cả phòng';
  final Map<int, int> _bookedSeatsCountByShowtime = {};
  int? _selectedPreviewShowtimeId;
  Map<String, String> _previewBookedSeats = {};
  bool _loadingPreviewSeats = false;
  static const int _maxSeatsPerRoom = 56;
  final List<String> _seatRows = const ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
  final int _seatsPerRow = 8;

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
        DatabaseService.getShowtimes(),
      ]);

      final mergedMovies = [
        ...results[0] as List<Movie>,
        ...results[1] as List<Movie>
      ];
      final movieById = <int, Movie>{};
      for (final m in mergedMovies) {
        movieById[m.id] = m;
      }

      if (!mounted) return;
      setState(() {
        _movies = movieById.values.toList()
          ..sort((a, b) => a.title.compareTo(b.title));
        _showtimes = results[2] as List<Showtime>
          ..sort((a, b) => ('${a.showDate} ${a.showTime}')
              .compareTo('${b.showDate} ${b.showTime}'));
        _loading = false;
      });

      await _loadBookedSeatSummary();
      await _syncPreviewSelection();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _loadBookedSeatSummary() async {
    final summary = <int, int>{};
    for (final s in _showtimes) {
      try {
        final seats = await DatabaseService.getBookedSeatsForSlot(
          movieId: s.movieId,
          cinema: s.cinema,
          date: s.showDate,
          time: s.showTime,
        );
        summary[s.id] = seats.length;
      } catch (_) {
        summary[s.id] = 0;
      }
    }

    if (!mounted) return;
    setState(() {
      _bookedSeatsCountByShowtime
        ..clear()
        ..addAll(summary);
    });
  }

  List<Showtime> get _filteredShowtimes {
    final byCinema = _filterCinema == 'Tất cả'
        ? _showtimes
        : _showtimes.where((s) => s.cinema == _filterCinema).toList();
    if (_filterRoom == 'Tất cả phòng') return byCinema;
    return byCinema.where((s) => s.roomName == _filterRoom).toList();
  }

  List<String> get _visibleRooms {
    if (_filterCinema == 'Tất cả') return [];
    return _roomsForCinema(_filterCinema);
  }

  Showtime? get _selectedPreviewShowtime {
    if (_selectedPreviewShowtimeId == null) return null;
    for (final showtime in _showtimes) {
      if (showtime.id == _selectedPreviewShowtimeId) {
        return showtime;
      }
    }
    return null;
  }

  List<Showtime> _showtimesForRoom(String roomName) {
    return _showtimes
        .where((s) => s.cinema == _filterCinema && s.roomName == roomName)
        .toList()
      ..sort((a, b) => ('${a.showDate} ${a.showTime}')
          .compareTo('${b.showDate} ${b.showTime}'));
  }

  Future<void> _syncPreviewSelection() async {
    if (_filterCinema == 'Tất cả' || _filterRoom == 'Tất cả phòng') {
      if (!mounted) return;
      setState(() {
        _selectedPreviewShowtimeId = null;
        _previewBookedSeats = {};
        _loadingPreviewSeats = false;
      });
      return;
    }

    final roomShows = _showtimesForRoom(_filterRoom);
    if (roomShows.isEmpty) {
      if (!mounted) return;
      setState(() {
        _selectedPreviewShowtimeId = null;
        _previewBookedSeats = {};
        _loadingPreviewSeats = false;
      });
      return;
    }

    Showtime selected = roomShows.first;
    for (final showtime in roomShows) {
      if (showtime.id == _selectedPreviewShowtimeId) {
        selected = showtime;
        break;
      }
    }

    await _loadPreviewSeats(selected);
  }

  Future<void> _loadPreviewSeats(Showtime showtime) async {
    setState(() {
      _selectedPreviewShowtimeId = showtime.id;
      _previewBookedSeats = {};
      _loadingPreviewSeats = true;
    });

    try {
      final seats = await DatabaseService.getBookedSeatsForSlot(
        movieId: showtime.movieId,
        cinema: showtime.cinema,
        date: showtime.showDate,
        time: showtime.showTime,
      );

      if (!mounted || _selectedPreviewShowtimeId != showtime.id) return;
      setState(() {
        _previewBookedSeats = seats;
        _loadingPreviewSeats = false;
      });
    } catch (_) {
      if (!mounted || _selectedPreviewShowtimeId != showtime.id) return;
      setState(() {
        _previewBookedSeats = {};
        _loadingPreviewSeats = false;
      });
    }
  }

  List<String> _roomsForCinema(String cinemaName) {
    final matched = cinemas.where((c) => c.name == cinemaName);
    final roomCount = matched.isEmpty ? 6 : matched.first.roomCount;
    return List.generate(roomCount, (i) => 'Room ${i + 1}');
  }

  Future<void> _openForm({Showtime? showtime}) async {
    if (_movies.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có phim để gán lịch chiếu')),
      );
      return;
    }

    final isEdit = showtime != null;
    final formKey = GlobalKey<FormState>();

    int selectedMovieId = isEdit ? showtime.movieId : _movies.first.id;
    String selectedCinema = isEdit ? showtime.cinema : cinemas.first.name;
    String selectedRoom = isEdit ? showtime.roomName : 'Room 1';

    final dateCtrl =
        TextEditingController(text: isEdit ? showtime.showDate : _today());
    final timeCtrl =
        TextEditingController(text: isEdit ? showtime.showTime : '19:00');
    final priceCtrl = TextEditingController(
      text: isEdit ? showtime.price.toStringAsFixed(0) : '75000',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocalState) {
          final rooms = _roomsForCinema(selectedCinema);
          if (!rooms.contains(selectedRoom)) selectedRoom = rooms.first;

          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(
              isEdit ? 'Sửa lịch chiếu' : 'Thêm lịch chiếu',
              style: const TextStyle(color: AppColors.textPrimary),
            ),
            content: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        value: selectedMovieId,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(labelText: 'Phim'),
                        items: _movies
                            .map((m) => DropdownMenuItem<int>(
                                  value: m.id,
                                  child: Text(
                                    m.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppColors.textPrimary),
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setLocalState(() => selectedMovieId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: selectedCinema,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(labelText: 'Rạp'),
                        items: cinemas
                            .map((c) => DropdownMenuItem<String>(
                                  value: c.name,
                                  child: Text(
                                    c.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppColors.textPrimary),
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setLocalState(() {
                            selectedCinema = v;
                            selectedRoom = _roomsForCinema(v).first;
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: selectedRoom,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration:
                            const InputDecoration(labelText: 'Phòng chiếu'),
                        items: rooms
                            .map((r) => DropdownMenuItem<String>(
                                  value: r,
                                  child: Text(
                                    r,
                                    style: const TextStyle(
                                        color: AppColors.textPrimary),
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setLocalState(() => selectedRoom = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: dateCtrl,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Ngày chiếu (dd/MM/yyyy)',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nhập ngày chiếu'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: timeCtrl,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Giờ chiếu (HH:mm)',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nhập giờ chiếu'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Giá vé',
                        ),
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
                child: const Text('Lưu', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true) return;
    if (!formKey.currentState!.validate()) return;

    final movie = _movies.firstWhere((m) => m.id == selectedMovieId);
    final payload = {
      'movieId': selectedMovieId,
      'movieTitle': movie.title,
      'cinema': selectedCinema,
      'roomName': selectedRoom,
      'showDate': dateCtrl.text.trim(),
      'showTime': timeCtrl.text.trim(),
      'price': double.tryParse(priceCtrl.text.trim()) ?? 75000,
    };

    try {
      if (isEdit) {
        await DatabaseService.updateShowtime(showtime.id, payload);
      } else {
        await DatabaseService.addShowtime(payload);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi lưu lịch chiếu: $e')),
      );
    }
  }

  Future<void> _delete(Showtime s) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xóa lịch chiếu',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'Xóa suất ${s.showTime} (${s.roomName}) của ${s.movieTitle}?',
          style: const TextStyle(color: AppColors.textSecondary),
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
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await DatabaseService.deleteShowtime(s.id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xóa lịch chiếu: $e')),
      );
    }
  }

  String _today() {
    final now = DateTime.now();
    final dd = now.day.toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final yy = now.year.toString();
    return '$dd/$mm/$yy';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.secondary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Thêm lịch', style: TextStyle(color: Colors.white)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isCompact)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Lịch chiếu theo phòng',
                        style: AppTextStyles.heading1),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _filterCinema,
                            dropdownColor: AppColors.surface,
                            style:
                                const TextStyle(color: AppColors.textPrimary),
                            decoration: const InputDecoration(
                                labelText: 'Lọc theo rạp'),
                            items: [
                              const DropdownMenuItem(
                                  value: 'Tất cả', child: Text('Tất cả')),
                              ...cinemas.map((c) => DropdownMenuItem(
                                  value: c.name, child: Text(c.name))),
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                _filterCinema = v;
                                _filterRoom = 'Tất cả phòng';
                                _selectedPreviewShowtimeId = null;
                                _previewBookedSeats = {};
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh,
                              color: AppColors.textSecondary),
                          tooltip: 'Làm mới',
                        ),
                      ],
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    const Text('Lịch chiếu theo phòng',
                        style: AppTextStyles.heading1),
                    const Spacer(),
                    SizedBox(
                      width: 240,
                      child: DropdownButtonFormField<String>(
                        value: _filterCinema,
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration:
                            const InputDecoration(labelText: 'Lọc theo rạp'),
                        items: [
                          const DropdownMenuItem(
                              value: 'Tất cả', child: Text('Tất cả')),
                          ...cinemas.map((c) => DropdownMenuItem(
                              value: c.name, child: Text(c.name))),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _filterCinema = v;
                            _filterRoom = 'Tất cả phòng';
                            _selectedPreviewShowtimeId = null;
                            _previewBookedSeats = {};
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh,
                          color: AppColors.textSecondary),
                      tooltip: 'Làm mới',
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              if (_filterCinema != 'Tất cả') ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _visibleRooms.map((room) {
                    final isActive = _filterRoom == room;
                    final roomShows = _showtimesForRoom(room);
                    final totalBooked = roomShows.fold<int>(
                      0,
                      (sum, s) =>
                          sum + (_bookedSeatsCountByShowtime[s.id] ?? 0),
                    );
                    final totalCapacity = roomShows.length * _maxSeatsPerRoom;
                    final totalAvailable =
                        (totalCapacity - totalBooked).clamp(0, 1000000);

                    return InkWell(
                      onTap: () {
                        setState(() {
                          _filterRoom = isActive ? 'Tất cả phòng' : room;
                          if (isActive) {
                            _selectedPreviewShowtimeId = null;
                            _previewBookedSeats = {};
                          }
                        });
                        _syncPreviewSelection();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: isCompact ? double.infinity : 220,
                        constraints: isCompact
                            ? const BoxConstraints(maxWidth: 420)
                            : null,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.accentColor.withOpacity(0.12)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isActive
                                ? AppColors.accentColor
                                : Colors.white10,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room,
                              style: TextStyle(
                                color: isActive
                                    ? AppColors.accentColor
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${roomShows.length} suất chiếu',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            if (roomShows.isNotEmpty)
                              Text(
                                'Đã đặt: $totalBooked • Trống: $totalAvailable',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                if (_filterRoom != 'Tất cả phòng') ...[
                  _buildRoomSeatPreview(),
                  const SizedBox(height: 12),
                ],
              ],
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Center(
                    child:
                        CircularProgressIndicator(color: AppColors.secondary),
                  ),
                )
              else if (_filteredShowtimes.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Center(
                    child: Text(
                      'Chưa có lịch chiếu nào.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredShowtimes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final s = _filteredShowtimes[i];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white10, width: 1),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _loadPreviewSeats(s),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.accentColor
                                          .withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.meeting_room,
                                      color: AppColors.accentColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.movieTitle,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${s.cinema} • ${s.roomName}',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          '${s.showDate} • ${s.showTime} • ${s.price.toStringAsFixed(0)} ₫',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          'Ghế: ${_bookedSeatsCountByShowtime[s.id] ?? 0}/$_maxSeatsPerRoom đã đặt',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openForm(showtime: s),
                            icon: const Icon(Icons.edit_outlined,
                                color: Colors.orange),
                            tooltip: 'Sửa',
                          ),
                          IconButton(
                            onPressed: () => _delete(s),
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            tooltip: 'Xóa',
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoomSeatPreview() {
    final roomShows = _showtimesForRoom(_filterRoom);
    final previewShowtime = _selectedPreviewShowtime;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sơ đồ ghế $_filterRoom', style: AppTextStyles.heading3),
          const SizedBox(height: 6),
          if (roomShows.isEmpty)
            const Text(
              'Room này chưa có suất chiếu để hiển thị sơ đồ ghế.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: roomShows.map((showtime) {
                final isActive = showtime.id == _selectedPreviewShowtimeId;
                return InkWell(
                  onTap: () => _loadPreviewSeats(showtime),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.accentColor.withOpacity(0.12)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            isActive ? AppColors.accentColor : Colors.white10,
                      ),
                    ),
                    child: Text(
                      '${showtime.showDate} • ${showtime.showTime}',
                      style: TextStyle(
                        color: isActive
                            ? AppColors.accentColor
                            : AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (previewShowtime != null) ...[
              const SizedBox(height: 14),
              Text(
                '${previewShowtime.movieTitle} • ${previewShowtime.showDate} • ${previewShowtime.showTime}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    Container(
                      height: 5,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.accentColor,
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'MÀN HÌNH CHIẾU PHIM',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.accentColor,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_loadingPreviewSeats)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: CircularProgressIndicator(
                          color: AppColors.secondary,
                        ),
                      )
                    else
                      Column(
                        children: _seatRows.map((row) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 18,
                                  child: Text(
                                    row,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children:
                                        List.generate(_seatsPerRow, (index) {
                                      final seatId = '$row${index + 1}';
                                      final seatStatus =
                                          _previewBookedSeats[seatId];
                                      final isPending = seatStatus == 'pending';
                                      final isBooked = seatStatus != null;

                                      final bgColor = isPending
                                          ? Colors.orange[700]!
                                          : isBooked
                                              ? Colors.grey[700]!
                                              : AppColors.surface;

                                      return Container(
                                        width: 34,
                                        height: 28,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 1),
                                        decoration: BoxDecoration(
                                          color: bgColor,
                                          borderRadius: const BorderRadius.only(
                                            topLeft: Radius.circular(6),
                                            topRight: Radius.circular(6),
                                          ),
                                          border: !isBooked
                                              ? Border.all(
                                                  color: Colors.grey[600]!,
                                                  width: 0.5,
                                                )
                                              : null,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: isBooked
                                                  ? Colors.white70
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 20,
                      runSpacing: 8,
                      children: [
                        _legendItem(AppColors.surface, 'Chưa đặt'),
                        _legendItem(Colors.orange[700]!, 'Chờ xác nhận'),
                        _legendItem(Colors.grey[700]!, 'Đã đặt'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
            border: Border.all(color: Colors.grey[600]!, width: 0.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }
}
