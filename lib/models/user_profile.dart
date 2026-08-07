class UserProfile {
  final String name;
  final String email;
  final String phone;
  final String? photoPath;

  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    this.photoPath,
  });

  static const empty = UserProfile(name: '', email: '', phone: '');

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  UserProfile copyWith({String? name, String? email, String? phone, String? photoPath}) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}
