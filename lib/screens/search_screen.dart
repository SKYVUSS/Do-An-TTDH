import 'dart:async';

import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../services/movie_service.dart';
import '../utils/constants.dart';
import '../utils/vietnamese_utils.dart';
import '../widgets/movie_grid.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<Movie> _searchResults = [];
  bool _isSearching = false;
  bool _isFocused = false;
  Timer? _debounce;
  int _searchRequestId = 0;

  final List<String> _popularGenres = [
    'Hành động',
    'Hài hước',
    'Tình cảm',
    'Kinh dị',
    'Hoạt hình',
    'Khoa học viễn tưởng',
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
    });
  }

  void _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    final requestId = ++_searchRequestId;
    setState(() => _isSearching = true);
    final results = await MovieService.getMovies();

    // Ignore stale async responses to keep typing/composition stable.
    if (!mounted || requestId != _searchRequestId) return;

    final filtered = results
        .where((movie) =>
            vietnameseContains(movie.title, query) ||
            vietnameseContains(movie.description, query) ||
            movie.genres.any((g) => vietnameseContains(g, query)) ||
            movie.actors.any((a) => vietnameseContains(a, query)) ||
            movie.directors.any((d) => vietnameseContains(d, query)))
        .toList();
    setState(() {
      _searchResults = filtered;
      _isSearching = false;
    });
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();

    if (query.isEmpty) {
      _performSearch('');
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 250), () {
      _performSearch(query);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1F1F1F), Color(0xFF2A0A0A)],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                constraints: const BoxConstraints(minHeight: 44),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isFocused
                        ? AppColors.secondary
                        : Colors.white.withOpacity(0.08),
                    width: _isFocused ? 1.5 : 1,
                  ),
                  boxShadow: _isFocused
                      ? [
                          BoxShadow(
                            color: AppColors.secondary.withOpacity(0.2),
                            blurRadius: 12,
                            spreadRadius: 1,
                          )
                        ]
                      : [],
                ),
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Tìm phim, diễn viên...',
                    hintStyle: TextStyle(
                      color: AppColors.textSecondary.withOpacity(0.7),
                      fontSize: 13,
                    ),
                    isDense: true,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.secondary,
                      size: 18,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(right: 2),
                            child: IconButton(
                              icon: const Icon(
                                Icons.cancel_rounded,
                                color: AppColors.textSecondary,
                                size: 16,
                              ),
                              constraints: const BoxConstraints(
                                  minHeight: 36, minWidth: 36),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                _searchController.clear();
                                _performSearch('');
                                setState(() {});
                              },
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 9,
                    ),
                  ),
                ),
              ),
            ),

            // Body
            Expanded(
              child: _isSearching
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.secondary,
                        strokeWidth: 2.5,
                      ),
                    )
                  : _searchController.text.isEmpty
                      ? _buildDiscoverView()
                      : _searchResults.isEmpty
                          ? _buildNoResults()
                          : MovieGrid(
                              movies: _searchResults,
                              onMovieTap: (movie) {
                                Navigator.pushNamed(context, '/detail',
                                    arguments: movie);
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoverView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thể loại phổ biến',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _popularGenres.map((genre) {
              return InkWell(
                onTap: () {
                  _searchController.text = genre;
                  _performSearch(genre);
                  setState(() {});
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E1010), Color(0xFF3A1A1A)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.secondary.withOpacity(0.4),
                    ),
                  ),
                  child: Text(
                    genre,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          const Text(
            'Gợi ý tìm kiếm',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          ...['Breaking Bad', 'Avengers', 'Interstellar', 'Joker'].map(
            (hint) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AppColors.secondary,
                  size: 18,
                ),
              ),
              title: Text(
                hint,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
              ),
              trailing: const Icon(
                Icons.north_west_rounded,
                color: AppColors.textSecondary,
                size: 16,
              ),
              onTap: () {
                _searchController.text = hint;
                _performSearch(hint);
                setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Icon(
              Icons.search_off_rounded,
              color: AppColors.textSecondary,
              size: 40,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Không tìm thấy kết quả',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Thử tìm với từ khoá khác',
            style: TextStyle(
              color: AppColors.textSecondary.withOpacity(0.7),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
