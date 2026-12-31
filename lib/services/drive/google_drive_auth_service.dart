import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/google_drive_config.dart';

/// Platform-aware Google Drive OAuth 2.0 Auth Service (modeled on P_and_L).
///
/// - Windows & macOS: Loopback OAuth 2.0 Desktop flow (`googleapis_auth`),
///   refresh token persisted in secure storage / fallback file.
/// - Android & iOS: Native `google_sign_in` plugin with `drive.file` scope.
class GoogleDriveAuthService extends ChangeNotifier {
  GoogleDriveAuthService._();
  static final GoogleDriveAuthService instance = GoogleDriveAuthService._();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final GoogleSignIn _mobileGoogleSignIn = GoogleSignIn(
    scopes: GoogleDriveConfig.scopes,
  );

  AutoRefreshingAuthClient? _desktopClient;
  String? _connectedEmail;

  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  String? get connectedEmail => _connectedEmail;

  Future<File> _tokenFallbackFile() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);
    return File(p.join(dir.path, 'emb_cal_gdrive_token.json'));
  }

  Future<File> _metaLocalFile() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);
    return File(p.join(dir.path, 'emb_cal_gdrive_conn.json'));
  }

  Future<void> _saveConnectionMeta(bool connected, {String? email}) async {
    try {
      final f = await _metaLocalFile();
      await f.writeAsString(
        jsonEncode({'connected': connected, 'email': email ?? _connectedEmail ?? ''}),
        flush: true,
      );
    } catch (_) {}
  }

  Future<bool> hasPersistedConnection() async {
    if (isDesktop) {
      final raw = await _readDesktopToken();
      return raw != null && raw.isNotEmpty;
    }
    try {
      if (await _mobileGoogleSignIn.isSignedIn()) return true;
      final f = await _metaLocalFile();
      if (await f.exists()) {
        final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        _connectedEmail = map['email']?.toString();
        return map['connected'] == true;
      }
    } catch (_) {}
    return false;
  }

  Future<String?> _readDesktopToken() async {
    try {
      final raw = await _secureStorage.read(key: GoogleDriveConfig.tokenStorageKey);
      if (raw != null && raw.isNotEmpty) return raw;
    } catch (_) {}
    try {
      final f = await _tokenFallbackFile();
      if (await f.exists()) {
        final content = await f.readAsString();
        if (content.trim().isNotEmpty) return content;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeDesktopToken(String value) async {
    var savedSecurely = false;
    try {
      await _secureStorage.write(key: GoogleDriveConfig.tokenStorageKey, value: value);
      savedSecurely = true;
    } catch (_) {}
    if (!savedSecurely) {
      final f = await _tokenFallbackFile();
      await f.writeAsString(value, flush: true);
    }
  }

  Future<void> _deleteDesktopToken() async {
    try {
      await _secureStorage.delete(key: GoogleDriveConfig.tokenStorageKey);
    } catch (_) {}
    try {
      final f = await _tokenFallbackFile();
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<bool> isSignedIn() async {
    if (isDesktop) {
      final raw = await _readDesktopToken();
      return raw != null && raw.isNotEmpty;
    }
    return _mobileGoogleSignIn.isSignedIn();
  }

  /// Connects Google Drive interactively and returns true if successful.
  Future<bool> connectInteractive() async {
    await getAuthenticatedClient(interactive: true);
    await _saveConnectionMeta(true, email: _connectedEmail);
    notifyListeners();
    return true;
  }

  Future<http.Client> getAuthenticatedClient({bool interactive = false}) async {
    if (isDesktop) {
      return _getDesktopClient(interactive: interactive);
    }
    return _getMobileClient(interactive: interactive);
  }

  Future<http.Client> _getDesktopClient({required bool interactive}) async {
    if (_desktopClient != null) return _desktopClient!;

    if (!GoogleDriveConfig.isDesktopConfigured) {
      throw StateError(
        'Google Desktop OAuth Client ID is not configured. '
        'Pass --dart-define=GOOGLE_DESKTOP_CLIENT_ID and GOOGLE_DESKTOP_CLIENT_SECRET.',
      );
    }

    final clientId = ClientId(
      GoogleDriveConfig.desktopClientId,
      GoogleDriveConfig.desktopClientSecret,
    );

    final savedJson = await _readDesktopToken();
    if (savedJson != null && savedJson.isNotEmpty) {
      final map = jsonDecode(savedJson) as Map<String, dynamic>;
      final creds = AccessCredentials.fromJson(map);
      _desktopClient = autoRefreshingClient(clientId, creds, http.Client());
      _listenAndPersistDesktopTokens(_desktopClient!);
      return _desktopClient!;
    }

    if (!interactive) {
      throw StateError('Google Drive is not connected yet.');
    }

    _desktopClient = await clientViaUserConsent(
      clientId,
      GoogleDriveConfig.scopes,
      (url) async {
        final uri = Uri.parse(url);
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          throw StateError('Could not open browser for Google Sign-In.');
        }
      },
    );
    await _writeDesktopToken(jsonEncode(_desktopClient!.credentials.toJson()));
    _listenAndPersistDesktopTokens(_desktopClient!);
    await _saveConnectionMeta(true);
    notifyListeners();
    return _desktopClient!;
  }

  void _listenAndPersistDesktopTokens(AutoRefreshingAuthClient client) {
    client.credentialUpdates.listen((creds) async {
      try {
        await _writeDesktopToken(jsonEncode(creds.toJson()));
      } catch (_) {}
    });
  }

  Future<http.Client> _getMobileClient({required bool interactive}) async {
    var account = _mobileGoogleSignIn.currentUser ??
        await _mobileGoogleSignIn.signInSilently();

    if (account == null && interactive) {
      account = await _mobileGoogleSignIn.signIn();
    }
    if (account == null) {
      throw StateError('Google Drive sign-in cancelled or not connected.');
    }
    _connectedEmail = account.email;
    await _saveConnectionMeta(true, email: account.email);
    final authHeaders = await account.authHeaders;
    return _GoogleAuthHttpClient(authHeaders);
  }

  Future<void> signOut() async {
    if (isDesktop) {
      _desktopClient?.close();
      _desktopClient = null;
      await _deleteDesktopToken();
    } else {
      try {
        await _mobileGoogleSignIn.signOut();
      } catch (_) {}
    }
    _connectedEmail = null;
    await _saveConnectionMeta(false, email: '');
    notifyListeners();
  }
}

class _GoogleAuthHttpClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  _GoogleAuthHttpClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
