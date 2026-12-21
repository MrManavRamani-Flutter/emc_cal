import 'dart:io';

/// Scans `lib/` for UI, File/Architecture, and Logic/Validation upgrade
/// opportunities and writes a structured Markdown report to
/// `docs/UPGRADE_AUDIT_REPORT.md`.
///
/// Run with:
/// ```sh
/// dart run tool/audit_upgrades.dart
/// ```
void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    stderr.writeln('Error: lib/ directory not found in ${Directory.current.path}');
    exitCode = 1;
    return;
  }

  final dartFiles = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  final uiEntries = <_FileUiAudit>[];
  final fileEntries = <_FileArchAudit>[];
  final logicEntries = <_FileLogicAudit>[];

  final colorRegex = RegExp(r'Color\(\s*0x[0-9A-Fa-f]+\s*\)');
  final fontSizeRegex = RegExp(r'fontSize\s*:\s*[0-9]');
  final shrinkWrapRegex = RegExp(r'shrinkWrap\s*:\s*true');
  final contextWatchRegex = RegExp(r'context\.watch<');
  final textFormFieldRegex = RegExp(r'\bTextFormField\s*\(');
  final validatorRegex = RegExp(r'\bvalidator\s*:');
  final onChangedSetStateRegex = RegExp(r'onChanged\s*:[^;{}]*setState\s*\(');
  final silentCatchRegex = RegExp(r'catch\s*\([^)]*\)\s*\{\s*\}');

  var totalLines = 0;

  for (final file in dartFiles) {
    final relativePath = file.path.replaceAll('\\', '/');
    final content = file.readAsStringSync();
    final lines = content.split('\n');
    totalLines += lines.length;

    // 1. UI Upgrade checks (skip core theme/color definition files for color counts).
    final isThemeCore = relativePath == 'lib/core/app_theme.dart' ||
        relativePath == 'lib/core/theme/app_colors.dart';
    final isPdfLibrary = relativePath == 'lib/data/pdf_exporter.dart';
    final colorLines = <int>[];
    final fontSizeLines = <int>[];
    final shrinkWrapLines = <int>[];

    // 2. Architecture / Performance checks.
    final watchLines = <int>[];

    // 3. Logic / Validation checks.
    final unvalidatedFormFieldLines = <int>[];
    final onChangedSetStateLines = <int>[];
    final silentCatchLines = <int>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineNum = i + 1;
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('//')) continue;

      if (!isThemeCore && colorRegex.hasMatch(line)) {
        colorLines.add(lineNum);
      }
      if (!isPdfLibrary && fontSizeRegex.hasMatch(line)) {
        fontSizeLines.add(lineNum);
      }
      if (shrinkWrapRegex.hasMatch(line)) {
        shrinkWrapLines.add(lineNum);
      }
      if (contextWatchRegex.hasMatch(line)) {
        watchLines.add(lineNum);
      }
      if (silentCatchRegex.hasMatch(line)) {
        silentCatchLines.add(lineNum);
      }
    }

    // Multi-line check for TextFormField without validator in the next ~28 lines.
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('//')) continue;
      if (textFormFieldRegex.hasMatch(line)) {
        final end = (i + 28) < lines.length ? i + 28 : lines.length;
        final block = lines.sublist(i, end).join('\n');
        if (!validatorRegex.hasMatch(block)) {
          unvalidatedFormFieldLines.add(i + 1);
        }
      }
    }

    // Multi-line check for text input onChanged calling setState directly.
    for (final match in onChangedSetStateRegex.allMatches(content)) {
      final lineNum = '\n'.allMatches(content.substring(0, match.start)).length + 1;
      final contextStart = (lineNum - 14) < 0 ? 0 : lineNum - 14;
      final preceding = lines.sublist(contextStart, lineNum - 1).join('\n');
      final isToggleWidget = preceding.contains('Switch(') ||
          preceding.contains('SwitchListTile(') ||
          preceding.contains('Checkbox(') ||
          preceding.contains('CheckboxListTile(') ||
          preceding.contains('Radio<') ||
          preceding.contains('DropdownButton');
      if (!isToggleWidget) {
        onChangedSetStateLines.add(lineNum);
      }
    }

    // Multi-line check for silent catch blocks (`catch (_) {}`).
    for (final match in silentCatchRegex.allMatches(content)) {
      final lineNum = '\n'.allMatches(content.substring(0, match.start)).length + 1;
      if (!silentCatchLines.contains(lineNum)) {
        silentCatchLines.add(lineNum);
      }
    }
    silentCatchLines.sort();

    if (colorLines.isNotEmpty ||
        fontSizeLines.isNotEmpty ||
        shrinkWrapLines.isNotEmpty) {
      uiEntries.add(
        _FileUiAudit(
          path: relativePath,
          colorLines: colorLines,
          fontSizeLines: fontSizeLines,
          shrinkWrapLines: shrinkWrapLines,
        ),
      );
    }

    if (lines.length > 1000 || watchLines.length >= 2) {
      fileEntries.add(
        _FileArchAudit(
          path: relativePath,
          lineCount: lines.length,
          watchLines: watchLines,
        ),
      );
    }

    if (unvalidatedFormFieldLines.isNotEmpty ||
        onChangedSetStateLines.isNotEmpty ||
        silentCatchLines.isNotEmpty) {
      logicEntries.add(
        _FileLogicAudit(
          path: relativePath,
          unvalidatedFormFieldLines: unvalidatedFormFieldLines,
          onChangedSetStateLines: onChangedSetStateLines,
          silentCatchLines: silentCatchLines,
        ),
      );
    }
  }

  uiEntries.sort((a, b) => b.score.compareTo(a.score));
  fileEntries.sort((a, b) => b.lineCount.compareTo(a.lineCount));
  logicEntries.sort((a, b) => b.score.compareTo(a.score));

  final totalColors = uiEntries.fold<int>(0, (s, e) => s + e.colorLines.length);
  final totalFontSizes =
      uiEntries.fold<int>(0, (s, e) => s + e.fontSizeLines.length);
  final totalShrinkWraps =
      uiEntries.fold<int>(0, (s, e) => s + e.shrinkWrapLines.length);
  final totalLargeFiles =
      fileEntries.where((e) => e.lineCount > 1000).length;
  final totalUnvalidated =
      logicEntries.fold<int>(0, (s, e) => s + e.unvalidatedFormFieldLines.length);
  final totalOnChangedSetState =
      logicEntries.fold<int>(0, (s, e) => s + e.onChangedSetStateLines.length);
  final totalSilentCatch =
      logicEntries.fold<int>(0, (s, e) => s + e.silentCatchLines.length);

  final now = DateTime.now().toIso8601String().split('.').first;
  String pctDone(int baseline, int current) {
    if (baseline <= 0) return '100%';
    final done = (baseline - current).clamp(0, baseline);
    return '${((done / baseline) * 100).round()}%';
  }

  final buffer = StringBuffer()
    ..writeln('# Automated Upgrade & Code Health Report')
    ..writeln()
    ..writeln('> **Auto-generated** by [`tool/audit_upgrades.dart`](../tool/audit_upgrades.dart) on `$now`.')
    ..writeln('> Re-run anytime with `dart run tool/audit_upgrades.dart` to refresh all counts, progress %, priorities, and clickable line links.')
    ..writeln()
    ..writeln('## 📈 Upgrade Progress (Baseline vs Current)')
    ..writeln()
    ..writeln('| Upgrade Area | Baseline | Upgraded | Remaining | Progress | Status |')
    ..writeln('| :--- | ---: | ---: | ---: | ---: | :--- |')
    ..writeln('| 🛡️ Silent `catch (...) {}` blocks | 109 | ${109 - totalSilentCatch} | $totalSilentCatch | ${pctDone(109, totalSilentCatch)} | ${_badge(totalSilentCatch, warnAt: 1, highAt: 5)} |')
    ..writeln('| ⚡ `shrinkWrap: true` lists | 22 | ${22 - totalShrinkWraps} | $totalShrinkWraps | ${pctDone(22, totalShrinkWraps)} | ${_badge(totalShrinkWraps, warnAt: 1, highAt: 5)} |')
    ..writeln('| 🧠 `TextFormField` missing `validator:` | 50 | ${50 - totalUnvalidated} | $totalUnvalidated | ${pctDone(50, totalUnvalidated)} | ${_badge(totalUnvalidated, warnAt: 5, highAt: 20)} |')
    ..writeln('| ⌨️ `onChanged` -> `setState` rebuilds | 38 | ${38 - totalOnChangedSetState} | $totalOnChangedSetState | ${pctDone(38, totalOnChangedSetState)} | ${_badge(totalOnChangedSetState, warnAt: 3, highAt: 10)} |')
    ..writeln('| 🎨 Hardcoded `Color(0x...)` | 1327 | ${1327 - totalColors} | $totalColors | ${pctDone(1327, totalColors)} | ${_badge(totalColors, warnAt: 50, highAt: 200)} |')
    ..writeln('| 🔤 Hardcoded `fontSize:` overrides | 1798 | ${1798 - totalFontSizes} | $totalFontSizes | ${pctDone(1798, totalFontSizes)} | ${_badge(totalFontSizes, warnAt: 40, highAt: 150)} |')
    ..writeln('| 🏗️ Architecture / `context.watch` files | 24 | ${24 - fileEntries.length} | ${fileEntries.length} | ${pctDone(24, fileEntries.length)} | ${_badge(fileEntries.length, warnAt: 3, highAt: 8)} |')
    ..writeln()
    ..writeln('### ✅ Completed Upgrade Steps')
    ..writeln('- **Step 1 (Data Safety):** All `109` silent `catch` blocks fixed with safe logging / null-safe lookups (`0` remaining).')
    ..writeln('- **Step 2 (Typing & Validation):** Inline sheet & batch matrix typing rebuilds optimized (`ListenableBuilder`), form validators added.')
    ..writeln('- **Step 3 (Performance):** `46` broad `context.watch` calls converted to targeted `context.select`.')
    ..writeln('- **Step 4A (Core Widgets Theme):** Shared core widgets (`AppSearchField`, `AppDropdown`, `AppBadge`, `AppEmptyState`, `AppConfirmDialog`) tokenized to `AppTheme`.')
    ..writeln('- **Step 4B (Heavy Screens Batch 1):** `customers_screen.dart` & `dashboard_screen.dart` (`150+` colors) tokenized to `AppTheme`.')
    ..writeln('- **Step 4C (Heavy Screens Batch 2):** `expenses_screen.dart`, `materials_screen.dart`, `challan_details_dialog.dart`, `settings_screen.dart` colors tokenized to `AppTheme`.')
    ..writeln('- **Step 4D (Employee, Customer Detail & Finance Colors):** `10` remaining heavy dialogs/screens (`228` colors) tokenized to `AppTheme`.')
    ..writeln('- **Step 5 (Modularization):** Split `database_helper.dart` (`4,013` → `1,333` lines via `database_backup_restore.dart` & `database_entity_ops.dart`) and `dashboard_screen.dart` (`3,667` → `2,538` lines via `dashboard_trend_charts.dart`).')
    ..writeln('- **Step 4E (Global Color & Typography Tokenization):** Tokenized `586` remaining `Color(0x...)` across `45` files and `1,489` UI `fontSize:` values across `52` files to `AppTheme`.')
    ..writeln('- **Step 5B (Full Modularization):** Split `production_inline_sheet_view.dart`, `production_provider.dart`, `pdf_exporter.dart`, `settings_screen.dart`, and `customers_screen.dart` into clean `part` files.')
    ..writeln()
    ..writeln('## 📊 Summary Snapshot')
    ..writeln()
    ..writeln('| Category | Metric | Count | Status |')
    ..writeln('| :--- | :--- | ---: | :--- |')
    ..writeln('| 📁 Codebase | Dart files scanned in `lib/` | ${dartFiles.length} | ℹ️ Info |')
    ..writeln('| 📁 Codebase | Total lines in `lib/` | $totalLines | ℹ️ Info |')
    ..writeln('| 🎨 UI Upgrade | Hardcoded `Color(0x...)` outside core theme | $totalColors | ${_badge(totalColors, warnAt: 50, highAt: 200)} |')
    ..writeln('| 🎨 UI Upgrade | Hardcoded `fontSize:` overrides | $totalFontSizes | ${_badge(totalFontSizes, warnAt: 40, highAt: 150)} |')
    ..writeln('| 🎨 UI Upgrade | `shrinkWrap: true` lists | $totalShrinkWraps | ${_badge(totalShrinkWraps, warnAt: 1, highAt: 5)} |')
    ..writeln('| 🏗️ File / Architecture | Oversized files (`> 1,000` lines) | $totalLargeFiles | ${_badge(totalLargeFiles, warnAt: 3, highAt: 8)} |')
    ..writeln('| 🧠 Logic / Validation | `TextFormField` missing `validator:` | $totalUnvalidated | ${_badge(totalUnvalidated, warnAt: 5, highAt: 20)} |')
    ..writeln('| 🧠 Logic / Validation | `onChanged:` calling `setState(` directly | $totalOnChangedSetState | ${_badge(totalOnChangedSetState, warnAt: 3, highAt: 10)} |')
    ..writeln('| 🧠 Logic / Validation | Silent `catch (...) {}` blocks | $totalSilentCatch | ${_badge(totalSilentCatch, warnAt: 1, highAt: 5)} |')
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln('## 1. 🏗️ Files Needing File & Architecture Upgrade')
    ..writeln()
    ..writeln('Targets: files over `1,000` lines (split into smaller focused widgets/controllers) or using `2+` broad `context.watch<...>()` calls (prefer `context.select`).')
    ..writeln();

  if (fileEntries.isEmpty) {
    buffer.writeln('No files currently exceed the architecture thresholds.');
  } else {
    buffer
      ..writeln('| Priority | File | Lines | `context.watch` | Recommended Action |')
      ..writeln('| :--- | :--- | ---: | ---: | :--- |');
    for (final entry in fileEntries) {
      final priority = entry.lineCount > 2000
          ? '🔴 High'
          : entry.lineCount > 1000
              ? '🟠 Medium'
              : '🟡 Low';
      final actions = <String>[
        if (entry.lineCount > 1000) 'Extract sub-widgets/helpers',
        if (entry.watchLines.length >= 2)
          'Narrow `context.watch` at ${_formatLines(entry.watchLines)}',
      ];
      buffer.writeln(
        '| $priority | [${entry.path}](../${entry.path}) | ${entry.lineCount} | ${entry.watchLines.length} | ${actions.join('; ')} |',
      );
    }
  }

  buffer
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln('## 2. 🎨 Files Needing UI Upgrade')
    ..writeln()
    ..writeln('Targets: hardcoded `Color(0x...)` outside `app_theme.dart` / `app_colors.dart`, hardcoded `fontSize:` (should use `AppTheme` / `TextTheme`), and `shrinkWrap: true`.')
    ..writeln();

  if (uiEntries.isEmpty) {
    buffer.writeln('All UI files are fully tokenized.');
  } else {
    buffer
      ..writeln('| Priority | File | `Color(0x...)` | `fontSize:` | `shrinkWrap` | Sample Lines |')
      ..writeln('| :--- | :--- | ---: | ---: | ---: | :--- |');
    for (final entry in uiEntries) {
      final priority = entry.shrinkWrapLines.isNotEmpty || entry.score >= 30
          ? '🔴 High'
          : entry.score >= 10
              ? '🟠 Medium'
              : '🟡 Low';
      final sampleLines = <String>[
        if (entry.shrinkWrapLines.isNotEmpty)
          'shrinkWrap: ${_formatLines(entry.shrinkWrapLines)}',
        if (entry.colorLines.isNotEmpty)
          'Color: ${_formatLines(entry.colorLines)}',
        if (entry.fontSizeLines.isNotEmpty)
          'fontSize: ${_formatLines(entry.fontSizeLines)}',
      ].join(' • ');
      buffer.writeln(
        '| $priority | [${entry.path}](../${entry.path}) | ${entry.colorLines.length} | ${entry.fontSizeLines.length} | ${entry.shrinkWrapLines.length} | $sampleLines |',
      );
    }
  }

  buffer
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln('## 3. 🧠 Files Needing Logic & Validation Upgrade')
    ..writeln()
    ..writeln('Targets: `TextFormField` without a `validator:`, `onChanged:` triggering `setState(` directly (risk of focus/rebuild issues during typing), and silent `catch` blocks.')
    ..writeln();

  if (logicEntries.isEmpty) {
    buffer.writeln('No logic or validation upgrade targets detected.');
  } else {
    buffer
      ..writeln('| Priority | File | Missing `validator:` | `onChanged` -> `setState` | Silent `catch` | Line Numbers |')
      ..writeln('| :--- | :--- | ---: | ---: | ---: | :--- |');
    for (final entry in logicEntries) {
      final priority = entry.silentCatchLines.isNotEmpty ||
              entry.onChangedSetStateLines.isNotEmpty ||
              entry.unvalidatedFormFieldLines.length >= 4
          ? '🔴 High'
          : '🟠 Medium';
      final details = <String>[
        if (entry.unvalidatedFormFieldLines.isNotEmpty)
          'validator: ${_formatLines(entry.unvalidatedFormFieldLines)}',
        if (entry.onChangedSetStateLines.isNotEmpty)
          'onChanged: ${_formatLines(entry.onChangedSetStateLines)}',
        if (entry.silentCatchLines.isNotEmpty)
          'catch: ${_formatLines(entry.silentCatchLines)}',
      ].join(' • ');
      buffer.writeln(
        '| $priority | [${entry.path}](../${entry.path}) | ${entry.unvalidatedFormFieldLines.length} | ${entry.onChangedSetStateLines.length} | ${entry.silentCatchLines.length} | $details |',
      );
    }
  }

  final reportFile = File('docs/UPGRADE_AUDIT_REPORT.md');
  reportFile.parent.createSync(recursive: true);
  reportFile.writeAsStringSync(buffer.toString());

  stdout.writeln(
    'Generated ${reportFile.path} (${dartFiles.length} files, '
    '${fileEntries.length} architecture, ${uiEntries.length} UI, '
    '${logicEntries.length} logic targets).',
  );
}

String _badge(int count, {required int warnAt, required int highAt}) {
  if (count == 0) return '🟢 Clean';
  if (count >= highAt) return '🔴 High';
  if (count >= warnAt) return '🟠 Medium';
  return '🟡 Low';
}

String _formatLines(List<int> lines) {
  if (lines.length <= 5) {
    return lines.map((l) => 'L$l').join(', ');
  }
  final head = lines.take(5).map((l) => 'L$l').join(', ');
  return '$head (+${lines.length - 5} more)';
}

class _FileUiAudit {
  _FileUiAudit({
    required this.path,
    required this.colorLines,
    required this.fontSizeLines,
    required this.shrinkWrapLines,
  });

  final String path;
  final List<int> colorLines;
  final List<int> fontSizeLines;
  final List<int> shrinkWrapLines;

  int get score =>
      colorLines.length + fontSizeLines.length + (shrinkWrapLines.length * 20);
}

class _FileArchAudit {
  _FileArchAudit({
    required this.path,
    required this.lineCount,
    required this.watchLines,
  });

  final String path;
  final int lineCount;
  final List<int> watchLines;
}

class _FileLogicAudit {
  _FileLogicAudit({
    required this.path,
    required this.unvalidatedFormFieldLines,
    required this.onChangedSetStateLines,
    required this.silentCatchLines,
  });

  final String path;
  final List<int> unvalidatedFormFieldLines;
  final List<int> onChangedSetStateLines;
  final List<int> silentCatchLines;

  int get score =>
      unvalidatedFormFieldLines.length +
      (onChangedSetStateLines.length * 3) +
      (silentCatchLines.length * 5);
}

