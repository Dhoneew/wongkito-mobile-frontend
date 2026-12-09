class Profile {
  final String name;
  final String description;
  final String username;
  final String email;
  final String phone;

  const Profile({
    required this.name,
    required this.description,
    this.username = '',
    this.email = '',
    this.phone = '',
  });

  Profile copyWith({
    String? name,
    String? description,
    String? username,
    String? email,
    String? phone,
  }) {
    return Profile(
      name: name ?? this.name,
      description: description ?? this.description,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }
}
