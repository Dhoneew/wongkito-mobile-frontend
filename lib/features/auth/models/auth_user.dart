class AuthUser {
  final String id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final String status;
  final String createdAt;

  const AuthUser({
    this.id = '',
    this.name = '',
    required this.username,
    required this.email,
    this.phone = '',
    this.status = 'Aktif',
    this.createdAt = '',
  });

  String get displayName => name.trim().isNotEmpty ? name.trim() : username;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      status: (json['status'] ?? 'Aktif').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'status': status,
        'createdAt': createdAt,
      };
}
