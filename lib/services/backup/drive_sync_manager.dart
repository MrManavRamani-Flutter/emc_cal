import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import '../../core/config/google_drive_config.dart';
import '../../data/database_helper.dart';
import '../../models/user_activity_log.dart';
import '../auth_service.dart';
import '../crypto_backup_service.dart';
import '../drive/google_drive_auth_service.dart';
import '../drive/google_drive_service.dart';

class DriveSyncStatus {
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? lastBackupTimestamp;
  final int lastRecordCount;
  final String? error;
  final bool isOfflineFallback;

  const DriveSyncStatus({
    this.isSyncing = false,
    this.lastSyncedAt,
    this.lastBackupTimestamp,
    this.lastRecordCount = 0,
    this.error,
    this.isOfflineFallback = false,
  });

  DriveSyncStatus copyWith({
    bool? isSyncing,
    DateTime? lastSyncedAt,
    String? lastBackupTimestamp,
    int? lastRecordCount,
    String? error,
    bool clearError = false,
    bool? isOfflineFallback,
  }) {
    return DriveSyncStatus(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastBackupTimestamp: lastBackupTimestamp ?? this.lastBackupTimestamp,
      lastRecordCount: lastRecordCount ?? this.lastRecordCount,
      error: clearError ? null : (error ?? this.error),
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
    );
  }
}

/// Coordinates:
/// - **Desktop**: Encrypted `LiveSync` upload + Daily / Weekly / Monthly / Yearly archives
///   (with optional intelligent merge of remote data, never deleting Drive files).
/// - **Mobile**: Fetch-only auto-restore on launch + Pull-to-Refresh + lightweight login/heartbeat logs.
class DriveSyncManager extends ChangeNotifier {
  DriveSyncManager._();
  static final DriveSyncManager instance = DriveSyncManager._();

  DriveSyncStatus _status = const DriveSyncStatus();
  String? _lastKnownChecksum;

  DriveSyncStatus get status => _status;

  Future<File> _localSyncMetaFile() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);
    return File(p.join(dir.path, 'emb_cal_last_sync_meta.json'));
  }

  Future<void> loadLocalSyncMeta() async {
    try {
      final f = await _localSyncMetaFile();
      if (await f.exists()) {
        final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        _lastKnownChecksum = map['checksum']?.toString();
        _status = _status.copyWith(
          lastSyncedAt: DateTime.tryParse(map['syncedAt']?.toString() ?? ''),
          lastBackupTimestamp: map['backupTimestamp']?.toString(),
          lastRecordCount: (map['recordCount'] as num?)?.toInt() ?? 0,
        );
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveLocalSyncMeta({
    required String checksum,
    required String backupTimestamp,
    required int recordCount,
  }) async {
    _lastKnownChecksum = checksum;
    final now = DateTime.now();
    _status = _status.copyWith(
      lastSyncedAt: now,
      lastBackupTimestamp: backupTimestamp,
      lastRecordCount: recordCount,
      clearError: true,
      isOfflineFallback: false,
    );
    try {
      final f = await _localSyncMetaFile();
      await f.writeAsString(
        jsonEncode({
          'checksum': checksum,
          'syncedAt': now.toIso8601String(),
          'backupTimestamp': backupTimestamp,
          'recordCount': recordCount,
        }),
        flush: true,
      );
    } catch (_) {}
    notifyListeners();
  }

  /// Computes ISO week number (1..53) for Weekly archive naming.
  static int _isoWeekNumber(DateTime date) {
    final dayOfYear = int.parse(DateFormat('D').format(date));
    return ((dayOfYear - date.weekday + 10) / 7).floor().clamp(1, 53);
  }

  /// **DESKTOP ONLY**: Generates full backup, optionally merges newer remote records,
  /// encrypts with AES-256, and uploads to:
  /// - `LiveSync/emb_cal_latest.enc` + `emb_cal_meta.json` + `emb_cal_users.enc`
  /// - `Daily/YYYY/MM/emb_cal_YYYY-MM-DD.enc`
  /// - `Weekly/YYYY/emb_cal_YYYY-Www.enc`
  /// - `Monthly/YYYY/emb_cal_YYYY-MM.enc`
  /// - `Yearly/emb_cal_YYYY.enc`
  Future<void> backupDesktopToDrive({bool mergeRemoteFirst = false}) async {
    if (!GoogleDriveAuthService.isDesktop) {
      throw StateError('Backup upload is restricted to Desktop only.');
    }
    _status = _status.copyWith(isSyncing: true, clearError: true);
    notifyListeners();

    try {
      final drive = GoogleDriveService.instance;

      // Optional smart merge: if remote snapshot exists, merge missing records into local DB first
      // so no data from another workstation is ever overwritten.
      if (mergeRemoteFirst) {
        final remoteEnc = await drive.downloadTextFileByName(
          folderSegments: const [GoogleDriveConfig.liveSyncFolder],
          fileName: GoogleDriveConfig.latestBackupFile,
        );
        if (remoteEnc != null && remoteEnc.trim().isNotEmpty) {
          final plain = CryptoBackupService.decryptText(remoteEnc);
          await DatabaseHelper.instance.restoreFromJson(plain, merge: true);
        }
      }

      final plainJson = await DatabaseHelper.instance.exportBackupJson();
      final backupMap = jsonDecode(plainJson) as Map<String, dynamic>;
      final checksum = CryptoBackupService.sha256Hex(plainJson);
      final encryptedPayload = CryptoBackupService.encryptText(plainJson);
      final now = DateTime.now();
      final recordsCount = (backupMap['production_records'] as List?)?.length ?? 0;

      final metaMap = {
        'backup_timestamp': now.toIso8601String(),
        'checksum': checksum,
        'record_count': recordsCount,
        'device': AuthService.instance.currentDeviceLabel,
      };

      // 1. LiveSync (Latest + Meta + Users)
      await drive.upsertTextFile(
        content: encryptedPayload,
        folderSegments: const [GoogleDriveConfig.liveSyncFolder],
        fileName: GoogleDriveConfig.latestBackupFile,
        mimeType: 'application/json',
      );
      await drive.upsertTextFile(
        content: jsonEncode(metaMap),
        folderSegments: const [GoogleDriveConfig.liveSyncFolder],
        fileName: GoogleDriveConfig.latestMetaFile,
      );
      await drive.upsertTextFile(
        content: AuthService.instance.exportEncryptedUsersPayload(),
        folderSegments: const [GoogleDriveConfig.liveSyncFolder],
        fileName: GoogleDriveConfig.usersRegistryFile,
      );

      // 2. Daily / Weekly / Monthly / Yearly Organized Archives (Non-destructive)
      final yyyy = DateFormat('yyyy').format(now);
      final mm = DateFormat('MM').format(now);
      final dd = DateFormat('yyyy-MM-dd').format(now);
      final ww = _isoWeekNumber(now).toString().padLeft(2, '0');

      await drive.upsertTextFile(
        content: encryptedPayload,
        folderSegments: [GoogleDriveConfig.dailyFolder, yyyy, mm],
        fileName: 'emb_cal_$dd.enc',
      );
      await drive.upsertTextFile(
        content: encryptedPayload,
        folderSegments: [GoogleDriveConfig.weeklyFolder, yyyy],
        fileName: 'emb_cal_${yyyy}_W$ww.enc',
      );
      await drive.upsertTextFile(
        content: encryptedPayload,
        folderSegments: [GoogleDriveConfig.monthlyFolder, yyyy],
        fileName: 'emb_cal_${yyyy}_$mm.enc',
      );
      await drive.upsertTextFile(
        content: encryptedPayload,
        folderSegments: [GoogleDriveConfig.yearlyFolder],
        fileName: 'emb_cal_$yyyy.enc',
      );

      await _saveLocalSyncMeta(
        checksum: checksum,
        backupTimestamp: now.toIso8601String(),
        recordCount: recordsCount,
      );
    } catch (e) {
      _status = _status.copyWith(isSyncing: false, error: e.toString());
      notifyListeners();
      rethrow;
    } finally {
      _status = _status.copyWith(isSyncing: false);
      notifyListeners();
    }
  }

  /// **DESKTOP ONLY**: Pulls all mobile user login & heartbeat logs from Drive `ActivityLogs/`.
  Future<void> pullActivityLogsOnDesktop() async {
    if (!GoogleDriveAuthService.isDesktop) return;
    try {
      final drive = GoogleDriveService.instance;
      final files = await drive.listFiles(const [GoogleDriveConfig.activityLogsFolder]);
      final merged = <UserActivityLog>[];
      for (final f in files) {
        if (!f.name.endsWith('.json')) continue;
        final raw = await drive.downloadTextFileById(f.id);
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              merged.add(UserActivityLog.fromMap(item));
            }
          }
        }
      }
      if (merged.isNotEmpty) {
        AuthService.instance.mergeRemoteActivityLogs(merged);
      }
    } catch (_) {}
  }

  /// **MOBILE (READ-ONLY)**: Auto-restores latest Drive backup & user registry into local cache.
  /// Returns `true` if new data was restored, `false` if already up to date.
  Future<bool> fetchAndRestoreOnMobile({bool force = false}) async {
    _status = _status.copyWith(isSyncing: true, clearError: true, isOfflineFallback: false);
    notifyListeners();

    try {
      final drive = GoogleDriveService.instance;

      // 1. Always fetch latest registered users & roles first (to enforce disables/role updates).
      final usersEnc = await drive.downloadTextFileByName(
        folderSegments: const [GoogleDriveConfig.liveSyncFolder],
        fileName: GoogleDriveConfig.usersRegistryFile,
      );
      if (usersEnc != null && usersEnc.trim().isNotEmpty) {
        await AuthService.instance.importEncryptedUsersPayload(usersEnc);
      }

      // 2. Check metadata to avoid redundant downloads unless force == true.
      final metaRaw = await drive.downloadTextFileByName(
        folderSegments: const [GoogleDriveConfig.liveSyncFolder],
        fileName: GoogleDriveConfig.latestMetaFile,
      );
      String remoteChecksum = '';
      String remoteTimestamp = DateTime.now().toIso8601String();
      int remoteCount = 0;

      if (metaRaw != null && metaRaw.trim().isNotEmpty) {
        final meta = jsonDecode(metaRaw) as Map<String, dynamic>;
        remoteChecksum = meta['checksum']?.toString() ?? '';
        remoteTimestamp = meta['backup_timestamp']?.toString() ?? remoteTimestamp;
        remoteCount = (meta['record_count'] as num?)?.toInt() ?? 0;

        if (!force && remoteChecksum.isNotEmpty && remoteChecksum == _lastKnownChecksum) {
          _status = _status.copyWith(
            isSyncing: false,
            lastSyncedAt: DateTime.now(),
            lastBackupTimestamp: remoteTimestamp,
            lastRecordCount: remoteCount,
          );
          notifyListeners();
          return false;
        }
      }

      // 3. Download & decrypt latest snapshot, then restore locally.
      final encPayload = await drive.downloadTextFileByName(
        folderSegments: const [GoogleDriveConfig.liveSyncFolder],
        fileName: GoogleDriveConfig.latestBackupFile,
      );
      if (encPayload == null || encPayload.trim().isEmpty) {
        _status = _status.copyWith(isSyncing: false, error: 'No Desktop backup found on Drive yet.');
        notifyListeners();
        return false;
      }

      final plainJson = CryptoBackupService.decryptText(encPayload);
      final map = jsonDecode(plainJson) as Map<String, dynamic>;
      await DatabaseHelper.instance.restoreFromJson(plainJson, merge: false);

      final count = (map['production_records'] as List?)?.length ?? remoteCount;
      await _saveLocalSyncMeta(
        checksum: remoteChecksum.isNotEmpty
            ? remoteChecksum
            : CryptoBackupService.sha256Hex(plainJson),
        backupTimestamp: remoteTimestamp,
        recordCount: count,
      );
      return true;
    } catch (e) {
      _status = _status.copyWith(
        isSyncing: false,
        isOfflineFallback: true,
        error: e.toString(),
      );
      notifyListeners();
      return false;
    } finally {
      _status = _status.copyWith(isSyncing: false);
      notifyListeners();
    }
  }

  /// **MOBILE**: Uploads ONLY general login/active-time metadata for the current user.
  Future<void> pushUserActivityHeartbeat({
    ActivityEventType eventType = ActivityEventType.heartbeatActive,
    String note = '',
  }) async {
    final user = AuthService.instance.currentUser;
    if (user == null) return;
    try {
      await AuthService.instance.recordHeartbeat(eventType: eventType, note: note);
      final userLogs = AuthService.instance.activityLogs
          .where((l) => l.userId == user.userId)
          .take(50)
          .map((l) => l.toMap())
          .toList();
      await GoogleDriveService.instance.upsertTextFile(
        content: jsonEncode(userLogs),
        folderSegments: const [GoogleDriveConfig.activityLogsFolder],
        fileName: 'activity_${user.userId}.json',
      );
    } catch (_) {
      // Non-blocking: offline activity stays cached locally.
    }
  }
}
