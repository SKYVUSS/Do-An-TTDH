/// Model chứa thông tin người dùng
class User {
  final String email;
  final String password;
  final String? name;
  final List<int> favoriteMovies;
  final String role; // 'customer' | 'admin'
  final bool isActive;

  bool get isAdmin => role == 'admin';

  User({
    required this.email,
    required this.password,
    this.name,
    this.favoriteMovies = const [],
    this.role = 'customer',
    this.isActive = true,
  });

  /// Tạo User từ JSON
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      name: json['name'],
      favoriteMovies: List<int>.from(json['favoriteMovies'] ?? []),
      role: json['role'] ?? 'customer',
      isActive: (json['isActive'] ?? 1) == 1,
    );
  }

  /// Chuyển User thành JSON
  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'name': name,
        'favoriteMovies': favoriteMovies,
        'role': role,
        'isActive': isActive ? 1 : 0,
      };
}
