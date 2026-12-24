import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';
import 'package:intl/intl.dart';

/// Manages daily auto-backups with:
/// 1. Change detection (skips duplicate daily backup if database `data` payload is unchanged).
/// 2. Safe end-of-week consolidation: for completed past weeks, generates & verifies
///    a single `*_WeeklyBackup_<start>_to_<end>.json` file FIRST, and ONLY AFTER
///    verification removes the old daily auto-backup files for that week.
class BackupRetentionHelper {
  BackupRetentionHelper._();

  static final RegExp _legacyDailyRe = RegExp(r'^auto_backup_(\d{4}-\d{2}-\d{2})\.json$');
  static final RegExp _namedDailyRe = RegExp(r'_AutoBackup_(\d{2}-[A-Za-z]{3}-\d{4})_');
  static final DateFormat _dmyMon = DateFormat('dd-MMM-yyyy');

  /// Extracts the calendar date from an auto-backup filename, or returns `null`
  /// for manual backups and already-consolidated weekly backups.
  static DateTime? parseAutoBackupDate(String fileName) {
    if (fileName.contains('_WeeklyBackup_')) return null;
    final legacy = _legacyDailyRe.firstMatch(fileName);
    if (legacy != null) {
      return DateTime.tryParse(legacy.group(1)!);
    }
    final named = _namedDailyRe.firstMatch(fileName);
    if (named != null) {
      try {
        return _dmyMon.parseStrict(named.group(1)!);
      } catch (err) {
      debugPrint('[backup_retention_helper] $err');
        return null;
      }
    }
    return null;
  }

  /// Returns `true` if [newBackupJson] has the exact same `data` payload as the
  /// most recent valid `.json` backup file in [backupDir].
  static Future<bool> isUnchangedFromLatest(Directory backupDir, String newBackupJson) async {
    if (!await backupDir.exists()) return false;
    final files = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    if (files.isEmpty) return false;

    try {
      final newDecoded = jsonDecode(newBackupJson);
      final latestDecoded = jsonDecode(await files.first.readAsString());
      if (newDecoded is Map && latestDecoded is Map) {
        Map<String, dynamic> normalizePayload(Map root) {
          final inner = root['data'] is Map
              ? Map<String, dynamic>.from(root['data'] as Map)
              : Map<String, dynamic>.from(root);
          inner.remove('exported_at');
          inner.remove('backup_timestamp');
          inner.remove('exportedAt');
          inner.remove('mergedFromFiles');
          inner.remove('version');
          inner.remove('app');
          return inner;
        }

        final newData = jsonEncode(normalizePayload(newDecoded));
        final latestData = jsonEncode(normalizePayload(latestDecoded));
        return newData == latestData;
      }
    } catch (err) {
      debugPrint('[backup_retention_helper] $err');
      return false;
    }
    return false;
  }

  /// Consolidates completed past weeks' daily auto-backups into one weekly file per week.
  /// Always writes and verifies the new weekly file BEFORE deleting the week's old daily files.
  static Future<void> consolidateCompletedWeeks({
    required Directory backupDir,
    required String safeAppSlug,
    required DateTime now,
    int maxWeeklyFilesToKeep = 12,
  }) async {
    if (!await backupDir.exists()) return;

    final today = DateTime(now.year, now.month, now.day);
    final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));

    final allJsonFiles = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();

    final Map<DateTime, List<MapEntry<DateTime, File>>> weekGroups = {};

    for (final file in allJsonFiles) {
      final name = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : '';
      final fileDate = parseAutoBackupDate(name);
      if (fileDate == null) continue;
      final d = DateTime(fileDate.year, fileDate.month, fileDate.day);
      final weekStart = d.subtract(Duration(days: d.weekday - 1));
      // Only consolidate weeks that have already ended (strictly before current week's Monday)
      if (weekStart.isBefore(currentWeekStart)) {
        weekGroups.putIfAbsent(weekStart, () => []).add(MapEntry(d, file));
      }
    }

    for (final entry in weekGroups.entries) {
      final weekStart = entry.key;
      final weekEnd = weekStart.add(const Duration(days: 6));
      final items = entry.value
        ..sort((a, b) {
          final dc = b.key.compareTo(a.key);
          if (dc != 0) return dc;
          return b.value.lastModifiedSync().compareTo(a.value.lastModifiedSync());
        });
      if (items.isEmpty) continue;

      // Sort oldest -> newest so newer edits overwrite older ones for the same ID,
      // while unique records from earlier snapshots are preserved without duplicates.
      final chronological = items.reversed.toList();
      final merged = _smartMergeSnapshots(chronological);
      if (merged == null) continue;
      final validSnapshot = jsonEncode(merged);

      final startStr = _dmyMon.format(weekStart);
      final endStr = _dmyMon.format(weekEnd);
      final weeklyName = '${safeAppSlug}_WeeklyBackup_${startStr}_to_$endStr.json';
      final weeklyFile = File('${backupDir.path}${Platform.pathSeparator}$weeklyName');

      // Step 1: Write the consolidated weekly file FIRST (if not already written)
      if (!await weeklyFile.exists() || await weeklyFile.length() == 0) {
        await weeklyFile.writeAsString(validSnapshot, flush: true);
      }

      // Step 2: Verify the weekly file exists, is non-empty, and parses cleanly BEFORE deleting old files
      var verified = false;
      try {
        if (await weeklyFile.exists() && await weeklyFile.length() > 0) {
          final check = jsonDecode(await weeklyFile.readAsString());
          verified = check is Map;
        }
      } catch (err) {
      debugPrint('[backup_retention_helper] $err');
        verified = false;
      }

      if (verified) {
        for (final item in items) {
          if (item.value.path != weeklyFile.path && await item.value.exists()) {
            await item.value.delete();
          }
        }
      }
    }

    // Keep weekly backups bounded (default 12 weeks) without touching current week or manual backups
    final weeklyFiles = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('_WeeklyBackup_') && f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    if (weeklyFiles.length > maxWeeklyFilesToKeep) {
      for (final old in weeklyFiles.skip(maxWeeklyFilesToKeep)) {
        await old.delete();
      }
    }
  }

  /// Smartly merges multiple backup snapshots (ordered oldest -> newest):
  /// - Deduplicates rows with the same primary `id` (keeping the latest version)
  /// - Preserves any unique rows from earlier snapshots that might be missing in later ones
  /// - Deduplicates non-ID rows by canonical JSON
  static Map<String, dynamic>? _smartMergeSnapshots(List<MapEntry<DateTime, File>> chronological) {
    Map<String, dynamic>? baseEnvelope;
    final Map<String, Map<String, Map<String, dynamic>>> mergedTables = {};
    Map<String, dynamic>? latestSettings;
    bool hasWrappedData = false;

    for (final item in chronological) {
      try {
        final raw = item.value.readAsStringSync();
        final decoded = jsonDecode(raw);
        if (decoded is! Map) continue;
        final envelope = Map<String, dynamic>.from(decoded);
        baseEnvelope = envelope;

        final isWrapped = envelope['data'] is Map;
        if (isWrapped) hasWrappedData = true;
        final rawData = isWrapped ? (envelope['data'] as Map) : envelope;

        for (final tableEntry in rawData.entries) {
          final tableName = tableEntry.key.toString();
          final tableVal = tableEntry.value;
          if (tableName == 'settings' && tableVal is Map) {
            latestSettings = Map<String, dynamic>.from(tableVal);
            continue;
          }
          if (tableVal is! List) continue;

          final tableMap = mergedTables.putIfAbsent(tableName, () => <String, Map<String, dynamic>>{});
          for (final row in tableVal) {
            if (row is! Map) continue;
            final rowMap = Map<String, dynamic>.from(row);
            final rowKey = _rowUniqueKey(tableName, rowMap);
            tableMap[rowKey] = rowMap; // Newer snapshot updates existing key; unique keys stay preserved
          }
        }
      } catch (err) {
        debugPrint('[backup_retention_helper] $err');
        continue;
      }
    }

    if (baseEnvelope == null) return null;
    if (hasWrappedData) {
      final mergedMap = <String, dynamic>{
        for (final entry in mergedTables.entries) entry.key: entry.value.values.toList(),
      };
      if (latestSettings != null) mergedMap['settings'] = latestSettings;
      if (mergedMap.isNotEmpty) {
        baseEnvelope['data'] = mergedMap;
      }
    } else {
      for (final entry in mergedTables.entries) {
        baseEnvelope[entry.key] = entry.value.values.toList();
      }
      if (latestSettings != null) {
        baseEnvelope['settings'] = latestSettings;
      }
    }
    baseEnvelope['mergedFromFiles'] = chronological.length;
    return baseEnvelope;
  }

  static String _rowUniqueKey(String tableName, Map<String, dynamic> row) {
    if (tableName == 'settings') {
      return 'settings_singleton';
    }
    final id = row['id'];
    if (id != null) {
      return 'id:$id';
    }
    return 'json:${jsonEncode(row)}';
  }
}

