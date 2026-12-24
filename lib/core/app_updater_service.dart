import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'app_theme.dart';
import 'app_version.dart';

class AppUpdateInfo {
  final String tagName;
  final String version;
  final String releaseNotes;
  final String? downloadUrl;
  final String? assetName;
  final String htmlUrl;

  const AppUpdateInfo({
    required this.tagName,
    required this.version,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.assetName,
    required this.htmlUrl,
  });
}

/// Checks GitHub Releases for newer desktop builds and launches 1-click installer downloads.
class AppUpdaterService {
  AppUpdaterService._();

  static const String _latestReleaseApi =
      'https://api.github.com/repos/MrManavRamani-Flutter/emc_cal/releases/latest';

  /// Compares semantic versions (e.g. `v1.5.1` > `1.5.0`).
  static bool isNewerVersion(String remoteTag, String currentVersion) {
    List<int> parseParts(String raw) {
      final cleaned = raw.trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '').split('+').first;
      return cleaned.split('.').map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0).toList();
    }

    final r = parseParts(remoteTag);
    final c = parseParts(currentVersion);
    final len = r.length > c.length ? r.length : c.length;
    for (int i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (rv > cv) return true;
      if (rv < cv) return false;
    }
    return false;
  }

  /// Returns [AppUpdateInfo] if a newer release exists on GitHub, or `null` if up-to-date/offline.
  static Future<AppUpdateInfo?> checkForUpdate() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await client.getUrl(Uri.parse(_latestReleaseApi));
      req.headers.set(HttpHeaders.userAgentHeader, 'All-Over-Task/${AppVersion.version}');
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;

      final body = await utf8.decodeStream(res);
      final data = jsonDecode(body);
      if (data is! Map<String, dynamic>) return null;

      final tag = (data['tag_name'] ?? '').toString();
      if (tag.isEmpty || !isNewerVersion(tag, AppVersion.version)) return null;

      final assets = (data['assets'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? const [];
      String? downloadUrl;
      String? assetName;
      for (final a in assets) {
        final name = (a['name'] ?? '').toString();
        final lower = name.toLowerCase();
        if (Platform.isMacOS && (lower.endsWith('.dmg') || lower.endsWith('.zip'))) {
          downloadUrl = a['browser_download_url']?.toString();
          assetName = name;
          if (lower.endsWith('.dmg')) break;
        } else if (Platform.isWindows && lower.endsWith('.exe')) {
          downloadUrl = a['browser_download_url']?.toString();
          assetName = name;
          if (lower.contains('setup')) break;
        }
      }

      return AppUpdateInfo(
        tagName: tag,
        version: tag.replaceFirst(RegExp(r'^v', caseSensitive: false), ''),
        releaseNotes: (data['body'] ?? '').toString().trim(),
        downloadUrl: downloadUrl,
        assetName: assetName,
        htmlUrl: (data['html_url'] ?? 'https://github.com/MrManavRamani-Flutter/emc_cal/releases').toString(),
      );
    } catch (err) {
      debugPrint('[app_updater_service] $err');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads the OS installer asset and opens it for 1-click installation.
  static Future<String?> downloadAndLaunchInstaller(
    AppUpdateInfo info, {
    void Function(double progress)? onProgress,
  }) async {
    final url = info.downloadUrl;
    if (url == null || url.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'All-Over-Task/${AppVersion.version}');
      final res = await req.close();
      if (res.statusCode != 200) return null;

      final dir = await getDownloadsDirectory() ?? await getTemporaryDirectory();
      final safeName = info.assetName ?? 'AllOverTask_${info.version}.${Platform.isMacOS ? 'dmg' : 'exe'}';
      final file = File('${dir.path}${Platform.pathSeparator}$safeName');
      IOSink? sink;
      try {
        sink = file.openWrite();
        final total = res.contentLength;
        int received = 0;
        await for (final chunk in res) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0 && onProgress != null) {
            onProgress((received / total).clamp(0.0, 1.0));
          }
        }
        await sink.flush();
      } finally {
        await sink?.close();
      }

      if (Platform.isMacOS) {
        await Process.run('open', [file.path]);
      } else if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', file.path]);
      }
      return file.path;
    } catch (err) {
      debugPrint('[app_updater_service] $err');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Shows a clean update dialog with release notes and 1-click Download & Install.
  static Future<void> showUpdateDialog(BuildContext context, AppUpdateInfo info) async {
    double progress = 0.0;
    bool downloading = false;
    String? error;

    await showDialog<void>(
      context: context,
      barrierDismissible: !downloading,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final accent = Theme.of(ctx).colorScheme.primary;
          return PopScope(
            canPop: !downloading,
            child: AlertDialog(
            title: Row(
              children: [
                Icon(Icons.system_update_alt_rounded, color: accent),
                const SizedBox(width: 8),
                Text('Update Available: ${info.tagName}'),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current: ${AppVersion.display}  →  Latest: ${info.tagName}',
                    style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textSecondary(ctx)),
                  ),
                  if (info.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 160),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle(ctx),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.border(ctx)),
                      ),
                      child: SingleChildScrollView(
                        child: Text(info.releaseNotes, style: const TextStyle(fontSize: AppTheme.fontMd)),
                      ),
                    ),
                  ],
                  if (downloading) ...[
                    const SizedBox(height: 14),
                    LinearProgressIndicator(value: progress > 0 ? progress : null),
                    const SizedBox(height: 6),
                    Text(
                      progress > 0 ? 'Downloading ${(progress * 100).toStringAsFixed(0)}%...' : 'Starting download...',
                      style: const TextStyle(fontSize: AppTheme.fontSmPlus),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!, style: const TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.dangerRed)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: downloading ? null : () => Navigator.pop(ctx),
                child: const Text('Later'),
              ),
              ElevatedButton.icon(
                onPressed: downloading || info.downloadUrl == null
                    ? null
                    : () async {
                        setDialogState(() {
                          downloading = true;
                          error = null;
                        });
                        final saved = await downloadAndLaunchInstaller(
                          info,
                          onProgress: (p) {
                            if (ctx.mounted) setDialogState(() => progress = p);
                          },
                        );
                        if (!ctx.mounted) return;
                        if (saved != null) {
                          Navigator.pop(ctx);
                        } else {
                          setDialogState(() {
                            downloading = false;
                            error = 'Download failed. Please check your internet connection.';
                          });
                        }
                      },
                icon: const Icon(Icons.download_rounded, size: 16),
                label: Text(info.downloadUrl == null ? 'No Installer Asset' : 'Download & Install'),
              ),
            ],
            ),
          );
        },
      ),
    );
  }
}

