import 'package:flutter/material.dart';
import '../../models/user.dart';
import '../../services/database_service.dart';
import '../../utils/constants.dart';

/// Màn hình quản lý người dùng
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({Key? key}) : super(key: key);

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<User>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = DatabaseService.getAllUsers();
  }

  void _refresh() =>
      setState(() => _usersFuture = DatabaseService.getAllUsers());

  Future<void> _toggleActive(User user) async {
    if (user.isAdmin) return; // không khóa admin
    try {
      await DatabaseService.toggleUserActive(user.email);
      _refresh();
    } catch (_) {}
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
                const Text('Người dùng', style: AppTextStyles.heading1),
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
              child: FutureBuilder<List<User>>(
                future: _usersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.secondary));
                  }
                  final users = snapshot.data ?? [];
                  if (users.isEmpty) {
                    return const Center(
                        child: Text('Không có người dùng',
                            style: AppTextStyles.bodyMedium));
                  }
                  return ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Color(0xFF2A2A2A), height: 1),
                    itemBuilder: (context, i) {
                      final user = users[i];
                      return _UserTile(
                          user: user, onToggle: () => _toggleActive(user));
                    },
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

class _UserTile extends StatelessWidget {
  final User user;
  final VoidCallback onToggle;

  const _UserTile({required this.user, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: user.isAdmin ? AppColors.secondary : AppColors.surface,
        child: Icon(
          user.isAdmin ? Icons.admin_panel_settings : Icons.person,
          color: user.isAdmin ? Colors.white : AppColors.textSecondary,
          size: 20,
        ),
      ),
      title: Text(
        user.name ?? user.email,
        style: TextStyle(
          color:
              user.isActive ? AppColors.textPrimary : AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          decoration: user.isActive ? null : TextDecoration.lineThrough,
        ),
      ),
      subtitle: Text(
        user.email,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Badge role
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: user.isAdmin
                  ? AppColors.secondary.withOpacity(0.2)
                  : Colors.blue.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: user.isAdmin ? AppColors.secondary : Colors.blue,
                width: 1,
              ),
            ),
            child: Text(
              user.isAdmin ? 'Admin' : 'Khách',
              style: TextStyle(
                color: user.isAdmin ? AppColors.secondary : Colors.blue,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (!user.isAdmin) ...[
            const SizedBox(width: 8),
            // Toggle lock button
            Tooltip(
              message: user.isActive ? 'Khóa tài khoản' : 'Mở khóa tài khoản',
              child: IconButton(
                onPressed: onToggle,
                icon: Icon(
                  user.isActive ? Icons.lock_open : Icons.lock,
                  color: user.isActive ? Colors.green : Colors.red,
                  size: 20,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
