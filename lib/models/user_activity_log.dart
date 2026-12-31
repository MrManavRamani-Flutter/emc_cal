/// Types of general user activity events logged for Desktop Admin review.
enum ActivityEventType {
  loginSuccess('LOGIN_SUCCESS', 'Logged In'),
  heartbeatActive('HEARTBEAT_ACTIVE', 'Active'),
  exportReport('EXPORT_REPORT', 'Exported Report'),
  loginBlocked('LOGIN_BLOCKED', 'Blocked'),
  logout('LOGOUT', 'Logged Out');

  final String code;
  final String label;
  const ActivityEventType(this.code, this.label);

  static ActivityEventType fromCode(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    return ActivityEventType.values.firstWhere(
      (e) => e.code == upper,
      orElse: () => ActivityEventType.heartbeatActive,
    );
  }
}

/// Lightweight login & active-time audit record (visible only on Desktop).
class UserActivityLog {
  final String id;
  final String userId;
  final String displayName;
  final String roleCode;
  final ActivityEventType eventType;
  final DateTime loginAt;
  final DateTime lastActiveAt;
  final String deviceName;
  final String deviceId;
  final String platform;
  final String note;

  const UserActivityLog({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.roleCode,
    required this.eventType,
    required this.loginAt,
    required this.lastActiveAt,
    required this.deviceName,
    this.deviceId = '',
    required this.platform,
    this.note = '',
  });

  bool get isRecentlyActive =>
      eventType != ActivityEventType.logout &&
      eventType != ActivityEventType.loginBlocked &&
      DateTime.now().difference(lastActiveAt).inMinutes <= 15;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'displayName': displayName,
      'roleCode': roleCode,
      'eventType': eventType.code,
      'loginAt': loginAt.toIso8601String(),
      'lastActiveAt': lastActiveAt.toIso8601String(),
      'deviceName': deviceName,
      'deviceId': deviceId,
      'platform': platform,
      'note': note,
    };
  }

  factory UserActivityLog.fromMap(Map<String, dynamic> map) {
    final login = DateTime.tryParse(map['loginAt']?.toString() ?? '') ?? DateTime.now();
    final active = DateTime.tryParse(map['lastActiveAt']?.toString() ?? '') ?? login;
    return UserActivityLog(
      id: (map['id'] ?? '').toString(),
      userId: (map['userId'] ?? '').toString(),
      displayName: (map['displayName'] ?? '').toString(),
      roleCode: (map['roleCode'] ?? '').toString(),
      eventType: ActivityEventType.fromCode(map['eventType']?.toString()),
      loginAt: login,
      lastActiveAt: active,
      deviceName: (map['deviceName'] ?? '').toString(),
      deviceId: (map['deviceId'] ?? '').toString(),
      platform: (map['platform'] ?? '').toString(),
      note: (map['note'] ?? '').toString(),
    );
  }
}

