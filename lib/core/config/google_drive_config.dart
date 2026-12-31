/// Google Drive OAuth & Sync Configuration for `emb_cal`.
///
/// Desktop credentials are injected at build time via `--dart-define`:
///   --dart-define=GOOGLE_DESKTOP_CLIENT_ID=...
///   --dart-define=GOOGLE_DESKTOP_CLIENT_SECRET=...
/// Mobile (Android/iOS) uses native Google Sign-In (`google_sign_in`).
class GoogleDriveConfig {
  GoogleDriveConfig._();

  static const String desktopClientId = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID');
  static const String desktopClientSecret = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_SECRET');

  static bool get isDesktopConfigured =>
      desktopClientId.trim().isNotEmpty && desktopClientSecret.trim().isNotEmpty;

  /// Non-sensitive scope: only accesses files created/opened by this app.
  static const List<String> scopes = <String>[
    'https://www.googleapis.com/auth/drive.file',
  ];

  static const String tokenStorageKey = 'emb_cal_gdrive_desktop_token_v1';
  static const String connectedFlagKey = 'emb_cal_gdrive_connected_v1';

  // Drive folder hierarchy (never deleted by app).
  static const String rootFolderName = 'EmbCal_Backups';
  static const String liveSyncFolder = 'LiveSync';
  static const String dailyFolder = 'Daily';
  static const String weeklyFolder = 'Weekly';
  static const String monthlyFolder = 'Monthly';
  static const String yearlyFolder = 'Yearly';
  static const String activityLogsFolder = 'ActivityLogs';

  // LiveSync filenames
  static const String latestBackupFile = 'emb_cal_latest.enc';
  static const String latestMetaFile = 'emb_cal_meta.json';
  static const String usersRegistryFile = 'emb_cal_users.enc';
}

