import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/movie.dart';
import '../../services/database_service.dart';
import '../../services/movie_service.dart';
import '../../utils/constants.dart';
import '../../utils/vietnamese_utils.dart';
import '../../widgets/movie_image.dart';

class AdminMoviesScreen extends StatefulWidget {
  const AdminMoviesScreen({Key? key}) : super(key: key);

  @override
  State<AdminMoviesScreen> createState() => _AdminMoviesScreenState();
}

class _AdminMoviesScreenState extends State<AdminMoviesScreen> {
  List<Movie> _jsonMovies = [];
  List<Movie> _dbMovies = [];
  bool _loading = true;
  String _searchQuery = '';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      MovieService.getMovies(),
      DatabaseService.getMoviesFromDB(),
    ]);
    if (mounted) {
      setState(() {
        _jsonMovies = results[0];
        _dbMovies = results[1];
        _loading = false;
      });
    }
  }

  Future<void> _showForm({Movie? movie}) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MovieFormDialog(movie: movie),
    );
    if (result == true) _load();
  }

  Future<void> _delete(Movie movie) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xac nhan xoa',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text('Xoa phim "${movie.title}"?',
            style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Huy',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xoa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseService.deleteMovieFromDB(movie.id);
      _load();
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _searchQuery = value);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allMovies = [
      ..._jsonMovies.where((m) =>
          _searchQuery.isEmpty || vietnameseContains(m.title, _searchQuery)),
      ..._dbMovies.where((m) =>
          _searchQuery.isEmpty || vietnameseContains(m.title, _searchQuery)),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.secondary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Thêm phim', style: TextStyle(color: Colors.white)),
        onPressed: () => _showForm(),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final searchField = TextField(
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Tìm kiếm...',
                    hintStyle: const TextStyle(color: AppColors.textSecondary),
                    prefixIcon: const Icon(Icons.search,
                        color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                );

                final refreshButton = IconButton(
                  onPressed: _load,
                  icon:
                      const Icon(Icons.refresh, color: AppColors.textSecondary),
                  tooltip: 'Làm mới',
                );

                if (constraints.maxWidth < 420) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: refreshButton,
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 8),
                    refreshButton,
                  ],
                );
              },
            ),
          ),
          if (_loading)
            const Expanded(
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.secondary)),
            )
          else
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 1200
                      ? 6
                      : constraints.maxWidth >= 900
                          ? 5
                          : constraints.maxWidth >= 600
                              ? 4
                              : 2;
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 80),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      childAspectRatio: 0.6,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: allMovies.length,
                    itemBuilder: (context, i) {
                      final movie = allMovies[i];
                      final isDb = _dbMovies.any((m) => m.id == movie.id);
                      return _MovieAdminCard(
                        movie: movie,
                        isEditable: isDb,
                        onEdit: isDb ? () => _showForm(movie: movie) : null,
                        onDelete: isDb ? () => _delete(movie) : null,
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _MovieAdminCard extends StatelessWidget {
  final Movie movie;
  final bool isEditable;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  const _MovieAdminCard(
      {required this.movie,
      required this.isEditable,
      this.onEdit,
      this.onDelete});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/detail', arguments: movie),
      child: Container(
        decoration: BoxDecoration(
            color: AppColors.surface, borderRadius: BorderRadius.circular(8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(8)),
                    child: MovieImage(
                        posterUrl: movie.posterUrl, fit: BoxFit.cover),
                  ),
                  if (isEditable)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: onEdit,
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.edit,
                                      color: Colors.white, size: 16)),
                            ),
                            InkWell(
                              onTap: onDelete,
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.delete,
                                      color: Colors.red, size: 16)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${movie.year} * ${movie.rating}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MovieFormDialog extends StatefulWidget {
  final Movie? movie;
  const _MovieFormDialog({this.movie});
  @override
  State<_MovieFormDialog> createState() => _MovieFormDialogState();
}

class _MovieFormDialogState extends State<_MovieFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  late final TextEditingController _title,
      _year,
      _country,
      _duration,
      _rating,
      _genres,
      _description,
      _posterUrl,
      _videoUrl;

  @override
  void initState() {
    super.initState();
    final m = widget.movie;
    _title = TextEditingController(text: m?.title ?? '');
    _year = TextEditingController(text: m?.year ?? '');
    _country = TextEditingController(text: m?.country ?? '');
    _duration = TextEditingController(text: m?.duration ?? '');
    _rating = TextEditingController(text: m?.rating ?? '0.0');
    _genres = TextEditingController(text: m?.genres.join(', ') ?? '');
    _description = TextEditingController(text: m?.description ?? '');
    _posterUrl = TextEditingController(text: m?.posterUrl ?? '');
    _videoUrl = TextEditingController(text: m?.videoUrl ?? '');
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _year,
      _country,
      _duration,
      _rating,
      _genres,
      _description,
      _posterUrl,
      _videoUrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final genresList = _genres.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final data = {
        'title': _title.text.trim(),
        'year': _year.text.trim(),
        'country': _country.text.trim(),
        'duration': _duration.text.trim(),
        'rating': _rating.text.trim(),
        'genres': genresList,
        'description': _description.text.trim(),
        'poster_url': _posterUrl.text.trim(),
        'video_url': _videoUrl.text.trim(),
      };
      if (widget.movie == null) {
        await DatabaseService.addMovieToDB(data);
      } else {
        await DatabaseService.updateMovieInDB(widget.movie!.id, data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Loi: $e')));
      }
    }
  }

  Widget _field(TextEditingController ctrl, String label,
      {String? Function(String?)? validator, int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.movie != null;
    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(isEdit ? Icons.edit : Icons.add_circle,
                        color: AppColors.secondary),
                    const SizedBox(width: 8),
                    Text(isEdit ? 'Sua phim' : 'Them phim moi',
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 20),
                  _field(_title, 'Ten phim *',
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nhap ten phim'
                          : null),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _field(_year, 'Nam (VD: 2024)')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_country, 'Quoc gia')),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: _field(_duration, 'Thoi luong (VD: 120 phut)')),
                    const SizedBox(width: 12),
                    Expanded(child: _field(_rating, 'Diem (VD: 8.5)')),
                  ]),
                  const SizedBox(height: 12),
                  _field(_genres, 'The loai (phan cach bang dau phay)'),
                  const SizedBox(height: 12),
                  _field(_description, 'Mo ta / Noi dung', maxLines: 3),
                  const SizedBox(height: 12),
                  _field(_posterUrl, 'URL poster (link anh)'),
                  const SizedBox(height: 12),
                  _field(_videoUrl, 'URL video (link phim)'),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context, false),
                        child: const Text('Huy',
                            style: TextStyle(color: AppColors.textSecondary)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                        ),
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Icon(isEdit ? Icons.save : Icons.add,
                                color: Colors.white),
                        label: Text(isEdit ? 'Luu' : 'Them',
                            style: const TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
