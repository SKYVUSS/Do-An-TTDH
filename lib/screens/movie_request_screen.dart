import 'package:flutter/material.dart';

import '../models/cinema.dart';
import '../models/movie.dart';
import '../models/movie_request.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/movie_service.dart';
import '../utils/constants.dart';
import '../widgets/movie_image.dart';
import 'booking_screen.dart';

class MovieRequestScreen extends StatefulWidget {
  final String? initialMovieTitle;

  const MovieRequestScreen({Key? key, this.initialMovieTitle})
      : super(key: key);

  @override
  State<MovieRequestScreen> createState() => _MovieRequestScreenState();
}

class _MovieRequestScreenState extends State<MovieRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _movieCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  bool _sending = false;
  bool _loading = true;
  String _selectedCity = cinemas.first.city;
  String _selectedDistrict = cinemas.first.district;
  String _selectedCinema = cinemas.first.name;
  String? _userEmail;
  String? _userName;
  List<MovieRequest> _requests = [];
  List<Movie> _allMoviesForSuggest = [];
  List<Movie> _movieSuggestions = [];
  bool _approvalNoticeShown = false;

  List<String> get _cities {
    final values = cinemas.map((c) => c.city).toSet().toList();
    values.sort();
    return values;
  }

  List<String> get _districtsByCity {
    final values = cinemas
        .where((c) => c.city == _selectedCity)
        .map((c) => c.district)
        .toSet()
        .toList();
    values.sort();
    return values;
  }

  List<Cinema> get _cinemasByDistrict => cinemas
      .where(
        (c) => c.city == _selectedCity && c.district == _selectedDistrict,
      )
      .toList();

  void _syncCinemaSelection() {
    final districts = _districtsByCity;
    if (!districts.contains(_selectedDistrict)) {
      _selectedDistrict = districts.isNotEmpty ? districts.first : '';
    }

    final cinemasForDistrict = _cinemasByDistrict;
    if (!cinemasForDistrict.any((c) => c.name == _selectedCinema)) {
      _selectedCinema =
          cinemasForDistrict.isNotEmpty ? cinemasForDistrict.first.name : '';
    }
  }

  @override
  void initState() {
    super.initState();
    if ((widget.initialMovieTitle ?? '').trim().isNotEmpty) {
      _movieCtrl.text = widget.initialMovieTitle!.trim();
    }
    _load();
  }

  @override
  void dispose() {
    _movieCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final user = await AuthService.getCurrentUser();
      if (user == null) {
        if (!mounted) return;
        setState(() {
          _userEmail = null;
          _userName = null;
          _requests = [];
          _loading = false;
        });
        return;
      }

      final requests =
          await DatabaseService.getMovieRequestsByEmail(user.email);
      final allMovies = [
        ...await MovieService.getMovies(),
        ...await DatabaseService.getMoviesFromDB(),
      ];

      final titleMap = <String, Movie>{};
      for (final m in allMovies) {
        final title = m.title.trim();
        if (title.isEmpty) continue;
        final key = title.toLowerCase();
        titleMap.putIfAbsent(key, () => m);
      }

      if (!mounted) return;
      setState(() {
        _userEmail = user.email;
        _userName = user.name ?? user.email;
        _requests = requests;
        _allMoviesForSuggest = titleMap.values.toList()
          ..sort(
              (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        _syncCinemaSelection();
        _loading = false;
      });

      if (!_approvalNoticeShown && requests.any((r) => r.isAssigned)) {
        _approvalNoticeShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Đề xuất của bạn đã được duyệt. Hãy tiếp tục thanh toán giữ chỗ.'),
            ),
          );
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _onMovieChanged(String value) {
    final query = value.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() => _movieSuggestions = []);
      return;
    }

    final matched = _allMoviesForSuggest
        .where((m) => m.title.toLowerCase().contains(query))
        .take(6)
        .toList();
    setState(() => _movieSuggestions = matched);
  }

  void _chooseSuggestion(Movie movie) {
    _movieCtrl.text = movie.title;
    _movieCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: movie.title.length),
    );
    setState(() => _movieSuggestions = []);
  }

  Future<void> _submit() async {
    if (_userEmail == null || !_formKey.currentState!.validate()) return;

    setState(() => _sending = true);
    try {
      await DatabaseService.createMovieRequest(
        userEmail: _userEmail!,
        userName: _userName ?? _userEmail!,
        requestedMovieTitle: _movieCtrl.text.trim(),
        preferredCinema: _selectedCinema,
        note: _noteCtrl.text.trim(),
      );

      _movieCtrl.clear();
      _noteCtrl.clear();
      _movieSuggestions = [];
      if ((widget.initialMovieTitle ?? '').trim().isNotEmpty) {
        _movieCtrl.text = widget.initialMovieTitle!.trim();
      }
      await _load();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi đề xuất cho quản trị viên')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gửi đề xuất thất bại: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Color _statusColor(MovieRequest r) {
    if (r.isAssigned) return Colors.green;
    if (r.isRejected) return Colors.redAccent;
    return Colors.orange;
  }

  String _statusText(MovieRequest r) {
    if (r.isAssigned) return 'Đã gắn lịch';
    if (r.isRejected) return 'Bị từ chối';
    return 'Chờ duyệt';
  }

  Future<void> _continuePayment(MovieRequest r) async {
    try {
      final all = [
        ...await MovieService.getMovies(),
        ...await DatabaseService.getMoviesFromDB(),
      ];

      if (all.isEmpty) {
        throw Exception('Không có dữ liệu phim');
      }

      Movie? movie;
      if (r.assignedMovieId != null) {
        final matched = all.where((m) => m.id == r.assignedMovieId);
        if (matched.isNotEmpty) movie = matched.first;
      }
      movie ??= all.firstWhere(
        (m) => m.title == (r.assignedMovieTitle ?? ''),
        orElse: () => all.first,
      );

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BookingScreen(
            movie: movie!,
            initialCinema: r.assignedCinema,
            initialDate: r.assignedShowDate,
            initialTime: r.assignedShowTime,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể mở thanh toán: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Đề xuất phim cho rạp'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.secondary),
            )
          : _userEmail == null
              ? const Center(
                  child: Text(
                    'Vui lòng đăng nhập để gửi đề xuất.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Gửi đề xuất mới',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _movieCtrl,
                                onChanged: _onMovieChanged,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                decoration: const InputDecoration(
                                  labelText: 'Tên phim bạn muốn xem',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Nhập tên phim'
                                        : null,
                              ),
                              if (_movieSuggestions.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF252525),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.08),
                                    ),
                                  ),
                                  child: Column(
                                    children: _movieSuggestions
                                        .map(
                                          (movie) => ListTile(
                                            dense: true,
                                            visualDensity: const VisualDensity(
                                                vertical: -3),
                                            leading: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: MovieImage(
                                                posterUrl: movie.posterUrl,
                                                width: 34,
                                                height: 50,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            title: Text(
                                              movie.title,
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 13,
                                              ),
                                            ),
                                            onTap: () =>
                                                _chooseSuggestion(movie),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                value: _selectedCity,
                                dropdownColor: AppColors.surface,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                decoration:
                                    const InputDecoration(labelText: 'Khu vực'),
                                items: _cities
                                    .map((city) => DropdownMenuItem<String>(
                                          value: city,
                                          child: Text(
                                            city,
                                            style: const TextStyle(
                                                color: AppColors.textPrimary),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _selectedCity = v;
                                    _syncCinemaSelection();
                                  });
                                },
                              ),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                value: _selectedDistrict,
                                dropdownColor: AppColors.surface,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                decoration:
                                    const InputDecoration(labelText: 'Quận'),
                                items: _districtsByCity
                                    .map((district) => DropdownMenuItem<String>(
                                          value: district,
                                          child: Text(
                                            district,
                                            style: const TextStyle(
                                                color: AppColors.textPrimary),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _selectedDistrict = v;
                                    _syncCinemaSelection();
                                  });
                                },
                              ),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                value: _selectedCinema,
                                dropdownColor: AppColors.surface,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                decoration: const InputDecoration(
                                    labelText: 'Rạp mong muốn'),
                                items: _cinemasByDistrict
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
                                  setState(() => _selectedCinema = v);
                                },
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _noteCtrl,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Ghi chú (không bắt buộc)',
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.secondary,
                                  ),
                                  onPressed: _sending ? null : _submit,
                                  icon: _sending
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.send),
                                  label: const Text('Gửi đề xuất'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Đề xuất của tôi',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_requests.isEmpty)
                        const Text(
                          'Bạn chưa gửi đề xuất nào.',
                          style: TextStyle(color: AppColors.textSecondary),
                        )
                      else
                        ..._requests.map((r) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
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
                                    'Rạp: ${r.preferredCinema}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (r.note.isNotEmpty)
                                    Text(
                                      'Ghi chú: ${r.note}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (r.isAssigned)
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Đã gắn: ${r.assignedMovieTitle ?? ''} • ${r.assignedCinema ?? ''} • ${r.assignedRoomName ?? ''} • ${r.assignedShowDate ?? ''} ${r.assignedShowTime ?? ''}',
                                          style: const TextStyle(
                                            color: Colors.green,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        ElevatedButton.icon(
                                          onPressed: () => _continuePayment(r),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppColors.secondary,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                          ),
                                          icon: const Icon(Icons.payment,
                                              size: 16),
                                          label: const Text(
                                            'Tiếp tục thanh toán giữ chỗ',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (r.isRejected &&
                                      (r.rejectedReason ?? '').isNotEmpty)
                                    Text(
                                      'Lý do từ chối: ${r.rejectedReason}',
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            )),
                    ],
                  ),
                ),
    );
  }
}
