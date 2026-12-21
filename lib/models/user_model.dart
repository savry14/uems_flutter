import '../services/api_config.dart';

/// Represents a registered university user (`users` table).
///
/// Never stores or exposes plain-text passwords.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.role = roleStudent,
    this.profilePicture,
    this.createdAt,
    this.updatedAt,
  });

  static const String roleStudent = 'student';
  static const String roleAdmin = 'admin';

  final int id;
  final String name;
  final String email;
  final String role;
  final String? profilePicture;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAdmin => role.trim().toLowerCase() == roleAdmin;
  bool get isStudent => !isAdmin;

  /// Human-readable role label for UI display.
  String get roleDisplay {
    if (isAdmin) return 'Admin';
    if (role.trim().isEmpty) return 'Student';
    final normalized = role.trim();
    return '${normalized[0].toUpperCase()}${normalized.substring(1).toLowerCase()}';
  }

  /// User initials for avatar fallback.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final parsedCreated = DateTime.tryParse(
      (json['created_at'] ?? json['createdAt'] ?? '').toString(),
    );
    final parsedUpdated = DateTime.tryParse(
      (json['updated_at'] ?? json['updatedAt'] ?? '').toString(),
    );
    final rawPicture =
        (json['profile_picture'] ?? json['profilePicture'])?.toString().trim();
    final resolvedPicture = (rawPicture == null || rawPicture.isEmpty)
        ? null
        : ApiConfig.resolveMediaUrl(rawPicture);

    return UserModel(
      id: _parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'student').toString(),
      profilePicture: resolvedPicture == null || resolvedPicture.isEmpty
          ? null
          : resolvedPicture,
      createdAt: parsedCreated?.toLocal(),
      updatedAt: parsedUpdated?.toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      if (profilePicture != null) 'profile_picture': profilePicture,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
    String? profilePicture,
    bool clearProfilePicture = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      profilePicture: clearProfilePicture
          ? null
          : (profilePicture ?? this.profilePicture),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.id == id &&
        other.name == name &&
        other.email == email &&
        other.role == role &&
        other.profilePicture == profilePicture &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    email,
    role,
    profilePicture,
    createdAt,
    updatedAt,
  );
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
