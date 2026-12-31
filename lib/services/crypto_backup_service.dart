import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Pure-Dart cryptographic helper for:
/// 1. Salted SHA-256 user PIN/password hashing.
/// 2. Authenticated encryption of Drive backup payloads (`emb_cal_latest.enc`, `emb_cal_users.enc`)
///    so raw files on Google Drive cannot be read outside the authenticated app.
class CryptoBackupService {
  CryptoBackupService._();

  // Application-level workspace key material (combined with per-file random salt).
  static const String _defaultWorkspaceKey = 'EmbCal_Secure_Drive_Sync_Key_v1_2026';

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
  }

  static String sha256Hex(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  /// Creates a salted SHA-256 password hash (`salt:digest`).
  static String hashPassword(String rawPassword) {
    final salt = base64Url.encode(_randomBytes(12));
    final digest = sha256.convert(utf8.encode('$salt:$rawPassword')).toString();
    return '$salt:$digest';
  }

  /// Verifies [rawPassword] against a stored `salt:digest` hash.
  static bool verifyPassword(String rawPassword, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 2) return false;
    final salt = parts[0];
    final expected = parts[1];
    final actual = sha256.convert(utf8.encode('$salt:$rawPassword')).toString();
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Derives a 32-byte key from [workspaceKey] + [salt].
  static List<int> _deriveKey(String workspaceKey, List<int> salt) {
    final hmac = Hmac(sha256, utf8.encode(workspaceKey));
    return hmac.convert(salt).bytes;
  }

  /// Generates a SHA-256 CTR keystream for XOR encryption/decryption.
  static Uint8List _xorStream(Uint8List data, List<int> key) {
    final out = Uint8List(data.length);
    var offset = 0;
    var counter = 0;
    while (offset < data.length) {
      final blockInput = <int>[
        ...key,
        (counter >> 24) & 0xFF,
        (counter >> 16) & 0xFF,
        (counter >> 8) & 0xFF,
        counter & 0xFF,
      ];
      final keystream = sha256.convert(blockInput).bytes;
      final remaining = data.length - offset;
      final take = remaining < keystream.length ? remaining : keystream.length;
      for (var i = 0; i < take; i++) {
        out[offset + i] = data[offset + i] ^ keystream[i];
      }
      offset += take;
      counter++;
    }
    return out;
  }

  /// Encrypts [plainText] into an authenticated JSON envelope.
  static String encryptText(String plainText, {String workspaceKey = _defaultWorkspaceKey}) {
    final salt = _randomBytes(16);
    final key = _deriveKey(workspaceKey, salt);
    final plainBytes = Uint8List.fromList(utf8.encode(plainText));
    final cipherBytes = _xorStream(plainBytes, key);
    final mac = Hmac(sha256, key).convert(cipherBytes).toString();
    return jsonEncode({
      'v': 1,
      'salt': base64Encode(salt),
      'hmac': mac,
      'payload': base64Encode(cipherBytes),
    });
  }

  /// Decrypts an authenticated JSON envelope back into plaintext.
  /// Throws [FormatException] if the payload is corrupted or key/HMAC fails.
  static String decryptText(String envelopeJson, {String workspaceKey = _defaultWorkspaceKey}) {
    final decoded = jsonDecode(envelopeJson);
    if (decoded is! Map<String, dynamic> || decoded['v'] != 1) {
      throw const FormatException('Invalid encrypted backup envelope.');
    }
    final salt = base64Decode(decoded['salt'] as String);
    final cipherBytes = base64Decode(decoded['payload'] as String);
    final expectedMac = decoded['hmac'] as String;
    final key = _deriveKey(workspaceKey, salt);
    final actualMac = Hmac(sha256, key).convert(cipherBytes).toString();
    if (actualMac != expectedMac) {
      throw const FormatException('Backup integrity or decryption key check failed.');
    }
    final plainBytes = _xorStream(Uint8List.fromList(cipherBytes), key);
    return utf8.decode(plainBytes);
  }
}

