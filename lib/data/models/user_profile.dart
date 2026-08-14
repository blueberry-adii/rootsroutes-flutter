enum UserRole { traveler, guide, admin }

UserRole userRoleFromString(String? value) {
  switch (value) {
    case 'guide':
      return UserRole.guide;
    case 'admin':
      return UserRole.admin;
    default:
      return UserRole.traveler;
  }
}

String userRoleToString(UserRole role) => role.name;

class UserProfile {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? avatarUrl;
  final String? phone;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.avatarUrl,
    this.phone,
    required this.createdAt,
  });

  UserProfile copyWith({
    String? name,
    UserRole? role,
    String? avatarUrl,
    String? phone,
  }) =>
      UserProfile(
        id: id,
        email: email,
        name: name ?? this.name,
        role: role ?? this.role,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        phone: phone ?? this.phone,
        createdAt: createdAt,
      );

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as String,
        email: map['email'] as String? ?? '',
        name: map['name'] as String? ?? 'Traveler',
        role: userRoleFromString(map['role'] as String?),
        avatarUrl: map['avatar_url'] as String?,
        phone: map['phone'] as String?,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
            DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'name': name,
        'role': userRoleToString(role),
        'avatar_url': avatarUrl,
        'phone': phone,
        'created_at': createdAt.toIso8601String(),
      };
}
