import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../../data/database_helper.dart';
import '../crypto_backup_service.dart';
import '../drive/google_drive_auth_service.dart';
import 'drive_sync_manager.dart';

/// 2-hour Smart Auto-Backup Scheduler for Desktop (modeled on P_and_L).
///
/// - Runs only on Desktop.
/// - Checks every 2 hours if data changed (via SHA-256 fingerprint) before uploading,
///   skipping duplicate uploads when nothing changed.
class AutoBackupScheduler {
  AutoBackupScheduler._();
  static final AutoBackupScheduler instance = AutoBackupScheduler._();

  static const Duration interval = Duration(hours: 2);
  Timer? _timer;
  String? _lastUploadedFingerprint;
  bool _isRunning = false;

  void start() {
    if (!GoogleDriveAuthService.isDesktop) return;
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => runIfChanged());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<bool> runIfChanged({bool force = false}) async {
    if (!GoogleDriveAuthService.isDesktop || _isRunning) return false;
    _isRunning = true;
    try {
      final signedIn = await GoogleDriveAuthService.instance.isSignedIn();
      if (!signedIn) return false;

      final rawJson = await DatabaseHelper.instance.exportBackupJson();
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      // Exclude volatile export timestamp from change detection
      final stableMap = Map<String, dynamic>.from(map)
        ..remove('backup_timestamp')
        ..remove('exported_at');
      final fp = CryptoBackupService.sha256Hex(stableMap.toString());

      if (!force && _lastUploadedFingerprint == fp) {
        return false; // No changes since last upload
      }

      await DriveSyncManager.instance.backupDesktopToDrive(mergeRemoteFirst: false);
      _lastUploadedFingerprint = fp;
      return true;
    } catch (e) {
      debugPrint('AutoBackupScheduler skipped/error: $e');
      return false;
    } finally {
      _isRunning = false;
    }
  }
}
