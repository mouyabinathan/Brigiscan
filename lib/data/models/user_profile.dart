/// Rôles utilisateur alignés sur la table `public.profiles` (§4.5).
enum UserRole {
  student,
  teacher,
  admin;

  static UserRole fromDb(String? value) {
    return switch (value) {
      'teacher' => UserRole.teacher,
      'admin' => UserRole.admin,
      _ => UserRole.student,
    };
  }

  String get dbValue => name;

  String get frenchLabel => switch (this) {
        UserRole.student => 'Étudiant',
        UserRole.teacher => 'Enseignant',
        UserRole.admin => 'Administrateur',
      };
}

/// Profil applicatif d'un utilisateur connecté (EF-113).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.role,
    this.email,
    this.avatarUrl,
  });

  final String id;
  final String displayName;
  final UserRole role;
  final String? email;
  final String? avatarUrl;

  bool get isTeacherOrAdmin =>
      role == UserRole.teacher || role == UserRole.admin;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email != null && email!.isNotEmpty
          ? email!.substring(0, 1).toUpperCase()
          : 'U';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  UserProfile copyWith({
    String? id,
    String? displayName,
    UserRole? role,
    String? email,
    String? avatarUrl,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json, {String? email}) {
    return UserProfile(
      id: (json['id'] as String?) ?? '',
      displayName: (json['display_name'] as String?)?.trim() ?? '',
      role: UserRole.fromDb(json['role'] as String?),
      email: email,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
