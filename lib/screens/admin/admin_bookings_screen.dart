import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../services/database_service.dart';
import '../../utils/constants.dart';

/// Màn hình quản lý đặt vé
class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({Key? key}) : super(key: key);

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  late Future<List<Booking>> _bookingsFuture;

  @override
  void initState() {
    super.initState();
    _bookingsFuture = DatabaseService.getAllBookings();
  }

  void _refresh() {
    setState(() {
      _bookingsFuture = DatabaseService.getAllBookings();
    });
  }

  Future<void> _confirm(String id) async {
    await DatabaseService.confirmBooking(id);
    _refresh();
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xác nhận xóa',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Bạn có chắc muốn xóa đặt vé này?',
            style: TextStyle(color: AppColors.textSecondary)),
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
    if (confirm == true) {
      await DatabaseService.deleteBooking(id);
      _refresh();
    }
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
            Row(
              children: [
                const Text('Đặt vé', style: AppTextStyles.heading1),
                const Spacer(),
                IconButton(
                  onPressed: _refresh,
                  icon:
                      const Icon(Icons.refresh, color: AppColors.textSecondary),
                  tooltip: 'Làm mới',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Booking>>(
                future: _bookingsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.secondary));
                  }
                  final bookings = snapshot.data ?? [];
                  if (bookings.isEmpty) {
                    return const Center(
                        child: Text('Chưa có đặt vé nào.',
                            style: AppTextStyles.bodyMedium));
                  }
                  return ListView.separated(
                    itemCount: bookings.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Color(0xFF2A2A2A), height: 1),
                    itemBuilder: (context, i) => _BookingAdminTile(
                      booking: bookings[i],
                      onDelete: () => _delete(bookings[i].id),
                      onConfirm: bookings[i].isPending
                          ? () => _confirm(bookings[i].id)
                          : null,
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

class _BookingAdminTile extends StatelessWidget {
  final Booking booking;
  final VoidCallback onDelete;
  final VoidCallback? onConfirm;

  const _BookingAdminTile({
    required this.booking,
    required this.onDelete,
    this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = booking.isPending;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isPending
              ? Colors.orange.withOpacity(0.15)
              : AppColors.secondary.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.confirmation_number,
            color: isPending ? Colors.orange : AppColors.secondary, size: 20),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              booking.movieTitle,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w600),
            ),
          ),
          if (isPending)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Chờ xác nhận',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            )
          else
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Đã xác nhận',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${booking.userEmail} • ${booking.cinema}',
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          Text(
            '${booking.date} ${booking.time} • Ghế: ${booking.seats.join(", ")}',
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${booking.totalPrice.toStringAsFixed(0)} ₫',
                style: const TextStyle(
                    color: Colors.green, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          if (onConfirm != null) ...[
            const SizedBox(width: 4),
            IconButton(
              onPressed: onConfirm,
              icon: const Icon(Icons.check_circle_outline,
                  color: Colors.orange, size: 22),
              tooltip: 'Xác nhận đặt vé',
            ),
          ],
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            tooltip: 'Xóa đặt vé',
          ),
        ],
      ),
    );
  }
}
