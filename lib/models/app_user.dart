/// Roles supported across Desktop and Mobile.
enum UserRole {
  ownerAdmin('OWNER_ADMIN', 'Owner / Admin (Full)'),
  desktopOperator('DESKTOP_OPERATOR', 'Desktop Operator'),
  mobileViewer('MOBILE_VIEWER', 'Mobile Viewer (All Khatas)'),
  mobileKhataViewer('MOBILE_KHATA_VIEWER', 'Mobile Khata Viewer (Scoped)');

  final String code;
  final String label;
  const UserRole(this.code, this.label);

  bool get isAdmin => this == UserRole.ownerAdmin;
  bool get isDesktopRole => this == UserRole.ownerAdmin || this == UserRole.desktopOperator;
  bool get isMobileReadOnly => this == UserRole.mobileViewer || this == UserRole.mobileKhataViewer;

  static UserRole fromCode(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    return UserRole.values.firstWhere(
      (r) => r.code == upper,
      orElse: () => UserRole.mobileViewer,
    );
  }
}

/// Registered application user managed from Desktop Admin.
class AppUser {
  final String userId;
  final String username; // Phone or username (case-insensitive)
  final String displayName;
  final String passwordHash; // Salted SHA-256 hash
  final UserRole role;
  final List<String> allowedKhatas; // ['ALL'] or specific khata names
  final bool isActive;
  final String? boundDeviceId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppUser({
    required this.userId,
    required this.username,
    required this.displayName,
    required this.passwordHash,
    required this.role,
    this.allowedKhatas = const ['ALL'],
    this.isActive = true,
    this.boundDeviceId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasAllKhatas =>
      role == UserRole.ownerAdmin ||
      role == UserRole.mobileViewer ||
      allowedKhatas.isEmpty ||
      allowedKhatas.any((k) => k.trim().toUpperCase() == 'ALL');

  bool canViewKhata(String khata) {
    if (hasAllKhatas) return true;
    final target = khata.trim().toLowerCase();
    return allowedKhatas.any((k) => k.trim().toLowerCase() == target);
  }

  AppUser copyWith({
    String? username,
    String? displayName,
    String? passwordHash,
    UserRole? role,
    List<String>? allowedKhatas,
    bool? isActive,
    String? boundDeviceId,
    bool clearBoundDevice = false,
    DateTime? updatedAt,
  }) {
    return AppUser(
      userId: userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      allowedKhatas: allowedKhatas ?? this.allowedKhatas,
      isActive: isActive ?? this.isActive,
      boundDeviceId: clearBoundDevice ? null : (boundDeviceId ?? this.boundDeviceId),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'displayName': displayName,
      'passwordHash': passwordHash,
      'role': role.code,
      'allowedKhatas': allowedKhatas,
      'isActive': isActive,
      'boundDeviceId': boundDeviceId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final rawKhatas = map['allowedKhatas'];
    final khatas = rawKhatas is List
        ? rawKhatas.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
        : <String>['ALL'];
    return AppUser(
      userId: (map['userId'] ?? '').toString(),
      username: (map['username'] ?? '').toString(),
      displayName: (map['displayName'] ?? '').toString(),
      passwordHash: (map['passwordHash'] ?? '').toString(),
      role: UserRole.fromCode(map['role']?.toString()),
      allowedKhatas: khatas.isEmpty ? const ['ALL'] : khatas,
      isActive: map['isActive'] != false,
      boundDeviceId: map['boundDeviceId']?.toString(),
      createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

