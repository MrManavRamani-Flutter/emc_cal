import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:googleapis/drive/v3.dart' as drive;

import '../../core/config/google_drive_config.dart';
import 'google_drive_auth_service.dart';

class DriveRemoteFile {
  final String id;
  final String name;
  final int sizeBytes;
  final DateTime? modifiedTime;

  const DriveRemoteFile({
    required this.id,
    required this.name,
    required this.sizeBytes,
    this.modifiedTime,
  });
}

/// Google Drive API v3 Service for `emb_cal`.
///
/// - Organizes backups into `LiveSync/`, `Daily/YYYY/MM/`, `Weekly/YYYY/`,
///   `Monthly/YYYY/`, `Yearly/`, and `ActivityLogs/`.
/// - Intentionally provides NO delete methods: Drive archives cannot be deleted
///   from Desktop or Mobile.
class GoogleDriveService {
  GoogleDriveService._();
  static final GoogleDriveService instance = GoogleDriveService._();

  static const String _folderMime = 'application/vnd.google-apps.folder';
  static const Duration _apiTimeout = Duration(seconds: 25);

  final Map<String, String> _folderCache = <String, String>{};

  void clearFolderCache() => _folderCache.clear();

  Future<T> _withRetry<T>(Future<T> Function() fn) async {
    const delays = [Duration(milliseconds: 600), Duration(milliseconds: 1500)];
    for (var attempt = 0; attempt <= delays.length; attempt++) {
      try {
        return await fn().timeout(_apiTimeout);
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final isTransient = e is SocketException ||
            e is TimeoutException ||
            msg.contains('429') ||
            msg.contains('500') ||
            msg.contains('502') ||
            msg.contains('503') ||
            msg.contains('connection reset');
        if (!isTransient || attempt == delays.length) rethrow;
        await Future<void>.delayed(delays[attempt]);
      }
    }
    throw StateError('Unreachable retry exit');
  }

  Future<drive.DriveApi> _api({bool interactive = false}) async {
    final client = await GoogleDriveAuthService.instance
        .getAuthenticatedClient(interactive: interactive);
    return drive.DriveApi(client);
  }

  Future<String> ensureFolder(String name, {String? parentId, bool interactive = false}) async {
    final cacheKey = '${parentId ?? "root"}|$name';
    final cached = _folderCache[cacheKey];
    if (cached != null) return cached;

    final api = await _api(interactive: interactive);
    final parentQuery = parentId == null ? "'root' in parents" : "'$parentId' in parents";
    final q = "mimeType = '$_folderMime' and name = '${name.replaceAll("'", "\\'")}' and $parentQuery and trashed = false";

    final existing = await _withRetry(
      () => api.files.list(q: q, $fields: 'files(id, name)', spaces: 'drive'),
    );
    if (existing.files != null && existing.files!.isNotEmpty) {
      final id = existing.files!.first.id!;
      _folderCache[cacheKey] = id;
      return id;
    }

    final meta = drive.File()
      ..name = name
      ..mimeType = _folderMime
      ..parents = parentId == null ? null : [parentId];

    final created = await _withRetry(() => api.files.create(meta, $fields: 'id'));
    _folderCache[cacheKey] = created.id!;
    return created.id!;
  }

  Future<String> ensureBackupPath(List<String> segments, {bool interactive = false}) async {
    var currentId = await ensureFolder(
      GoogleDriveConfig.rootFolderName,
      interactive: interactive,
    );
    for (final seg in segments) {
      currentId = await ensureFolder(seg, parentId: currentId, interactive: interactive);
    }
    return currentId;
  }

  /// Uploads or updates a text/JSON file in [folderSegments] without deleting any other files.
  Future<drive.File> upsertTextFile({
    required String content,
    required List<String> folderSegments,
    required String fileName,
    String mimeType = 'application/json',
  }) async {
    final api = await _api(interactive: false);
    final folderId = await ensureBackupPath(folderSegments);
    final bytes = utf8.encode(content);
    final media = drive.Media(Stream.value(bytes), bytes.length, contentType: mimeType);

    final q = "name = '${fileName.replaceAll("'", "\\'")}' and '$folderId' in parents and trashed = false";
    final existing = await _withRetry(
      () => api.files.list(q: q, $fields: 'files(id, name)', spaces: 'drive'),
    );

    if (existing.files != null && existing.files!.isNotEmpty) {
      final fileId = existing.files!.first.id!;
      final meta = drive.File()..name = fileName;
      return _withRetry(
        () => api.files.update(meta, fileId, uploadMedia: media, $fields: 'id, name, size, modifiedTime'),
      );
    }

    final meta = drive.File()
      ..name = fileName
      ..parents = [folderId];
    return _withRetry(
      () => api.files.create(meta, uploadMedia: media, $fields: 'id, name, size, modifiedTime'),
    );
  }

  Future<List<DriveRemoteFile>> listFiles(List<String> folderSegments) async {
    final api = await _api(interactive: false);
    final folderId = await ensureBackupPath(folderSegments);
    final q = "'$folderId' in parents and trashed = false and mimeType != '$_folderMime'";
    final res = await _withRetry(
      () => api.files.list(
        q: q,
        orderBy: 'modifiedTime desc',
        pageSize: 100,
        $fields: 'files(id, name, size, modifiedTime)',
        spaces: 'drive',
      ),
    );
    return (res.files ?? const <drive.File>[])
        .map(
          (f) => DriveRemoteFile(
            id: f.id ?? '',
            name: f.name ?? '',
            sizeBytes: int.tryParse(f.size ?? '0') ?? 0,
            modifiedTime: f.modifiedTime?.toLocal(),
          ),
        )
        .toList();
  }

  Future<String?> downloadTextFileByName({
    required List<String> folderSegments,
    required String fileName,
  }) async {
    final api = await _api(interactive: false);
    final folderId = await ensureBackupPath(folderSegments);
    final q = "name = '${fileName.replaceAll("'", "\\'")}' and '$folderId' in parents and trashed = false";
    final res = await _withRetry(
      () => api.files.list(q: q, $fields: 'files(id, name)', spaces: 'drive'),
    );
    if (res.files == null || res.files!.isEmpty) return null;
    final fileId = res.files!.first.id!;
    return downloadTextFileById(fileId);
  }

  Future<String> downloadTextFileById(String fileId) async {
    final api = await _api(interactive: false);
    final media = await _withRetry(
      () => api.files.get(fileId, downloadOptions: drive.DownloadOptions.fullMedia),
    ) as drive.Media;
    final chunks = <int>[];
    await for (final chunk in media.stream) {
      chunks.addAll(chunk);
    }
    return utf8.decode(chunks);
  }
}

