import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_user.dart';
import '../models/user_activity_log.dart';
import 'crypto_backup_service.dart';

class AuthResult {
  final bool success;
  final AppUser? user;
  final String message;

  const AuthResult({required this.success, this.user, required this.message});
}

/// Manages registered users, role-based access, device binding, and login/active-time audit logs.
///
/// - Mobile sessions are kept in memory only (never auto-logged-in across app restarts),
///   so closing and reopening the app always requires login once Drive is connected.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  final List<AppUser> _users = <AppUser>[];
  final List<UserActivityLog> _activityLogs = <UserActivityLog>[];
  AppUser? _currentUser;
  DateTime? _currentLoginAt;
  String? _localDeviceId;

  List<AppUser> get users => List.unmodifiable(_users);
  List<UserActivityLog> get activityLogs => List.unmodifiable(_activityLogs);
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<Directory> _authDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'emb_cal_auth'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<String> getOrCreateDeviceId() async {
    if (_localDeviceId != null && _localDeviceId!.isNotEmpty) return _localDeviceId!;
    try {
      final dir = await _authDir();
      final f = File(p.join(dir.path, 'device_id.txt'));
      if (await f.exists()) {
        final raw = (await f.readAsString()).trim();
        if (raw.isNotEmpty) {
          _localDeviceId = raw;
          return raw;
        }
      }
      final created = '${Platform.operatingSystem}_${DateTime.now().millisecondsSinceEpoch}';
      await f.writeAsString(created, flush: true);
      _localDeviceId = created;
      return created;
    } catch (_) {
      return '${Platform.operatingSystem}_local';
    }
  }

  String get currentDeviceLabel {
    try {
      return '${Platform.localHostname} (${Platform.operatingSystem})';
    } catch (_) {
      return Platform.operatingSystem;
    }
  }

  Future<void> loadLocalCache() async {
    try {
      final dir = await _authDir();
      final usersFile = File(p.join(dir.path, 'users.enc'));
      if (await usersFile.exists()) {
        final plain = CryptoBackupService.decryptText(await usersFile.readAsString());
        final list = (jsonDecode(plain) as List).cast<Map<String, dynamic>>();
        _users
          ..clear()
          ..addAll(list.map(AppUser.fromMap));
      }
      final logsFile = File(p.join(dir.path, 'activity_logs.json'));
      if (await logsFile.exists()) {
        final list = (jsonDecode(await logsFile.readAsString()) as List).cast<Map<String, dynamic>>();
        _activityLogs
          ..clear()
          ..addAll(list.map(UserActivityLog.fromMap));
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _saveUsersCache() async {
    try {
      final dir = await _authDir();
      final enc = CryptoBackupService.encryptText(
        jsonEncode(_users.map((u) => u.toMap()).toList()),
      );
      await File(p.join(dir.path, 'users.enc')).writeAsString(enc, flush: true);
    } catch (_) {}
  }

  Future<void> _saveLogsCache() async {
    try {
      final dir = await _authDir();
      final trimmed = _activityLogs.take(500).map((l) => l.toMap()).toList();
      await File(p.join(dir.path, 'activity_logs.json')).writeAsString(jsonEncode(trimmed), flush: true);
    } catch (_) {}
  }

  /// Exports encrypted user registry JSON for Drive upload (Desktop Admin only).
  String exportEncryptedUsersPayload() {
    return CryptoBackupService.encryptText(
      jsonEncode(_users.map((u) => u.toMap()).toList()),
    );
  }

  /// Imports encrypted user registry fetched from Drive.
  Future<void> importEncryptedUsersPayload(String encryptedPayload) async {
    final plain = CryptoBackupService.decryptText(encryptedPayload);
    final list = (jsonDecode(plain) as List).cast<Map<String, dynamic>>();
    _users
      ..clear()
      ..addAll(list.map(AppUser.fromMap));
    await _saveUsersCache();

    // If current logged-in user was disabled or deleted remotely, force logout.
    if (_currentUser != null) {
      final updated = _users.where((u) => u.userId == _currentUser!.userId).firstOrNull;
      if (updated == null || !updated.isActive) {
        _currentUser = null;
      } else {
        _currentUser = updated;
      }
    }
    notifyListeners();
  }

  void mergeRemoteActivityLogs(List<UserActivityLog> remoteLogs) {
    final byId = <String, UserActivityLog>{
      for (final l in _activityLogs) l.id: l,
    };
    var usersUpdated = false;
    for (final l in remoteLogs) {
      byId[l.id] = l;
      if (l.eventType == ActivityEventType.loginSuccess && l.deviceId.isNotEmpty) {
        final uIdx = _users.indexWhere((u) => u.userId == l.userId);
        if (uIdx >= 0) {
          final u = _users[uIdx];
          if (u.boundDeviceId == null || u.boundDeviceId!.isEmpty) {
            _users[uIdx] = u.copyWith(boundDeviceId: l.deviceId, updatedAt: DateTime.now());
            usersUpdated = true;
          }
        }
      }
    }
    if (usersUpdated) {
      _saveUsersCache();
    }
    final sorted = byId.values.toList()
      ..sort((a, b) => b.lastActiveAt.compareTo(a.lastActiveAt));
    _activityLogs
      ..clear()
      ..addAll(sorted.take(500));
    _saveLogsCache();
    notifyListeners();
  }

  Future<AppUser> upsertUser({
    String? existingUserId,
    required String username,
    required String displayName,
    String? newPassword,
    required UserRole role,
    List<String> allowedKhatas = const ['ALL'],
    bool isActive = true,
    bool clearBoundDevice = false,
  }) async {
    final normalizedUser = username.trim().toLowerCase();
    if (normalizedUser.isEmpty) {
      throw ArgumentError('Username cannot be empty.');
    }
    final duplicate = _users.any(
      (u) => u.userId != existingUserId && u.username.trim().toLowerCase() == normalizedUser,
    );
    if (duplicate) {
      throw ArgumentError('Username "$username" already exists.');
    }

    final now = DateTime.now();
    final idx = existingUserId == null
        ? -1
        : _users.indexWhere((u) => u.userId == existingUserId);

    late AppUser saved;
    if (idx >= 0) {
      final prev = _users[idx];
      saved = prev.copyWith(
        username: username.trim(),
        displayName: displayName.trim(),
        passwordHash: (newPassword != null && newPassword.trim().isNotEmpty)
            ? CryptoBackupService.hashPassword(newPassword.trim())
            : prev.passwordHash,
        role: role,
        allowedKhatas: allowedKhatas,
        isActive: isActive,
        clearBoundDevice: clearBoundDevice,
        updatedAt: now,
      );
      _users[idx] = saved;
    } else {
      final uid = 'USR-${now.millisecondsSinceEpoch}';
      saved = AppUser(
        userId: uid,
        username: username.trim(),
        displayName: displayName.trim(),
        passwordHash: CryptoBackupService.hashPassword((newPassword ?? '1234').trim()),
        role: role,
        allowedKhatas: allowedKhatas,
        isActive: isActive,
        createdAt: now,
        updatedAt: now,
      );
      _users.add(saved);
    }
    await _saveUsersCache();
    notifyListeners();
    return saved;
  }

  Future<AuthResult> login({
    required String username,
    required String password,
    bool isMobilePlatform = false,
    bool enforceDeviceLock = false,
  }) async {
    final key = username.trim().toLowerCase();
    final userIdx = _users.indexWhere((u) => u.username.trim().toLowerCase() == key);
    final now = DateTime.now();

    if (userIdx < 0) {
      final blocked = _makeLog(
        userId: 'UNKNOWN',
        displayName: username.trim(),
        roleCode: 'UNKNOWN',
        eventType: ActivityEventType.loginBlocked,
        loginAt: now,
        note: 'Unregistered user attempt',
      );
      await _recordLog(blocked);
      return const AuthResult(success: false, message: 'User not registered. Contact Admin.');
    }

    var user = _users[userIdx];
    if (!user.isActive) {
      await _recordLog(_makeLog(
        userId: user.userId,
        displayName: user.displayName,
        roleCode: user.role.code,
        eventType: ActivityEventType.loginBlocked,
        loginAt: now,
        note: 'Account disabled by Admin',
      ));
      return const AuthResult(success: false, message: 'Account is disabled by Admin.');
    }

    if (!CryptoBackupService.verifyPassword(password.trim(), user.passwordHash)) {
      await _recordLog(_makeLog(
        userId: user.userId,
        displayName: user.displayName,
        roleCode: user.role.code,
        eventType: ActivityEventType.loginBlocked,
        loginAt: now,
        note: 'Wrong PIN / Password',
      ));
      return const AuthResult(success: false, message: 'Incorrect PIN / Password.');
    }

    if (isMobilePlatform && user.role.isDesktopRole && !user.role.isAdmin) {
      return const AuthResult(
        success: false,
        message: 'This account is restricted to Desktop only.',
      );
    }

    if (enforceDeviceLock && isMobilePlatform) {
      final devId = await getOrCreateDeviceId();
      if (user.boundDeviceId != null &&
          user.boundDeviceId!.isNotEmpty &&
          user.boundDeviceId != devId) {
        await _recordLog(_makeLog(
          userId: user.userId,
          displayName: user.displayName,
          roleCode: user.role.code,
          eventType: ActivityEventType.loginBlocked,
          loginAt: now,
          note: 'Bound to another device',
        ));
        return const AuthResult(
          success: false,
          message: 'Account is locked to another phone. Ask Admin to unbind.',
        );
      }
      if (user.boundDeviceId == null || user.boundDeviceId!.isEmpty) {
        user = user.copyWith(boundDeviceId: devId, updatedAt: now);
        _users[userIdx] = user;
        await _saveUsersCache();
      }
    }

    _currentUser = user;
    _currentLoginAt = now;
    await _recordLog(_makeLog(
      userId: user.userId,
      displayName: user.displayName,
      roleCode: user.role.code,
      eventType: ActivityEventType.loginSuccess,
      loginAt: now,
    ));
    notifyListeners();
    return AuthResult(success: true, user: user, message: 'Welcome, ${user.displayName}');
  }

  Future<UserActivityLog?> recordHeartbeat({
    ActivityEventType eventType = ActivityEventType.heartbeatActive,
    String note = '',
  }) async {
    final user = _currentUser;
    if (user == null) return null;
    final log = _makeLog(
      userId: user.userId,
      displayName: user.displayName,
      roleCode: user.role.code,
      eventType: eventType,
      loginAt: _currentLoginAt ?? DateTime.now(),
      note: note,
    );
    await _recordLog(log);
    return log;
  }

  Future<void> logout() async {
    if (_currentUser != null) {
      await recordHeartbeat(eventType: ActivityEventType.logout);
    }
    _currentUser = null;
    _currentLoginAt = null;
    notifyListeners();
  }

  UserActivityLog _makeLog({
    required String userId,
    required String displayName,
    required String roleCode,
    required ActivityEventType eventType,
    required DateTime loginAt,
    String note = '',
  }) {
    final now = DateTime.now();
    return UserActivityLog(
      id: '${userId}_${now.microsecondsSinceEpoch}',
      userId: userId,
      displayName: displayName,
      roleCode: roleCode,
      eventType: eventType,
      loginAt: loginAt,
      lastActiveAt: now,
      deviceName: currentDeviceLabel,
      deviceId: _localDeviceId ?? '',
      platform: Platform.operatingSystem,
      note: note,
    );
  }

  Future<void> _recordLog(UserActivityLog log) async {
    _activityLogs.insert(0, log);
    if (_activityLogs.length > 500) {
      _activityLogs.removeRange(500, _activityLogs.length);
    }
    await _saveLogsCache();
    notifyListeners();
  }
}

