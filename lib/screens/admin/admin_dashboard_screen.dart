import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../utils/constants.dart';

/// Dashboard quản lý — thống kê tổng quan
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<Map<String, dynamic>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = DatabaseService.getAdminStats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.secondary));
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
                child: Text('Lỗi tải dữ liệu',
                    style: TextStyle(color: AppColors.textSecondary)));
          }

          final stats = snapshot.data!;
          final totalUsers = stats['totalUsers'] ?? 0;
          final totalBookings = stats['totalBookings'] ?? 0;
          final totalRevenue = (stats['totalRevenue'] ?? 0.0) as num;
          final recentBookings =
              List<Map<String, dynamic>>.from(stats['recentBookings'] ?? []);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Dashboard', style: AppTextStyles.heading1),
                const SizedBox(height: 24),

                // Stat cards
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _StatCard(
                      label: 'Khách hàng',
                      value: totalUsers.toString(),
                      icon: Icons.people,
                      color: Colors.blue,
                    ),
                    _StatCard(
                      label: 'Lượt đặt vé',
                      value: totalBookings.toString(),
                      icon: Icons.book_online,
                      color: Colors.orange,
                    ),
                    _StatCard(
                      label: 'Doanh thu',
                      value: _formatCurrency(totalRevenue.toDouble()),
                      icon: Icons.attach_money,
                      color: Colors.green,
                    ),
                  ],
                ),

                const SizedBox(height: 32),
                const Text('Đặt vé gần đây', style: AppTextStyles.heading2),
                const SizedBox(height: 12),

                if (recentBookings.isEmpty)
                  const Text('Chưa có đặt vé nào.',
                      style: AppTextStyles.bodyMedium)
                else
                  ...recentBookings.map((b) => _BookingTile(booking: b)),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatCurrency(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M ₫';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K ₫';
    }
    return '${amount.toStringAsFixed(0)} ₫';
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  final Map<String, dynamic> booking;
  const _BookingTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    final name = booking['user_name'] ?? booking['user_email'] ?? '';
    final movie = booking['movie_title'] ?? '';
    final price = (booking['total_price'] as num?)?.toDouble() ?? 0;
    final date = booking['date'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.confirmation_number,
              color: AppColors.secondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600)),
                Text('$name • $date',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Text(
            '${price.toStringAsFixed(0)} ₫',
            style: const TextStyle(
                color: Colors.green, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
