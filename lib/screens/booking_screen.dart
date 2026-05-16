import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../models/booking.dart';
import '../models/cinema.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../utils/constants.dart';
import '../services/database_service.dart';
import 'cinema_map_screen.dart';

/// Màn hình đặt vé xem phim
class BookingScreen extends StatefulWidget {
  final Movie movie;
  final String? initialCinema;
  final String? initialDate;
  final String? initialTime;

  const BookingScreen({
    Key? key,
    required this.movie,
    this.initialCinema,
    this.initialDate,
    this.initialTime,
  }) : super(key: key);

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late String _selectedDate;
  String? _selectedCinema;
  String? _selectedTime;
  final Set<String> _selectedSeats = {};
  final double _pricePerSeat = 75000;
  String _selectedCity = 'TP. Hồ Chí Minh';
  String? _selectedDistrict;

  List<Cinema> get _filteredCinemas =>
      cinemas.where((c) => c.city == _selectedCity).toList();

  List<String> get _districtsByCity {
    final districts = _filteredCinemas.map((c) => c.district).toSet().toList();
    districts.sort();
    return districts;
  }

  List<Cinema> get _filteredDistrictCinemas => _selectedDistrict == null
      ? const []
      : _filteredCinemas.where((c) => c.district == _selectedDistrict).toList();

  // Ghế đã có người đặt: pending (chờ xác nhận) và confirmed (đã xác nhận)
  Map<String, String> _bookedSeats = {}; // {seatId: 'pending'|'confirmed'}
  bool _loadingSeats = false;

  final List<String> _rows = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
  final int _seatsPerRow = 8;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? _formatDate(DateTime.now());
    _selectedCinema = widget.initialCinema;
    _selectedTime = widget.initialTime;

    if (_selectedCinema != null) {
      final matched = cinemas.where((c) => c.name == _selectedCinema);
      if (matched.isNotEmpty) {
        _selectedCity = matched.first.city;
        _selectedDistrict = matched.first.district;
      }
    }

    if (_selectedCinema != null && _selectedTime != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadBookedSeats();
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _loadBookedSeats() async {
    if (_selectedCinema == null || _selectedTime == null) return;
    setState(() => _loadingSeats = true);
    try {
      final seats = await DatabaseService.getBookedSeatsForSlot(
        movieId: widget.movie.id,
        cinema: _selectedCinema!,
        date: _selectedDate,
        time: _selectedTime!,
      );
      if (!mounted) return;
      setState(() {
        _bookedSeats = seats;
        // Xóa các ghế đã chọn nếu bị đặt mất
        _selectedSeats.removeWhere((s) => _bookedSeats.containsKey(s));
        _loadingSeats = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingSeats = false);
    }
  }

  List<DateTime> _getDates() {
    final now = DateTime.now();
    return List.generate(7, (i) => now.add(Duration(days: i)));
  }

  void _toggleSeat(String seat) {
    if (_bookedSeats.containsKey(seat)) return;
    setState(() {
      if (_selectedSeats.contains(seat)) {
        _selectedSeats.remove(seat);
      } else {
        _selectedSeats.add(seat);
      }
    });
  }

  String _formatPrice(double price) {
    return '${price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}đ';
  }

  Future<void> _confirmBooking() async {
    final user = await AuthService.getCurrentUser();
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập để đặt vé')),
      );
      return;
    }

    if (_selectedSeats.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất một ghế')),
      );
      return;
    }

    final sortedSeats = List<String>.from(_selectedSeats)..sort();

    final booking = Booking(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      movieId: widget.movie.id,
      movieTitle: widget.movie.title,
      cinema: _selectedCinema!,
      date: _selectedDate,
      time: _selectedTime!,
      seats: sortedSeats,
      totalPrice: _selectedSeats.length * _pricePerSeat,
      userEmail: user.email,
      bookedAt: DateTime.now(),
    );

    await BookingService.createBooking(booking);

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Row(
          children: [
            Icon(Icons.hourglass_top, color: Colors.orange, size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đặt vé thành công!',
                style: TextStyle(color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Phim: ${widget.movie.title}\n'
              'Rạp: $_selectedCinema\n'
              'Ngày: $_selectedDate\n'
              'Giờ: $_selectedTime\n'
              'Ghế: ${sortedSeats.join(', ')}\n'
              'Tổng tiền: ${_formatPrice(_selectedSeats.length * _pricePerSeat)}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange, width: 1),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Vé đang chờ quản lý xác nhận. Ghế của bạn sẽ hiển thị màu vàng.',
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text(
              'Đóng',
              style: TextStyle(color: AppColors.secondary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = _getDates();
    final totalPrice = _selectedSeats.length * _pricePerSeat;
    final selectedCinemaData = cinemas.firstWhere(
      (c) => c.name == _selectedCinema,
      orElse: () => cinemas.first,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Đặt vé'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined, color: AppColors.secondary),
            tooltip: 'Bản đồ rạp',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CinemaMapScreen(highlightedCinema: _selectedCinema),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Tên phim
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.movie, color: AppColors.secondary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.movie.title,
                    style: AppTextStyles.heading3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Bước 1: Chọn ngày ──
                  _buildStepHeader('1', 'Chọn ngày'),
                  SizedBox(
                    height: 72,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: dates.length,
                      itemBuilder: (_, i) {
                        final date = dates[i];
                        final formatted = _formatDate(date);
                        final isSelected = formatted == _selectedDate;
                        const dayNames = [
                          'CN',
                          'T2',
                          'T3',
                          'T4',
                          'T5',
                          'T6',
                          'T7'
                        ];
                        final dayName =
                            i == 0 ? 'Hôm nay' : dayNames[date.weekday % 7];
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedDate = formatted;
                              _selectedCinema = null;
                              _selectedTime = null;
                              _selectedSeats.clear();
                              _bookedSeats = {};
                            });
                          },
                          child: Container(
                            width: 60,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.secondary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  dayName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${date.day}/${date.month}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // ── Bước 2: Chọn rạp ──
                  _buildStepHeader('2', 'Chọn khu vực'),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['TP. Hồ Chí Minh', 'Hà Nội'].map((city) {
                        final isActive = city == _selectedCity;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCity = city;
                              _selectedDistrict = null;
                              _selectedCinema = null;
                              _selectedTime = null;
                              _selectedSeats.clear();
                              _bookedSeats = {};
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.secondary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              city,
                              style: TextStyle(
                                color: isActive
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontWeight: isActive
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // ── Bước 3: Chọn quận ──
                  _buildStepHeader('3', 'Chọn quận'),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _districtsByCity.map((district) {
                        final isActive = district == _selectedDistrict;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedDistrict = district;
                              _selectedCinema = null;
                              _selectedTime = null;
                              _selectedSeats.clear();
                              _bookedSeats = {};
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.secondary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              district,
                              style: TextStyle(
                                color: isActive
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontWeight: isActive
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // ── Bước 4: Chọn rạp ──
                  if (_selectedDistrict != null) ...[
                    _buildStepHeader('4', 'Chọn rạp chiếu'),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: Column(
                        children: _filteredDistrictCinemas.map((cinema) {
                          final isSelected = cinema.name == _selectedCinema;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedCinema = cinema.name;
                                _selectedTime = null;
                                _selectedSeats.clear();
                                _bookedSeats = {};
                              });
                            },
                            child: Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.secondary.withOpacity(0.15)
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.secondary
                                      : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    color: isSelected
                                        ? AppColors.secondary
                                        : AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          cinema.name,
                                          style: TextStyle(
                                            color: isSelected
                                                ? AppColors.secondary
                                                : AppColors.textPrimary,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${cinema.roomCount} phòng chiếu',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(Icons.check_circle,
                                        color: AppColors.secondary, size: 20),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],

                  // ── Bước 5: Chọn giờ chiếu (hiện sau khi chọn rạp) ──
                  if (_selectedCinema != null) ...[
                    _buildStepHeader('5', 'Chọn giờ chiếu'),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: selectedCinemaData.timeSlots.map((time) {
                          final isSelected = time == _selectedTime;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedTime = time;
                                _selectedSeats.clear();
                              });
                              _loadBookedSeats();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.secondary
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                time,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],

                  // ── Bước 6: Chọn ghế (hiện sau khi chọn giờ) ──
                  if (_selectedTime != null) ...[
                    _buildStepHeader('6', 'Chọn ghế'),
                    // Màn hình chiếu
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          Container(
                            height: 5,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  AppColors.accentColor,
                                  Colors.transparent
                                ],
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'MÀN HÌNH',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.accentColor,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                    // Loading indicator khi đang tải ghế
                    if (_loadingSeats)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      // Sơ đồ ghế
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: _rows.map((row) {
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
                                          List.generate(_seatsPerRow, (i) {
                                        final seatId = '$row${i + 1}';
                                        final seatStatus = _bookedSeats[seatId];
                                        final isBooked = seatStatus != null;
                                        final isPending =
                                            seatStatus == 'pending';
                                        final isSelected =
                                            _selectedSeats.contains(seatId);

                                        Color bgColor;
                                        if (isPending) {
                                          bgColor = Colors.orange[700]!;
                                        } else if (isBooked) {
                                          bgColor = Colors.grey[700]!;
                                        } else if (isSelected) {
                                          bgColor = AppColors.secondary;
                                        } else {
                                          bgColor = AppColors.surface;
                                        }

                                        return GestureDetector(
                                          onTap: () => _toggleSeat(seatId),
                                          child: Container(
                                            width: 34,
                                            height: 28,
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 1),
                                            decoration: BoxDecoration(
                                              color: bgColor,
                                              borderRadius:
                                                  const BorderRadius.only(
                                                topLeft: Radius.circular(6),
                                                topRight: Radius.circular(6),
                                              ),
                                              border: (!isSelected && !isBooked)
                                                  ? Border.all(
                                                      color: Colors.grey[600]!,
                                                      width: 0.5)
                                                  : null,
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${i + 1}',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: isBooked
                                                      ? Colors.white70
                                                      : isSelected
                                                          ? Colors.white
                                                          : AppColors
                                                              .textSecondary,
                                                ),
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
                      ),
                      // Chú thích
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 20,
                          runSpacing: 8,
                          children: [
                            _legendItem(AppColors.surface, 'Trống'),
                            _legendItem(AppColors.secondary, 'Đã chọn'),
                            _legendItem(Colors.orange[700]!, 'Chờ xác nhận'),
                            _legendItem(Colors.grey[700]!, 'Đã đặt'),
                          ],
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Thanh dưới - tổng tiền và nút xác nhận
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              border:
                  Border(top: BorderSide(color: AppColors.surface, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_selectedSeats.length} ghế đã chọn',
                        style: AppTextStyles.bodyMedium,
                      ),
                      Text(
                        _formatPrice(totalPrice),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedSeats.isEmpty
                          ? Colors.grey[700]
                          : AppColors.secondary,
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _selectedSeats.isEmpty ? null : _confirmBooking,
                    child: const Text(
                      'Xác nhận đặt vé',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(String step, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                step,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(title, style: AppTextStyles.heading3),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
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
