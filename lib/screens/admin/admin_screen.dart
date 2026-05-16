import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/auth_service.dart';
import 'admin_dashboard_screen.dart';
import 'admin_movies_screen.dart';
import 'admin_users_screen.dart';
import 'admin_bookings_screen.dart';
import 'admin_showtimes_screen.dart';
import 'admin_movie_requests_screen.dart';

/// Màn hình chính của quản lý (shell + navigation)
class AdminApp extends StatefulWidget {
  final VoidCallback onLogout;
  const AdminApp({Key? key, required this.onLogout}) : super(key: key);

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  int _selectedIndex = 0;

  final _screens = const [
    AdminDashboardScreen(),
    AdminMoviesScreen(),
    AdminShowtimesScreen(),
    AdminMovieRequestsScreen(),
    AdminUsersScreen(),
    AdminBookingsScreen(),
  ];

  final _destinations = const [
    (icon: Icons.dashboard, label: 'Dashboard'),
    (icon: Icons.movie, label: 'Phim'),
    (icon: Icons.schedule, label: 'Lịch chiếu'),
    (icon: Icons.campaign, label: 'Đề xuất'),
    (icon: Icons.people, label: 'Người dùng'),
    (icon: Icons.book_online, label: 'Đặt vé'),
  ];

  Future<void> _logout() async {
    await AuthService.logout();
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 600;

    if (isWide) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            // Sidebar
            NavigationRail(
              backgroundColor: AppColors.primary,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              selectedIconTheme:
                  const IconThemeData(color: AppColors.secondary),
              selectedLabelTextStyle: const TextStyle(
                  color: AppColors.secondary, fontWeight: FontWeight.bold),
              unselectedIconTheme:
                  const IconThemeData(color: AppColors.textSecondary),
              unselectedLabelTextStyle:
                  const TextStyle(color: AppColors.textSecondary),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    const Icon(Icons.admin_panel_settings,
                        color: AppColors.secondary, size: 32),
                    const SizedBox(height: 4),
                    const Text('Admin',
                        style: TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ],
                ),
              ),
              trailing: IconButton(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: AppColors.textSecondary),
                tooltip: 'Đăng xuất',
              ),
              destinations: _destinations
                  .map((d) => NavigationRailDestination(
                        icon: Icon(d.icon),
                        label: Text(d.label),
                      ))
                  .toList(),
            ),
            const VerticalDivider(
                thickness: 1, width: 1, color: Color(0xFF2A2A2A)),
            Expanded(child: _screens[_selectedIndex]),
          ],
        ),
      );
    }

    // Mobile: bottom nav
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Quản lý',
            style: TextStyle(
                color: AppColors.secondary, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: AppColors.textSecondary)),
        ],
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppColors.primary,
        currentIndex: _selectedIndex,
        selectedItemColor: AppColors.secondary,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _selectedIndex = i),
        items: _destinations
            .map((d) =>
                BottomNavigationBarItem(icon: Icon(d.icon), label: d.label))
            .toList(),
      ),
    );
  }
}
