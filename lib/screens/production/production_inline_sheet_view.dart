import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/date_parse_utils.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_autocomplete_field.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/table_pagination_bar.dart';
import 'production_batch_matrix_screen.dart';

part 'production_inline_sheet_parts.dart';

class ProductionInlineSheetView extends StatefulWidget {
  final void Function(String activeKhata, String? selectedMonthKey, DateTime? selectedDate)? onScopeChanged;
  final void Function(String machineFilter, String shiftFilter, String searchQuery)? onFiltersChanged;
  final void Function(String operatorFilter, String sampleFilter, bool unassignedOpOnly)? onExtraFiltersChanged;
  final void Function(String dateScopeMode)? onDateScopeModeChanged;
  final void Function(DateTime? rangeStart, DateTime? rangeEnd)? onDateRangeChanged;
  final List<Widget> leadingTopActions;
  final VoidCallback? onExportFilteredPdf;
  final VoidCallback? onExportFilteredExcel;

  const ProductionInlineSheetView({
    super.key,
    this.onScopeChanged,
    this.onFiltersChanged,
    this.onExtraFiltersChanged,
    this.onDateScopeModeChanged,
    this.onDateRangeChanged,
    this.leadingTopActions = const [],
    this.onExportFilteredPdf,
    this.onExportFilteredExcel,
  });

  @override
  State<ProductionInlineSheetView> createState() => _ProductionInlineSheetViewState();
}

class _ProductionInlineSheetViewState extends State<ProductionInlineSheetView> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _filterDateCtrl = TextEditingController();
  final TextEditingController _defaultEntryDateCtrl = TextEditingController(
    text: DateParseUtils.formatDmy(DateTime.now()),
  );
  final ScrollController _horizontalCtrl = ScrollController();

  String _activeKhata = '';
  String _machineFilter = 'All Machines';
  String _shiftFilter = 'All Shifts';
  String _operatorFilter = 'All Operators';
  String _sampleFilter = 'All'; // 'All', 'Real', 'Sample'
  bool _unassignedOpOnly = false;
  bool _showFilterSidebar = false;
  String _dateScopeMode = 'all'; // 'all' (Current & Previous), 'range' (Date Range), 'date' (Single Date), 'month'
  String? _selectedMonthKey; // null = All Months, or 'yyyy-MM' (e.g. '2026-12')
  DateTime? _selectedDate; // null = controlled by _dateScopeMode
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  DateTime _defaultEntryDate = DateTime.now();
  int _currentPage = 1;
  int _rowsPerPage = 25;
  int _totalMatchingSavedCount = 0;
  List<_InlineRowDraft> _drafts = [];
  String _lastSyncSignature = '';

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _matchesDateScope(DateTime d, DateTime today, DateTime yesterday) {
    switch (_dateScopeMode) {
      case 'range':
        final rDay = DateTime(d.year, d.month, d.day);
        if (_rangeStart != null) {
          final sDay = DateTime(_rangeStart!.year, _rangeStart!.month, _rangeStart!.day);
          if (rDay.isBefore(sDay)) return false;
        }
        if (_rangeEnd != null) {
          final eDay = DateTime(_rangeEnd!.year, _rangeEnd!.month, _rangeEnd!.day);
          if (rDay.isAfter(eDay)) return false;
        }
        return true;
      case 'date':
        return _selectedDate == null || _isSameDay(d, _selectedDate!);
      case 'month':
        if (_selectedMonthKey == null) return true;
        final parts = _selectedMonthKey!.split('-');
        return parts.length == 2 &&
            d.year == int.tryParse(parts[0]) &&
            d.month == int.tryParse(parts[1]);
      case 'all':
      default:
        return true;
    }
  }

  void _notifyScope() {
    widget.onScopeChanged?.call(_activeKhata, _selectedMonthKey, _selectedDate);
    widget.onFiltersChanged?.call(_machineFilter, _shiftFilter, _searchCtrl.text.trim());
    widget.onExtraFiltersChanged?.call(_operatorFilter, _sampleFilter, _unassignedOpOnly);
    widget.onDateScopeModeChanged?.call(_dateScopeMode);
    widget.onDateRangeChanged?.call(_rangeStart, _rangeEnd);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _filterDateCtrl.dispose();
    _defaultEntryDateCtrl.dispose();
    _horizontalCtrl.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  void _normalizeDraftDate(_InlineRowDraft d) {
    final parsed = DateParseUtils.parseFlexibleDmy(d.dateCtrl.text);
    if (parsed != null) {
      final formatted = DateParseUtils.formatDmy(parsed);
      final changed = d.date.year != parsed.year ||
          d.date.month != parsed.month ||
          d.date.day != parsed.day;
      setState(() {
        d.date = parsed;
        if (d.dateCtrl.text != formatted) {
          d.dateCtrl.text = formatted;
        }
        if (changed) d.isDirty = true;
      });
    }
  }

  void _applyFilterDateInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _selectedDate = null;
        _rangeStart = null;
        _rangeEnd = null;
        _dateScopeMode = 'all';
        _currentPage = 1;
        _filterDateCtrl.clear();
        _lastSyncSignature = '';
      });
      _notifyScope();
      return;
    }
    final parsed = DateParseUtils.parseFlexibleDmy(trimmed);
    if (parsed != null) {
      final fmt = DateParseUtils.formatDmy(parsed);
      setState(() {
        _selectedDate = parsed;
        _selectedMonthKey = null;
        _dateScopeMode = 'date';
        _currentPage = 1;
        _defaultEntryDate = parsed;
        _filterDateCtrl.text = fmt;
        _defaultEntryDateCtrl.text = fmt;
        _lastSyncSignature = '';
      });
      _notifyScope();
    }
  }

  void _syncDraftsIfNeeded(ProductionProvider provider) {
    final khatas = provider.accounts.map((a) => a.name).toList();
    if (_activeKhata.isEmpty || (_activeKhata != 'All Khatas' && !khatas.contains(_activeKhata))) {
      _activeKhata = khatas.isNotEmpty ? khatas.first : '';
      _machineFilter = 'All Machines';
      _operatorFilter = 'All Operators';
      _currentPage = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyScope();
      });
    }

    final isAllKhatas = _activeKhata == 'All Khatas';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final q = _searchCtrl.text.trim().toLowerCase();
    final dateKey =
        '${_dateScopeMode}_${_selectedDate != null ? "${_selectedDate!.year}-${_selectedDate!.month}-${_selectedDate!.day}" : (_dateScopeMode == 'range' ? "${_rangeStart?.millisecondsSinceEpoch}_${_rangeEnd?.millisecondsSinceEpoch}" : (_selectedMonthKey ?? "NONE"))}';
    final matchingRecords = provider.allRecords.where((r) {
      final khataOk = isAllKhatas ||
          (_activeKhata.isNotEmpty &&
              r.accountName.trim().toLowerCase() == _activeKhata.trim().toLowerCase());
      if (!khataOk || !_matchesDateScope(r.date, today, yesterday)) return false;

      if (_machineFilter != 'All Machines') {
        final pipeIdx = _machineFilter.indexOf('|');
        if (pipeIdx > 0) {
          final fKhata = _machineFilter.substring(0, pipeIdx).trim().toLowerCase();
          final fMachine = _machineFilter.substring(pipeIdx + 1).trim().toLowerCase();
          if (r.accountName.trim().toLowerCase() != fKhata ||
              r.machineNo.trim().toLowerCase() != fMachine) {
            return false;
          }
        } else if (r.machineNo != _machineFilter) {
          return false;
        }
      }
      if (_shiftFilter != 'All Shifts' && r.shift != _shiftFilter) return false;
      if (_operatorFilter != 'All Operators' &&
          r.operatorName.trim().toLowerCase() != _operatorFilter.trim().toLowerCase()) {
        return false;
      }
      if (_sampleFilter == 'Real' && r.isSample) return false;
      if (_sampleFilter == 'Sample' && !r.isSample) return false;
      if (_unassignedOpOnly) {
        final op = r.operatorName.trim().toUpperCase();
        if (op.isNotEmpty && op != 'NONE') return false;
      }
      if (q.isNotEmpty) {
        return r.machineNo.toLowerCase().contains(q) ||
            r.operatorName.toLowerCase().contains(q) ||
            r.designNo.toLowerCase().contains(q) ||
            r.itemType.toLowerCase().contains(q) ||
            r.notes.toLowerCase().contains(q);
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final dA = DateTime(a.date.year, a.date.month, a.date.day);
        final dB = DateTime(b.date.year, b.date.month, b.date.day);
        final cmpDate = dB.compareTo(dA); // Newest date first (Current date + previous entries)
        if (cmpDate != 0) return cmpDate;
        final cmpMach = a.machineNo.compareTo(b.machineNo);
        if (cmpMach != 0) return cmpMach;
        if (a.shift != b.shift) return a.shift.toLowerCase() == 'day' ? -1 : 1;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    _totalMatchingSavedCount = matchingRecords.length;
    final totalPages = _rowsPerPage <= 0
        ? 1
        : (_totalMatchingSavedCount <= 0 ? 1 : ((_totalMatchingSavedCount - 1) ~/ _rowsPerPage) + 1);
    if (_currentPage > totalPages) _currentPage = totalPages;
    if (_currentPage < 1) _currentPage = 1;
    final List<ProductionRecord> boundedRecords;
    if (_rowsPerPage <= 0 || _totalMatchingSavedCount == 0) {
      boundedRecords = matchingRecords;
    } else {
      final start = (_currentPage - 1) * _rowsPerPage;
      final end = (start + _rowsPerPage).clamp(0, _totalMatchingSavedCount);
      boundedRecords = start < _totalMatchingSavedCount ? matchingRecords.sublist(start, end) : const [];
    }

    final sig = '${_activeKhata}_${dateKey}_${_machineFilter}_${_shiftFilter}_${_operatorFilter}_${_sampleFilter}_${_unassignedOpOnly}_${q}_${_rowsPerPage}_${_currentPage}_${matchingRecords.length}_${boundedRecords.map((e) => '${e.id}:${e.finalAmount}:${e.operatorName}').join(',')}';
    if (sig == _lastSyncSignature) return;
    _lastSyncSignature = sig;

    // Preserve any user-typed unsaved drafts (NEVER preserve auto-generated placeholders!)
    final preservedUnsaved = <_InlineRowDraft>[];
    for (final d in _drafts) {
      if (d.existingId == null &&
          !d.isPlaceholder &&
          (isAllKhatas || d.khata.trim().toLowerCase() == _activeKhata.trim().toLowerCase()) &&
          (d.isUserDraft || d.hasAnyUserData)) {
        preservedUnsaved.add(d);
      } else {
        d.dispose();
      }
    }
    _drafts = [
      ...preservedUnsaved,
      ...boundedRecords.map(_InlineRowDraft.fromRecord),
    ];

    // Add a single summary placeholder row for missing Day/Night slots on targetDate
    if (_activeKhata.isNotEmpty && !isAllKhatas) {
      final khataMachines = _uniqueMachinesForKhata(provider, _activeKhata);
      final targetDate = _selectedDate ?? _defaultEntryDate;
      final missingParts = <String>[];
      int missingCount = 0;
      for (final m in khataMachines) {
        final missingShifts = <String>[];
        for (final sh in const ['Day', 'Night']) {
          final hasRow = _drafts.any(
                (d) =>
                    _isSameDay(d.date, targetDate) &&
                    d.khata.trim().toLowerCase() == _activeKhata.trim().toLowerCase() &&
                    d.machineNo.toLowerCase() == m.toLowerCase() &&
                    d.shift.toLowerCase() == sh.toLowerCase(),
              ) ||
              provider.allRecords.any(
                (r) =>
                    _isSameDay(r.date, targetDate) &&
                    r.accountName.trim().toLowerCase() == _activeKhata.trim().toLowerCase() &&
                    r.machineNo.toLowerCase() == m.toLowerCase() &&
                    r.shift.toLowerCase() == sh.toLowerCase(),
              );
          if (!hasRow) {
            missingShifts.add(sh == 'Day' ? 'D' : 'N');
            missingCount++;
          }
        }
        if (missingShifts.isNotEmpty) {
          missingParts.add('$m (${missingShifts.join('+')})');
        }
      }
      if (missingCount > 0) {
        _drafts.add(_InlineRowDraft(
          khata: _activeKhata,
          date: targetDate,
          shift: 'D/N',
          machineNo: '$missingCount Pending',
          isPlaceholder: true,
          notes: '$missingCount pending: ${missingParts.join(', ')}',
        ));
      }
    }

    // Add clean gap placeholders (1st missing day • dotted connector • last missing day)
    final datesWithSaved = <DateTime>{};
    for (final r in matchingRecords) {
      datesWithSaved.add(DateTime(r.date.year, r.date.month, r.date.day));
    }
    final datesWithPlaceholder = <DateTime>{};
    for (final d in _drafts) {
      if (d.existingId == null) {
        datesWithPlaceholder.add(DateTime(d.date.year, d.date.month, d.date.day));
      }
    }

    DateTime? gapStart;
    DateTime? gapEnd;
    if (_dateScopeMode == 'single' && _selectedDate != null) {
      gapStart = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
      gapEnd = gapStart;
    } else if (_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null) {
      gapStart = DateTime(_rangeStart!.year, _rangeStart!.month, _rangeStart!.day);
      final endDay = DateTime(_rangeEnd!.year, _rangeEnd!.month, _rangeEnd!.day);
      gapEnd = endDay.isAfter(today) ? today : endDay;
    } else if (_dateScopeMode == 'month' && _selectedMonthKey != null) {
      final parts = _selectedMonthKey!.split('-');
      if (parts.length == 2) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (y != null && m != null) {
          gapStart = DateTime(y, m, 1);
          final monthEnd = DateTime(y, m + 1, 0);
          gapEnd = monthEnd.isAfter(today) ? today : monthEnd;
        }
      }
    } else {
      if (boundedRecords.isNotEmpty) {
        final oldest = boundedRecords
            .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
            .reduce((a, b) => a.isBefore(b) ? a : b);
        final newest = boundedRecords
            .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
            .reduce((a, b) => a.isAfter(b) ? a : b);
        gapEnd = (_currentPage == 1 && today.isAfter(newest)) ? today : newest;
        gapStart = oldest;
      } else {
        gapStart = today;
        gapEnd = today;
      }
    }

    if (gapStart != null && gapEnd != null && !gapEnd.isBefore(gapStart)) {
      final khataLabel = isAllKhatas ? 'All Khatas' : _activeKhata;
      void addMissingDayRow(DateTime day) {
        if (datesWithPlaceholder.contains(day)) return;
        _drafts.add(_InlineRowDraft(
          khata: khataLabel,
          date: day,
          shift: 'D/N',
          machineNo: '0 Saved',
          isPlaceholder: true,
          notes: isAllKhatas
              ? 'No entries on ${DateParseUtils.formatDmy(day)} (All Khatas)'
              : 'No entries on ${DateParseUtils.formatDmy(day)} ($_activeKhata)',
        ));
        datesWithPlaceholder.add(day);
      }

      // Collect contiguous missing-date spans between gapEnd down to gapStart
      DateTime? spanTop;
      DateTime? spanBottom;
      void flushSpan() {
        if (spanTop == null || spanBottom == null) return;
        final daysInSpan = spanTop!.difference(spanBottom!).inDays + 1;
        if (daysInSpan == 1) {
          addMissingDayRow(spanTop!);
        } else if (daysInSpan == 2) {
          addMissingDayRow(spanTop!);
          addMissingDayRow(spanBottom!);
        } else {
          addMissingDayRow(spanTop!);
          final midTop = spanTop!.subtract(const Duration(days: 1));
          final midBot = spanBottom!.add(const Duration(days: 1));
          final midCount = midTop.difference(midBot).inDays + 1;
          _drafts.add(_InlineRowDraft(
            khata: khataLabel,
            date: midTop,
            shift: 'D/N',
            machineNo: 'Gap',
            isPlaceholder: true,
            isDottedGap: true,
            notes: '$midCount ${midCount == 1 ? 'day' : 'days'} without entry (${DateParseUtils.formatDmy(midTop)} → ${DateParseUtils.formatDmy(midBot)})',
          ));
          addMissingDayRow(spanBottom!);
        }
        spanTop = null;
        spanBottom = null;
      }

      for (DateTime cursor = gapEnd;
          !cursor.isBefore(gapStart);
          cursor = cursor.subtract(const Duration(days: 1))) {
        if (datesWithSaved.contains(cursor)) {
          flushSpan();
        } else {
          spanTop ??= cursor;
          spanBottom = cursor;
        }
      }
      flushSpan();
    }

    _sortDrafts();
  }

  void _sortDrafts() {
    // Sort Date-wise (newest first), then Machine No. ascending (Day & Night together per machine), then Day before Night
    _drafts.sort((a, b) {
      final aDate = DateTime(a.date.year, a.date.month, a.date.day);
      final bDate = DateTime(b.date.year, b.date.month, b.date.day);
      final dateCmp = bDate.compareTo(aDate);
      if (dateCmp != 0) return dateCmp;
      final machineCmp = a.machineNo.compareTo(b.machineNo);
      if (machineCmp != 0) return machineCmp;
      final aShiftRank = a.shift.toLowerCase() == 'day' ? 0 : 1;
      final bShiftRank = b.shift.toLowerCase() == 'day' ? 0 : 1;
      return aShiftRank.compareTo(bShiftRank);
    });
  }

  List<String> _uniqueMachinesForKhata(ProductionProvider provider, String khata) {
    final seen = <String>{};
    final result = <String>[];
    final source = khata == 'All Khatas'
        ? provider.machines
        : provider.getMachinesForAccount(khata);
    for (final m in source) {
      final no = m.machineNo.trim().toUpperCase();
      if (no.isNotEmpty && seen.add(no)) {
        result.add(no);
      }
    }
    result.sort();
    return result;
  }

  void _copyDayToNight(_InlineRowDraft dayDraft, ProductionProvider provider) {
    setState(() {
      final nightIdx = _drafts.indexWhere(
        (x) =>
            x.khata.trim().toLowerCase() == dayDraft.khata.trim().toLowerCase() &&
            x.machineNo.trim().toUpperCase() == dayDraft.machineNo.trim().toUpperCase() &&
            x.shift.toLowerCase() == 'night' &&
            _isSameDay(x.date, dayDraft.date),
      );
      if (nightIdx >= 0) {
        final n = _drafts[nightIdx];
        n.designCtrl.text = dayDraft.designCtrl.text;
        n.itemCtrl.text = dayDraft.itemCtrl.text;
        n.embTimeCtrl.text = dayDraft.embTimeCtrl.text;
        n.headsCtrl.text = dayDraft.headsCtrl.text;
        n.rateCtrl.text = dayDraft.rateCtrl.text;
        n.meterCtrl.text = dayDraft.meterCtrl.text;
        n.calculationMethod = dayDraft.calculationMethod;
        n.isDirty = true;
      } else {
        final machineObj = provider.getMachinesForAccount(dayDraft.khata).where((x) => x.machineNo == dayDraft.machineNo).firstOrNull;
        final autoOp = provider.singleAutoOperatorForMachine(
              dayDraft.khata,
              dayDraft.machineNo,
              fallbackDefault: machineObj?.defaultOperator ?? '',
            ) ??
            '';
        _drafts.add(_InlineRowDraft(
          khata: dayDraft.khata,
          date: dayDraft.date,
          shift: 'Night',
          machineNo: dayDraft.machineNo,
          calculationMethod: dayDraft.calculationMethod,
          isUserDraft: true,
          operatorName: autoOp,
          designNo: dayDraft.designCtrl.text,
          itemType: dayDraft.itemCtrl.text,
          embTime: dayDraft.embTimeCtrl.text,
          heads: dayDraft.headsCtrl.text,
          rate: dayDraft.rateCtrl.text,
          meter: dayDraft.meterCtrl.text,
        ));
        _sortDrafts();
      }
    });
    AppSnackBar.showSuccess(
      context,
      message: 'Copied ${dayDraft.machineNo} setup to Night shift!',
    );
  }

  void _autoFillFromDesign(
    _InlineRowDraft draft,
    ProductionProvider provider, {
    bool silentNoRebuild = false,
  }) {
    final dNo = draft.designCtrl.text.trim();
    final itemKey = draft.itemCtrl.text.trim();
    final match = dNo.isNotEmpty
        ? provider.latestRecordForDesign(
            dNo,
            accountName: draft.khata,
            machineNo: draft.machineNo,
            itemType: itemKey,
          )
        : null;
    if (match != null) {
      void apply() {
        if (match.rate > 0) {
          draft.rateCtrl.text = DecimalUtils.formatInput(match.rate, blankIfZero: false);
        } else {
          final fallbackRate = provider.settings.defaultRateForItem(
            itemKey.isNotEmpty ? itemKey : match.itemType,
          );
          if (fallbackRate != null) {
            draft.rateCtrl.text = DecimalUtils.formatInput(fallbackRate, blankIfZero: false);
          }
        }
        if (match.heads > 0) {
          draft.headsCtrl.text = '${match.heads}';
        }
        if (match.embDesignTime.isNotEmpty && draft.embTimeCtrl.text.trim().isEmpty) {
          draft.embTimeCtrl.text = match.embDesignTime;
        }
        if (match.itemType.isNotEmpty && draft.itemCtrl.text.trim().isEmpty) {
          draft.itemCtrl.text = match.itemType;
        }
        draft.isDirty = true;
      }

      if (silentNoRebuild) {
        apply();
      } else {
        setState(apply);
      }
      return;
    }

    // No prior design record — apply configured Default Rate for the selected Design Item
    final itemRate = provider.settings.defaultRateForItem(itemKey);
    if (itemRate != null) {
      if (silentNoRebuild) {
        draft.rateCtrl.text = DecimalUtils.formatInput(itemRate, blankIfZero: false);
        draft.isDirty = true;
      } else {
        setState(() {
          draft.rateCtrl.text = DecimalUtils.formatInput(itemRate, blankIfZero: false);
          draft.isDirty = true;
        });
      }
    }
  }

  List<({FocusNode focus, TextEditingController? ctrl, bool enabled})> _rowCellOrder(_InlineRowDraft d) {
    final meterEnabled = d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected;
    return [
      (focus: d.dateFocus, ctrl: d.dateCtrl, enabled: true),
      (focus: d.operatorFocus, ctrl: d.operatorCtrl, enabled: true),
      (focus: d.frameFocus, ctrl: d.frameCtrl, enabled: true),
      (focus: d.tBreakFocus, ctrl: d.tBreakCtrl, enabled: true),
      (focus: d.stitchFocus, ctrl: d.stitchCtrl, enabled: true),
      (focus: d.designFocus, ctrl: d.designCtrl, enabled: true),
      (focus: d.embTimeFocus, ctrl: d.embTimeCtrl, enabled: true),
      (focus: d.itemFocus, ctrl: d.itemCtrl, enabled: true),
      (focus: d.meterFocus, ctrl: d.meterCtrl, enabled: meterEnabled),
      (focus: d.headsFocus, ctrl: d.headsCtrl, enabled: true),
      (focus: d.rateFocus, ctrl: d.rateCtrl, enabled: true),
      (focus: d.notesFocus, ctrl: d.notesCtrl, enabled: true),
    ];
  }

  KeyEventResult _handleSheetArrowKey(KeyEvent event, List<_InlineRowDraft> visibleDrafts) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isUp = key == LogicalKeyboardKey.arrowUp;
    final isDown = key == LogicalKeyboardKey.arrowDown;
    final isLeft = key == LogicalKeyboardKey.arrowLeft;
    final isRight = key == LogicalKeyboardKey.arrowRight;
    if (!isUp && !isDown && !isLeft && !isRight) return KeyEventResult.ignored;

    for (int r = 0; r < visibleDrafts.length; r++) {
      final cells = _rowCellOrder(visibleDrafts[r]);
      for (int c = 0; c < cells.length; c++) {
        if (!cells[c].focus.hasFocus) continue;
        if (isUp && r > 0) {
          final targetRow = _rowCellOrder(visibleDrafts[r - 1]);
          if (targetRow[c].enabled) {
            FocusScope.of(context).requestFocus(targetRow[c].focus);
            return KeyEventResult.handled;
          }
        } else if (isDown && r < visibleDrafts.length - 1) {
          final targetRow = _rowCellOrder(visibleDrafts[r + 1]);
          if (targetRow[c].enabled) {
            FocusScope.of(context).requestFocus(targetRow[c].focus);
            return KeyEventResult.handled;
          }
        } else if (isLeft) {
          final ctrl = cells[c].ctrl;
          final atStart = ctrl == null ||
              ctrl.text.isEmpty ||
              (ctrl.selection.isCollapsed && ctrl.selection.baseOffset <= 0);
          if (atStart) {
            for (int prev = c - 1; prev >= 0; prev--) {
              if (cells[prev].enabled) {
                FocusScope.of(context).requestFocus(cells[prev].focus);
                return KeyEventResult.handled;
              }
            }
          }
        } else if (isRight) {
          final ctrl = cells[c].ctrl;
          final atEnd = ctrl == null ||
              ctrl.text.isEmpty ||
              (ctrl.selection.isCollapsed && ctrl.selection.baseOffset >= ctrl.text.length);
          if (atEnd) {
            for (int next = c + 1; next < cells.length; next++) {
              if (cells[next].enabled) {
                FocusScope.of(context).requestFocus(cells[next].focus);
                return KeyEventResult.handled;
              }
            }
          }
        }
        return KeyEventResult.ignored;
      }
    }
    return KeyEventResult.ignored;
  }

  Future<bool> _confirmActionWithPassword(
    ProductionProvider provider,
    _InlineRowDraft draft, {
    bool isDelete = false,
  }) async {
    final passCtrl = TextEditingController();
    String? errorMsg;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(
                isDelete ? Icons.delete_forever_rounded : Icons.lock_outline_rounded,
                size: 20,
                color: isDelete ? Colors.red : AppTheme.primaryBlue,
              ),
              const SizedBox(width: 8),
              Text(isDelete ? 'Confirm Record Delete' : 'Confirm Record Update'),
            ],
          ),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDelete
                      ? 'Deleting ${draft.khata} • ${draft.machineNo} (${draft.shift}) will move it to Recycle Bin. Enter Confirmation Password:'
                      : 'Updating ${draft.khata} • ${draft.machineNo} (${draft.shift}). Enter Confirmation Password:',
                  style: const TextStyle(fontSize: AppTheme.fontMdPlus),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  autofocus: true,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    errorText: errorMsg,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) {
                    if (passCtrl.text.trim() == provider.settings.editPassword) {
                      Navigator.pop(ctx, true);
                    } else {
                      setDialogState(() => errorMsg = 'Incorrect password');
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: isDelete
                  ? ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white)
                  : null,
              onPressed: () {
                if (passCtrl.text.trim() == provider.settings.editPassword) {
                  Navigator.pop(ctx, true);
                } else {
                  setDialogState(() => errorMsg = 'Incorrect password');
                }
              },
              child: Text(isDelete ? 'Confirm & Delete' : 'Confirm & Update'),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
    return ok == true;
  }

  Set<String> _validateDraft(_InlineRowDraft draft, ProductionProvider provider) {
    final missing = <String>{};
    final allowedOps = provider
        .operatorsForMachine(draft.khata, draft.machineNo)
        .map((e) => e.name)
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final enteredOp = draft.operatorCtrl.text.trim();
    if (!draft.isBreakdown && enteredOp.isNotEmpty && enteredOp.toUpperCase() != 'NONE') {
      final storedOp = draft.existingId != null
          ? provider.allRecords.where((r) => r.id == draft.existingId).firstOrNull?.operatorName.trim()
          : null;
      final keptHistoricalOp = storedOp != null && storedOp.toLowerCase() == enteredOp.toLowerCase();
      if (!keptHistoricalOp) {
        final exactMatch = allowedOps.where((op) => op.toLowerCase() == enteredOp.toLowerCase()).firstOrNull;
        if (exactMatch == null) {
          missing.add('operator');
        } else {
          draft.operatorCtrl.text = exactMatch;
        }
      }
    }

    final parsedRowDate = DateParseUtils.parseFlexibleDmy(draft.dateCtrl.text);
    if (parsedRowDate == null) {
      missing.add('date');
    } else {
      draft.date = parsedRowDate;
      draft.dateCtrl.text = DateParseUtils.formatDmy(parsedRowDate);
    }

    if (!draft.isBreakdown) {
      // Design No., Total Stitch, and Time are optional; when provided they must be valid.
      if (draft.heads <= 0 || draft.heads > 100) {
        missing.add('heads');
      }
      final timeRaw = draft.embTimeCtrl.text.trim();
      if (timeRaw.isNotEmpty) {
        final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(timeRaw);
        final mins = match != null ? int.tryParse(match.group(2)!) : null;
        if (match == null || mins == null || mins < 0 || mins > 59) {
          missing.add('embTime');
        }
      }
      if (draft.totalStitch < 0 || draft.totalStitch > 50000000) {
        missing.add('totalStitch');
      }
      if (draft.calculationMethod == ProductionRecord.methodRateMeter) {
        if (draft.meter <= 0) missing.add('meter');
      } else if (draft.calculationMethod == ProductionRecord.methodRatePieces) {
        if (draft.pieces <= 0) missing.add('pieces');
      }
      if (draft.rate <= 0) {
        missing.add('rate');
      }
    }
    return missing;
  }

  /// Asks the user before saving a true duplicate (same Date + Shift + Operator + Design No.)
  /// OR same work slip (same Thread Break + Total Stitch + Frame).
  /// Returns true when there is no duplicate or the user chose to save anyway.
  Future<bool> _confirmIfDuplicate(_InlineRowDraft draft, ProductionProvider provider) async {
    ProductionRecord? dup;
    String reason = '';

    // 0. Enforce max 1 Day + 1 Night per machine per Khata per date (max 16 for 8 machines)
    final sameSlot = provider.allRecords.where((r) {
      if (draft.existingId != null && r.id == draft.existingId) return false;
      return _isSameDay(r.date, draft.date) &&
          r.accountName.trim().toLowerCase() == draft.khata.trim().toLowerCase() &&
          r.machineNo.trim().toLowerCase() == draft.machineNo.trim().toLowerCase() &&
          r.shift.trim().toLowerCase() == draft.shift.trim().toLowerCase();
    }).firstOrNull;
    if (sameSlot != null) {
      dup = sameSlot;
      reason = 'Max 1 ${draft.shift} entry per machine per date (already saved for ${draft.khata} / ${draft.machineNo}). Update the existing row instead.';
    }

    // 1. Check Date + Shift + Operator + Design No.
    bool checkDateOpDesign = dup == null;
    if (checkDateOpDesign && draft.existingId != null) {
      final stored = provider.allRecords.where((r) => r.id == draft.existingId).firstOrNull;
      if (stored != null) {
        final sameKey = stored.date.year == draft.date.year &&
            stored.date.month == draft.date.month &&
            stored.date.day == draft.date.day &&
            stored.shift.toLowerCase() == draft.shift.toLowerCase() &&
            stored.operatorName.trim().toLowerCase() == draft.operatorCtrl.text.trim().toLowerCase() &&
            stored.designNo.trim().toLowerCase() == draft.designCtrl.text.trim().toLowerCase();
        if (sameKey) checkDateOpDesign = false;
      }
    }
    if (checkDateOpDesign) {
      dup = provider.findDuplicateEntry(
        excludeId: draft.existingId,
        date: draft.date,
        shift: draft.shift,
        operatorName: draft.operatorCtrl.text,
        designNo: draft.designCtrl.text,
      );
      if (dup != null) {
        reason = 'Same Date + Shift + Operator + Design No.';
      }
    }

    // 2. Check Thread Break + Total Stitch + Frame
    if (dup == null) {
      final tb = int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0;
      final sameWork = provider.findSameWorkDuplicate(
        threadBreakingCount: tb,
        totalStitch: draft.totalStitch,
        frame: draft.frameCtrl.text,
        excludeId: draft.existingId,
      );
      if (sameWork != null) {
        dup = sameWork;
        reason = 'Same Thread Break (${sameWork.threadBreakingCount}), Total Stitch (${sameWork.totalStitch}) & Frame (${sameWork.frame})';
      }
    }

    if (dup == null) return true;
    final matched = dup;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Duplicate Entry Blocked'),
        content: Text(
          '$reason\n\n'
          'Matched Existing Record:\n'
          '• Date: ${DateParseUtils.formatDmy(matched.date)} (${matched.shift})\n'
          '• Machine: ${matched.accountName} / ${matched.machineNo}\n'
          '• Operator: ${matched.operatorName.isEmpty ? 'NONE' : matched.operatorName}\n'
          '• D.No: ${matched.designNo.isEmpty ? '-' : matched.designNo} | Frame: ${matched.frame.isEmpty ? '-' : matched.frame} | T.Break: ${matched.threadBreakingCount} | Stitch: ${matched.totalStitch}\n\n'
          'Duplicate entries are not allowed. Please update the existing entry instead.',
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
        ],
      ),
    );
    return false;
  }

  // ignore: unused_element
  Future<void> _saveAllNewRows(ProductionProvider provider) async {
    final isAllKhatas = _activeKhata == 'All Khatas';
    final candidates = _drafts
        .where((d) =>
            d.existingId == null &&
            (isAllKhatas || d.khata.trim().toLowerCase() == _activeKhata.trim().toLowerCase()) &&
            (d.isUserDraft || d.hasAnyUserData))
        .toList();

    if (candidates.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No new rows with data to save.');
      return;
    }

    int savedCount = 0;
    int incompleteCount = 0;
    int skippedCount = 0;
    final toRemove = <_InlineRowDraft>[];

    for (final draft in candidates) {
      final missing = _validateDraft(draft, provider);
      if (missing.isNotEmpty) {
        draft.hasValidationError = true;
        draft.missingFields = missing;
        incompleteCount++;
        continue;
      }

      draft.hasValidationError = false;
      draft.missingFields = {};
      if (!await _confirmIfDuplicate(draft, provider)) {
        skippedCount++;
        continue;
      }
      final rawItem = draft.itemCtrl.text.trim().toUpperCase();
      final cleanItemType = rawItem == 'NONE' ? '' : rawItem;

      await provider.addRecord(
        date: draft.date,
        designNo: draft.designCtrl.text.trim().toUpperCase(),
        machineNo: draft.machineNo,
        totalStitch: draft.totalStitch,
        rate: draft.rate,
        heads: draft.heads,
        notes: draft.notesCtrl.text.trim(),
        accountName: draft.khata,
        shift: draft.shift,
        operatorName: draft.operatorCtrl.text.trim(),
        frame: draft.frameCtrl.text.trim(),
        threadBreakingCount: int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0,
        embDesignTime: draft.embTimeCtrl.text.trim(),
        calculationMethod: draft.calculationMethod,
        meter: draft.meter,
        pieces: draft.pieces,
        itemType: cleanItemType,
        isSample: draft.isSample,
      );
      toRemove.add(draft);
      savedCount++;
    }

    if (!mounted) return;
    setState(() {
      for (final d in toRemove) {
        _drafts.remove(d);
        d.dispose();
      }
      _lastSyncSignature = '';
    });

    if (savedCount == 0 && incompleteCount == 0) {
      AppSnackBar.showWarning(
        context,
        message: '$skippedCount duplicate row(s) not saved (cancelled).',
      );
    } else if (savedCount > 0 && incompleteCount == 0) {
      AppSnackBar.showSuccess(
        context,
        message: skippedCount > 0
            ? 'Saved $savedCount row(s). $skippedCount duplicate row(s) skipped.'
            : 'Saved all $savedCount new row(s) successfully!',
      );
    } else if (savedCount > 0 && incompleteCount > 0) {
      AppSnackBar.showWarning(
        context,
        message: 'Saved $savedCount row(s). $incompleteCount incomplete row(s) highlighted — please fill missing fields.',
      );
    } else {
      AppSnackBar.showWarning(
        context,
        message: '$incompleteCount incomplete row(s) highlighted — please fill missing fields before saving.',
      );
    }
  }

  Future<void> _saveRow(_InlineRowDraft draft, ProductionProvider provider) async {
    _normalizeTimeCtrl(draft.embTimeCtrl);
    final missing = _validateDraft(draft, provider);
    if (missing.isNotEmpty) {
      setState(() {
        draft.hasValidationError = true;
        draft.missingFields = missing;
      });
      AppSnackBar.showWarning(
        context,
        message: 'Please complete highlighted fields (${missing.join(', ')}) for ${draft.machineNo}.',
      );
      return;
    }

    draft.hasValidationError = false;
    draft.missingFields = {};

    // Require Confirmation + Password when updating an existing saved record
    if (draft.existingId != null) {
      final confirmed = await _confirmActionWithPassword(provider, draft);
      if (!confirmed || !mounted) return;
      if (!await _confirmIfDuplicate(draft, provider)) return;
    } else if (!await _confirmIfDuplicate(draft, provider)) {
      return;
    }

    final rawItem = draft.itemCtrl.text.trim().toUpperCase();
    final cleanItemType = rawItem == 'NONE' ? '' : rawItem;

    if (draft.existingId != null) {
      final existing = provider.allRecords.where((r) => r.id == draft.existingId).firstOrNull;
      if (existing != null) {
        await provider.updateRecord(
          id: existing.id!,
          date: draft.date,
          createdAt: existing.createdAt,
          designNo: draft.designCtrl.text.trim().toUpperCase(),
          machineNo: draft.machineNo,
          totalStitch: draft.totalStitch,
          rate: draft.rate,
          heads: draft.heads,
          notes: draft.notesCtrl.text.trim(),
          accountName: draft.khata,
          shift: draft.shift,
          operatorName: draft.operatorCtrl.text.trim(),
          frame: draft.frameCtrl.text.trim(),
          threadBreakingCount: int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0,
          embDesignTime: draft.embTimeCtrl.text.trim(),
          calculationMethod: draft.calculationMethod,
          meter: draft.meter,
          pieces: draft.pieces,
          itemType: cleanItemType,
          isSample: draft.isSample,
        );
      }
    } else {
      await provider.addRecord(
        date: draft.date,
        designNo: draft.designCtrl.text.trim().toUpperCase(),
        machineNo: draft.machineNo,
        totalStitch: draft.totalStitch,
        rate: draft.rate,
        heads: draft.heads,
        notes: draft.notesCtrl.text.trim(),
        accountName: draft.khata,
        shift: draft.shift,
        operatorName: draft.operatorCtrl.text.trim(),
        frame: draft.frameCtrl.text.trim(),
        threadBreakingCount: int.tryParse(draft.tBreakCtrl.text.trim()) ?? 0,
        embDesignTime: draft.embTimeCtrl.text.trim(),
        calculationMethod: draft.calculationMethod,
        meter: draft.meter,
        pieces: draft.pieces,
        itemType: cleanItemType,
        isSample: draft.isSample,
      );
    }

    if (mounted) {
      final wasNew = draft.existingId == null;
      final savedKhata = draft.khata;
      final savedMachine = draft.machineNo;
      final savedShift = draft.shift;
      final savedDate = draft.date;

      // Determine the next machine in the SAME Khata & SAME Shift for seamless continuous entry
      final khataMachines = _uniqueMachinesForKhata(provider, savedKhata);
      String? nextMachineNo;
      final sameKhataShiftUnsaved = _drafts
          .where((r) =>
              r != draft &&
              r.existingId == null &&
              r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
              r.shift == savedShift)
          .toList();
      final mIdx = khataMachines.indexOf(savedMachine);
      if (mIdx >= 0 && mIdx + 1 < khataMachines.length) {
        nextMachineNo = khataMachines[mIdx + 1];
      } else if (sameKhataShiftUnsaved.isNotEmpty) {
        nextMachineNo = sameKhataShiftUnsaved.first.machineNo;
      } else if (khataMachines.isNotEmpty) {
        nextMachineNo = khataMachines.first;
      }

      setState(() {
        if (wasNew) {
          _drafts.remove(draft);
          draft.dispose();
        } else {
          draft.isDirty = false;
          draft.isEditingSaved = false;
        }
        // Always ensure an empty draft row exists for the next machine in the same Khata & Shift
        if (nextMachineNo != null) {
          final hasTargetDraft = _drafts.any((r) =>
              r.existingId == null &&
              r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
              r.machineNo == nextMachineNo &&
              r.shift == savedShift);
          if (!hasTargetDraft) {
            final machineObj = provider
                .getMachinesForAccount(savedKhata)
                .where((x) => x.machineNo == nextMachineNo)
                .firstOrNull;
            final autoOp = provider.singleAutoOperatorForMachine(
                  savedKhata,
                  nextMachineNo,
                  fallbackDefault: machineObj?.defaultOperator ?? '',
                ) ??
                '';
            _drafts.add(_InlineRowDraft(
              khata: savedKhata,
              date: savedDate,
              shift: savedShift,
              machineNo: nextMachineNo,
              operatorName: autoOp,
              heads: '${machineObj?.headCapacity ?? provider.settings.defaultHeads}',
              rate: DecimalUtils.formatInput(provider.settings.defaultRate, blankIfZero: false),
              isUserDraft: true,
            ));
          }
        }
        _lastSyncSignature = '';
      });
      AppSnackBar.showSuccess(
        context,
        message: !wasNew
            ? 'Updated $savedKhata • $savedMachine ($savedShift)!'
            : 'Saved $savedKhata • $savedMachine ($savedShift)!',
      );

      if (nextMachineNo != null) {
        final targetMachine = nextMachineNo;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_horizontalCtrl.hasClients) {
            _horizontalCtrl.jumpTo(0);
          }
          final nextTarget = _drafts
                  .where((r) =>
                      r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
                      r.machineNo == targetMachine &&
                      r.shift == savedShift &&
                      r.existingId == null)
                  .firstOrNull ??
              _drafts
                  .where((r) =>
                      r.khata.trim().toLowerCase() == savedKhata.trim().toLowerCase() &&
                      r.machineNo == targetMachine &&
                      r.existingId == null)
                  .firstOrNull;
          if (nextTarget != null) {
            FocusScope.of(context).requestFocus(nextTarget.operatorFocus);
          }
        });
      }
    }
  }

  Future<void> _deleteRow(_InlineRowDraft draft, ProductionProvider provider) async {
    if (draft.existingId == null) {
      final confirmDiscard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
              SizedBox(width: 8),
              Text('Confirm Row Delete'),
            ],
          ),
          content: Text(
            'Are you sure you want to delete this unsaved row for ${draft.khata} • ${draft.machineNo} (${draft.shift})?',
            style: const TextStyle(fontSize: AppTheme.fontMdPlus),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm & Delete'),
            ),
          ],
        ),
      );
      if (confirmDiscard != true || !mounted) return;
      setState(() => _drafts.remove(draft));
      draft.dispose();
      return;
    }
    final confirm = await _confirmActionWithPassword(provider, draft, isDelete: true);
    if (!confirm || !mounted) return;
    await provider.deleteRecord(draft.existingId!);
    setState(() => _lastSyncSignature = '');
    if (mounted) {
      AppSnackBar.showMovedToBin(
        context,
        message: 'Moved ${draft.khata} • ${draft.machineNo} to Recycle Bin.',
        onOpenBin: () => provider.setActiveNavIndex(11),
      );
    }
  }

  // ignore: unused_element
  Future<void> _openDesignItemsManager(ProductionProvider provider) async {
    final addCtrl = TextEditingController();
    final rateCtrl = TextEditingController();
    final rateFocus = FocusNode();
    String? editingOriginalItem;
    String? feedbackMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final items = provider.settings.designItems;
          final rates = provider.settings.designItemRates;
          final typedName = addCtrl.text.trim().toUpperCase();
          final isUpdating = editingOriginalItem != null ||
              (typedName.isNotEmpty && items.contains(typedName));
          final activeEditTarget = editingOriginalItem ?? (isUpdating ? typedName : null);

          Future<void> saveItem() async {
            final val = addCtrl.text.trim().toUpperCase();
            if (val.isEmpty) return;
            final parsedRate = DecimalUtils.parse4(rateCtrl.text);
            final wasUpdating = isUpdating;
            final prevName = editingOriginalItem;

            List<String> nextItems;
            if (prevName != null && items.contains(prevName)) {
              if (prevName == val) {
                nextItems = List<String>.from(items);
              } else {
                // Rename in place (avoid duplicates if renamed to another existing item)
                nextItems = items
                    .map((x) => x == prevName ? val : x)
                    .toSet()
                    .toList();
              }
            } else {
              nextItems = items.contains(val) ? List<String>.from(items) : [...items, val];
            }

            final nextRates = Map<String, double>.from(rates);
            if (prevName != null && prevName != val) {
              nextRates.remove(prevName);
            }
            if (parsedRate > 0) {
              nextRates[val] = parsedRate;
            } else {
              nextRates.remove(val);
            }

            await provider.saveSettings(
              provider.settings.copyWith(
                designItems: nextItems,
                designItemRates: nextRates,
              ),
            );
            final rateLabel = parsedRate > 0
                ? ' (Default Rate: ₹${DecimalUtils.format(parsedRate, minDecimals: 2)})'
                : ' (No default rate)';
            addCtrl.clear();
            rateCtrl.clear();
            setDialogState(() {
              editingOriginalItem = null;
              feedbackMsg = wasUpdating
                  ? (prevName != null && prevName != val
                      ? 'Updated "$prevName" → "$val"$rateLabel'
                      : 'Updated "$val"$rateLabel')
                  : 'Added new item "$val"$rateLabel';
            });
          }

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  isUpdating ? Icons.edit_note_rounded : Icons.category_rounded,
                  color: isUpdating ? AppTheme.amberBright : AppTheme.primaryBlue,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Design Items Master & Default Rates'),
                ),
              ],
            ),
            content: SizedBox(
              width: 510,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isUpdating) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.amberBright.withValues(alpha: isDark ? 0.20 : 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.amberBright.withValues(alpha: 0.75)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, size: 16, color: AppTheme.amberBright),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Editing "$activeEditTarget" — modify Name or Rate and click Update',
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              addCtrl.clear();
                              rateCtrl.clear();
                              setDialogState(() {
                                editingOriginalItem = null;
                              });
                            },
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            ),
                            child: const Text('Cancel Edit', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ] else if (feedbackMsg != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 16, color: AppTheme.successGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              feedbackMsg!,
                              style: TextStyle(
                                fontSize: AppTheme.fontMd,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: addCtrl,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (_) => setDialogState(() {
                            feedbackMsg = null;
                          }),
                          decoration: InputDecoration(
                            labelText: isUpdating ? 'Updating Item Name' : 'New Item Name (e.g. DUPATTA)',
                            isDense: true,
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isUpdating ? AppTheme.amberBright : AppTheme.border(ctx),
                                width: isUpdating ? 1.5 : 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: rateCtrl,
                          focusNode: rateFocus,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setDialogState(() {
                            feedbackMsg = null;
                          }),
                          onSubmitted: (_) => saveItem(),
                          decoration: InputDecoration(
                            labelText: 'Default ₹ Rate',
                            hintText: '0.0000',
                            isDense: true,
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isUpdating ? AppTheme.amberBright : AppTheme.border(ctx),
                                width: isUpdating ? 1.5 : 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: saveItem,
                        icon: Icon(isUpdating ? Icons.check_rounded : Icons.add_rounded, size: 16),
                        label: Text(
                          isUpdating ? 'Update' : 'Add',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isUpdating ? AppTheme.amberAccent : AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: (items.length * 52.0).clamp(56.0, 280.0).toDouble(),
                    child: ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final it = items[idx];
                        final r = rates[it];
                        final isRowEditing = activeEditTarget == it;
                        return Container(
                          decoration: BoxDecoration(
                            color: isRowEditing
                                ? AppTheme.amberBright.withValues(alpha: isDark ? 0.20 : 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: isRowEditing
                                ? Border.all(color: AppTheme.amberBright, width: 1.3)
                                : null,
                          ),
                          child: ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                            onTap: () {
                              addCtrl.text = it;
                              rateCtrl.text = (r != null && r > 0)
                                  ? DecimalUtils.formatInput(r, blankIfZero: false)
                                  : '';
                              setDialogState(() {
                                editingOriginalItem = it;
                                feedbackMsg = null;
                              });
                              rateFocus.requestFocus();
                            },
                            title: Row(
                              children: [
                                Text(it, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody)),
                                if (isRowEditing) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.amberAccent,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'EDITING',
                                      style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.w800, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              (r != null && r > 0)
                                  ? 'Default Rate: ₹${DecimalUtils.format(r, minDecimals: 2)}'
                                  : 'No default rate set',
                              style: TextStyle(
                                fontSize: AppTheme.fontSmPlus,
                                color: (r != null && r > 0) ? AppTheme.successGreen : Colors.grey,
                                fontWeight: (r != null && r > 0) ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit Item / Rate',
                                  icon: Icon(
                                    isRowEditing ? Icons.edit_rounded : Icons.edit_outlined,
                                    size: 17,
                                    color: isRowEditing ? AppTheme.amberBright : null,
                                  ),
                                  onPressed: () {
                                    addCtrl.text = it;
                                    rateCtrl.text = (r != null && r > 0)
                                        ? DecimalUtils.formatInput(r, blankIfZero: false)
                                        : '';
                                    setDialogState(() {
                                      editingOriginalItem = it;
                                      feedbackMsg = null;
                                    });
                                    rateFocus.requestFocus();
                                  },
                                ),
                                if (items.length > 1)
                                  IconButton(
                                    tooltip: 'Delete Item',
                                    icon: const Icon(Icons.delete_outline_rounded, size: 17, color: Colors.redAccent),
                                    onPressed: () async {
                                      final nextItems = items.where((x) => x != it).toList();
                                      final nextRates = Map<String, double>.from(rates)..remove(it);
                                      await provider.saveSettings(
                                        provider.settings.copyWith(
                                          designItems: nextItems,
                                          designItemRates: nextRates,
                                        ),
                                      );
                                      if (editingOriginalItem == it) {
                                        addCtrl.clear();
                                        rateCtrl.clear();
                                      }
                                      setDialogState(() {
                                        if (editingOriginalItem == it) editingOriginalItem = null;
                                        feedbackMsg = 'Removed "$it"';
                                      });
                                    },
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ],
          );
        },
      ),
    );
    addCtrl.dispose();
    rateCtrl.dispose();
    rateFocus.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    _syncDraftsIfNeeded(provider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final highlight = AppTheme.boldHighlight(context, accent);
    final khatas = provider.accounts.map((a) => a.name).toList();
    final machineOpts = _activeKhata.isNotEmpty
        ? [
            (value: 'All Machines', label: 'All Machines'),
            ...provider.machineFilterOptions(_activeKhata),
          ]
        : [(value: 'All Machines', label: 'All Machines')];

    final availableMonths = provider.allRecords
        .map((r) => '${r.date.year.toString().padLeft(4, '0')}-${r.date.month.toString().padLeft(2, '0')}')
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    // Grand Summary calculations across all Khatas for active filters (Date + Machine + Shift + Search)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final q = _searchCtrl.text.trim().toLowerCase();
    final Map<String, List<String>> opCache = {};

    final isAllKhatas = _activeKhata.isEmpty || _activeKhata == 'All Khatas';
    final visibleDrafts = _drafts.where((d) {
      if (!isAllKhatas && d.khata.trim().toLowerCase() != _activeKhata.trim().toLowerCase()) {
        return false;
      }
      if (!_matchesDateScope(d.date, today, yesterday)) {
        return false;
      }
      if (_machineFilter != 'All Machines') {
        final pipeIdx = _machineFilter.indexOf('|');
        if (pipeIdx > 0) {
          final fKhata = _machineFilter.substring(0, pipeIdx).trim().toLowerCase();
          final fMachine = _machineFilter.substring(pipeIdx + 1).trim().toLowerCase();
          if (d.khata.trim().toLowerCase() != fKhata ||
              d.machineNo.trim().toLowerCase() != fMachine) {
            return false;
          }
        } else if (d.machineNo != _machineFilter) {
          return false;
        }
      }
      if (_shiftFilter != 'All Shifts' && d.shift != _shiftFilter) return false;
      if (_operatorFilter != 'All Operators' &&
          d.operatorCtrl.text.trim().toLowerCase() != _operatorFilter.trim().toLowerCase()) {
        return false;
      }
      if (_sampleFilter == 'Real' && d.isSample) return false;
      if (_sampleFilter == 'Sample' && !d.isSample) return false;
      if (_unassignedOpOnly) {
        if (d.isPlaceholder) return false;
        final op = d.operatorCtrl.text.trim().toUpperCase();
        if (op.isNotEmpty && op != 'NONE') return false;
      }
      if (q.isNotEmpty) {
        return d.machineNo.toLowerCase().contains(q) ||
            d.operatorCtrl.text.toLowerCase().contains(q) ||
            d.designCtrl.text.toLowerCase().contains(q) ||
            d.itemCtrl.text.toLowerCase().contains(q) ||
            d.notesCtrl.text.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final activeDateLabel = (_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null)
        ? '${DateFormat('dd-MM-yyyy').format(_rangeStart!)} → ${DateFormat('dd-MM-yyyy').format(_rangeEnd!)}'
        : (_dateScopeMode == 'date' && _selectedDate != null)
            ? DateFormat('dd-MM-yyyy').format(_selectedDate!)
            : (_dateScopeMode == 'month' && _selectedMonthKey != null)
                ? DateFormat('MMM yyyy').format(DateTime.parse('$_selectedMonthKey-01'))
                : 'All Dates';
    final activeExtraFilters = <String>[
      if (_machineFilter != 'All Machines') _machineFilter,
      if (_shiftFilter != 'All Shifts') _shiftFilter,
      if (_operatorFilter != 'All Operators') _operatorFilter,
      if (_sampleFilter != 'All') _sampleFilter,
      if (_unassignedOpOnly) 'No Operator',
    ];
    final activeFilterSummary = [activeDateLabel, ...activeExtraFilters].join(' • ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. Top Action Row: PDF + Add Production + Right Filter Sidebar Toggle
        Row(
          children: [
            ...widget.leadingTopActions,
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () async {
                final nav = Navigator.of(context);
                final providerRef = context.read<ProductionProvider>();
                await nav.push(
                  MaterialPageRoute(
                    builder: (_) => ProductionBatchMatrixScreen(
                      initialKhata: _activeKhata,
                      initialDate: _selectedDate ?? _defaultEntryDate,
                    ),
                  ),
                );
                if (!mounted) return;
                _syncDraftsIfNeeded(providerRef);
              },
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('Add Production', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: highlight,
                foregroundColor: AppTheme.contrastText(highlight),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(width: 8),
            // Khata Dropdown (All Khatas or specific Khata)
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: (_activeKhata == 'All Khatas' || khatas.contains(_activeKhata))
                      ? _activeKhata
                      : 'All Khatas',
                  isDense: true,
                  dropdownColor: AppTheme.cardBg(context),
                  icon: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: accent),
                  style: TextStyle(
                    fontSize: AppTheme.fontMd,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: 'All Khatas',
                      child: Text(
                        'All Khatas (${khatas.fold<int>(0, (s, k) => s + _uniqueMachinesForKhata(provider, k).length)} M)',
                      ),
                    ),
                    ...khatas.map((k) {
                      final mCount = _uniqueMachinesForKhata(provider, k).length;
                      return DropdownMenuItem<String>(
                        value: k,
                        child: Text('$k ($mCount M)'),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _activeKhata = val;
                      _machineFilter = 'All Machines';
                      _operatorFilter = 'All Operators';
                      _currentPage = 1;
                      _lastSyncSignature = '';
                    });
                    _notifyScope();
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Quick Search Box (same search behavior moved from Filter sidebar)
            SizedBox(
              width: 220,
              height: 36,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) {
                  setState(() => _currentPage = 1);
                  _notifyScope();
                },
                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'Search M.No, Operator, D.No...',
                  hintStyle: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                  prefixIcon: Icon(Icons.search_rounded, size: 16, color: AppTheme.textMuted(context)),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 15),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                            _notifyScope();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppTheme.cardBg(context),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 1.5)),
                ),
              ),
            ),
            const Spacer(),
            // Active Date & Filter Indicator Pill (always shows which date/filter is applied)
            InkWell(
              onTap: () => setState(() => _showFilterSidebar = !_showFilterSidebar),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.date_range_rounded, size: 14, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      activeFilterSummary,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: accent),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => setState(() => _showFilterSidebar = !_showFilterSidebar),
              icon: Icon(_showFilterSidebar ? Icons.chevron_right_rounded : Icons.tune_rounded, size: 16),
              label: Text(
                _showFilterSidebar ? 'Hide Filters' : 'Filters',
                style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _showFilterSidebar ? highlight : AppTheme.cardBg(context),
                foregroundColor: _showFilterSidebar ? AppTheme.contrastText(highlight) : accent,
                side: BorderSide(color: _showFilterSidebar ? highlight : accent.withValues(alpha: 0.6)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Highlighted Keyboard Shortcuts Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.12 : 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, size: 14, color: accent),
                  const SizedBox(width: 4),
                  Text('Fast Entry Shortcuts:', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent)),
                ],
              ),
              _shortcutBadge(context, 'Ctrl / Cmd + S', 'Save & Next Machine', accent),
              _shortcutBadge(context, 'Ctrl / Cmd + Enter', 'Save & Next Machine', accent),
              _shortcutBadge(context, 'Alt + Y', 'Load Yesterday Setup', accent),
              _shortcutBadge(context, 'Time (0448)', 'Auto 04:48', accent),
              ...(() {
                final targetK = (_activeKhata.isNotEmpty && _activeKhata != 'All Khatas') ? _activeKhata : '';
                if (targetK.isEmpty) return <Widget>[];
                final khataMachs = _uniqueMachinesForKhata(provider, targetK);
                final savedToday = provider.allRecords
                    .where((r) =>
                        r.accountName.trim().toLowerCase() == targetK.trim().toLowerCase() &&
                        _isSameDay(r.date, today))
                    .map((r) => r.machineNo)
                    .toSet();
                final pendingMachs = khataMachs.where((m) => !savedToday.contains(m)).toList();
                if (pendingMachs.isEmpty) {
                  return <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: AppTheme.pillDecoration(context, color: AppTheme.successGreenDark),
                      child: const Text(
                        'All Machines Saved Today',
                        style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                      ),
                    ),
                  ];
                }
                return <Widget>[
                  InkWell(
                    onTap: () {
                      final firstPending = _drafts
                          .where((d) =>
                              d.existingId == null &&
                              d.khata.trim().toLowerCase() == targetK.trim().toLowerCase() &&
                              d.machineNo == pendingMachs.first)
                          .firstOrNull;
                      if (firstPending != null) {
                        if (_horizontalCtrl.hasClients) _horizontalCtrl.jumpTo(0);
                        FocusScope.of(context).requestFocus(firstPending.operatorFocus);
                      }
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: AppTheme.pillDecoration(context, color: AppTheme.amberAccent),
                      child: Text(
                        'Pending Today (${pendingMachs.length}): ${pendingMachs.take(4).join(', ')}${pendingMachs.length > 4 ? '...' : ''}',
                        style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.amberAccent),
                      ),
                    ),
                  ),
                ];
              })(),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // 2. Theme-Aligned Excel Inline Spreadsheet Table + Overlay Right Filter Sidebar
        Stack(
          children: [
            CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyY, alt: true): () => _loadYesterdaySetup(provider, khatas),
          },
          child: Focus(
            skipTraversal: true,
            onKeyEvent: (_, event) => _handleSheetArrowKey(event, visibleDrafts),
            child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: LayoutBuilder(
              builder: (context, tableConstraints) {
                final bool showKhataCol = _activeKhata == 'All Khatas';
                final double availableW = tableConstraints.maxWidth.isFinite
                    ? tableConstraints.maxWidth
                    : (showKhataCol ? 1867.0 : 1785.0);
                // Fit 100% of available width on desktop/laptop (>= 960px) with zero horizontal scroll.
                final double tableWidth = math.max(960.0, availableW);
                final int totalWeight = (showKhataCol ? 76 : 0) +
                    96 + // Date
                    56 + // M.No
                    50 + // Shift
                    100 + // Operator
                    46 + // Frame
                    44 + // Break
                    74 + // Stitch
                    60 + // D.No
                    52 + // Time
                    54 + // Meter? Switch
                    62 + // Item
                    54 + // Meter
                    44 + // Heads
                    58 + // Rate
                    94 + // Amount
                    32 + // Off
                    32 + // Sample
                    88 + // Notes
                    118; // Action
                double colW(int weight) => ((tableWidth - 14) * weight) / totalWeight;

                return Scrollbar(
              controller: _horizontalCtrl,
              thumbVisibility: availableW < 960.0,
              child: SingleChildScrollView(
                controller: _horizontalCtrl,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    children: [
                      // Header
                      Container(
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                          border: Border(bottom: BorderSide(color: accent.withValues(alpha: 0.40), width: 1.5)),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                        child: Row(
                          children: [
                            if (showKhataCol) _hdr('Khata', colW(76)),
                            _hdr('Date', colW(96)),
                            _hdr('M.No', colW(56)),
                            _hdr('Shift', colW(50)),
                            _hdr('Operator', colW(100)),
                            _hdr('Frame', colW(46)),
                            _hdr('Break', colW(44)),
                            _hdr('Stitch', colW(74)),
                            _hdr('D.No', colW(60)),
                            _hdr('Time', colW(52)),
                            _hdr('Meter?', colW(54)),
                            _hdr('Item', colW(62)),
                            _hdr('Meter', colW(54)),
                            _hdr('Heads', colW(44)),
                            _hdr('₹ Rate', colW(58)),
                            _hdr('Amount', colW(94)),
                            _hdr('Off', colW(32)),
                            _hdr('Smp', colW(32)),
                            _hdr('Notes', colW(88)),
                            _hdr('Action', colW(118)),
                          ],
                        ),
                      ),
                      if (visibleDrafts.isEmpty)
                        Container(
                          height: math.max(320.0, MediaQuery.sizeOf(context).height - 280.0),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.filter_alt_off_rounded, size: 38, color: AppTheme.textMuted(context)),
                              const SizedBox(height: 10),
                              Text(
                                'No entries found for: $activeFilterSummary (${_activeKhata.isEmpty ? "All Khatas" : _activeKhata})',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Change the date filter or click "Show All Dates" to view all saved production records.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _dateScopeMode = 'all';
                                    _selectedDate = null;
                                    _selectedMonthKey = null;
                                    _filterDateCtrl.clear();
                                    _lastSyncSignature = '';
                                  });
                                  _notifyScope();
                                },
                                icon: const Icon(Icons.calendar_month_rounded, size: 15),
                                label: const Text('Show All Dates'),
                              ),
                            ],
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: 300,
                            maxHeight: math.max(420.0, MediaQuery.sizeOf(context).height - 265.0),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                      ...visibleDrafts.asMap().entries.map((entry) {
                        final rowIdx = entry.key;
                        final d = entry.value;
                        final isLowStitch = !d.isBreakdown &&
                            d.totalStitch > 0 &&
                            d.totalStitch < provider.settings.lowProductionStitchThreshold;
                        final opKey = '${d.khata}|${d.machineNo}';
                        final allowedOps = opCache.putIfAbsent(
                          opKey,
                          () => provider
                              .operatorsForMachine(d.khata, d.machineNo)
                              .map((e) => e.name)
                              .toList()
                            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
                        );

                        final isReadOnlySaved = d.existingId != null && !d.isEditingSaved;
                        final isModifiedExisting = d.existingId != null && d.isDirty;
                        final isIncompleteHighlight = d.hasValidationError && d.missingFields.isNotEmpty;
                        if (d.existingId == null) {
                          return _buildEmptySlotPlaceholderRow(
                            context: context,
                            d: d,
                            colW: colW,
                            accent: accent,
                            isDark: isDark,
                            provider: provider,
                          );
                        }
                        if (isReadOnlySaved) {
                          return _buildReadOnlySavedRow(
                            context: context,
                            d: d,
                            rowIdx: rowIdx,
                            isLowStitch: isLowStitch,
                            colW: colW,
                            accent: accent,
                            isDark: isDark,
                            provider: provider,
                          );
                        }
                        return CallbackShortcuts(
                          bindings: {
                            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.enter, control: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.enter, meta: true): () => _saveRow(d, provider),
                          },
                          child: Container(
                          key: ObjectKey(d),
                          decoration: BoxDecoration(
                            color: isIncompleteHighlight
                                ? AppTheme.dangerRed.withValues(alpha: isDark ? 0.16 : 0.08)
                                : d.existingId == null
                                    ? accent.withValues(alpha: isDark ? 0.12 : 0.06)
                                    : isModifiedExisting
                                        ? AppTheme.amberBright.withValues(alpha: isDark ? 0.14 : 0.08)
                                        : (rowIdx.isOdd ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.45) : Colors.transparent),
                            border: Border(
                              top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.55)),
                              left: isIncompleteHighlight
                                  ? BorderSide(color: AppTheme.dangerRed, width: 3.5)
                                  : isModifiedExisting
                                      ? const BorderSide(color: AppTheme.amberBright, width: 3)
                                      : BorderSide.none,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                          child: Row(
                            children: [
                              if (_activeKhata == 'All Khatas')
                                SizedBox(
                                  width: colW(76),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: d.existingId == null
                                        ? Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: accent.withValues(alpha: 0.35)),
                                            ),
                                            child: DropdownButton<String>(
                                              value: khatas.contains(d.khata) ? d.khata : (khatas.isNotEmpty ? khatas.first : null),
                                              isExpanded: true,
                                              isDense: true,
                                              underline: const SizedBox.shrink(),
                                              items: khatas
                                                  .map((k) => DropdownMenuItem(
                                                        value: k,
                                                        child: Text(k, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700)),
                                                      ))
                                                  .toList(),
                                              onChanged: (newKhata) {
                                                if (newKhata == null) return;
                                                final newMachines = _uniqueMachinesForKhata(provider, newKhata);
                                                final nextM = newMachines.isNotEmpty ? newMachines.first : d.machineNo;
                                                final machineObj = provider.getMachinesForAccount(newKhata).where((x) => x.machineNo == nextM).firstOrNull;
                                                final autoOp = provider.singleAutoOperatorForMachine(newKhata, nextM, fallbackDefault: machineObj?.defaultOperator ?? '') ?? '';
                                                setState(() {
                                                  final idx = _drafts.indexOf(d);
                                                  if (idx >= 0) {
                                                    final updated = _InlineRowDraft(
                                                      khata: newKhata,
                                                      date: d.date,
                                                      shift: d.shift,
                                                      machineNo: nextM,
                                                      calculationMethod: d.calculationMethod,
                                                      isBreakdown: d.isBreakdown,
                                                      isUserDraft: d.isUserDraft,
                                                      operatorName: autoOp,
                                                      frame: d.frameCtrl.text,
                                                      tBreak: d.tBreakCtrl.text,
                                                      designNo: d.designCtrl.text,
                                                      embTime: d.embTimeCtrl.text,
                                                      itemType: d.itemCtrl.text,
                                                      stitch: d.stitchCtrl.text,
                                                      meter: d.meterCtrl.text,
                                                      pieces: d.piecesCtrl.text,
                                                      heads: '${machineObj?.headCapacity ?? provider.settings.defaultHeads}',
                                                      rate: d.rateCtrl.text,
                                                      notes: d.notesCtrl.text,
                                                    );
                                                    _drafts[idx] = updated;
                                                    d.dispose();
                                                  }
                                                });
                                              },
                                            ),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: accent.withValues(alpha: 0.35)),
                                            ),
                                            child: Text(
                                              d.khata,
                                              textAlign: TextAlign.center,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                                            ),
                                          ),
                                  ),
                                ),
                              // Date cell (direct editable DD-MM-YYYY + optional calendar picker)
                              Builder(builder: (context) {
                                final isDateInvalid = d.dateCtrl.text.trim().isEmpty ||
                                    DateParseUtils.parseFlexibleDmy(d.dateCtrl.text) == null;
                                return SizedBox(
                                  width: colW(96),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: Focus(
                                      skipTraversal: true,
                                      onFocusChange: (hasFocus) {
                                        if (!hasFocus) _normalizeDraftDate(d);
                                      },
                                      child: TextField(
                                        controller: d.dateCtrl,
                                        focusNode: d.dateFocus,
                                        textInputAction: TextInputAction.done,
                                        onEditingComplete: () {},
                                        onChanged: (_) {
                                          final hadMissing = d.missingFields.remove('date');
                                          if (!d.isDirty || hadMissing) {
                                            setState(() => d.isDirty = true);
                                          }
                                        },
                                        onSubmitted: (_) {
                                          _normalizeDraftDate(d);
                                          FocusScope.of(context).requestFocus(d.operatorFocus);
                                        },
                                        style: TextStyle(
                                          fontSize: AppTheme.fontXsPlus,
                                          fontWeight: FontWeight.w700,
                                          color: isDateInvalid ? AppTheme.dangerRed : AppTheme.textPrimary(context),
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'DD-MM-YYYY',
                                          hintStyle: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textMuted(context)),
                                          filled: true,
                                          fillColor: isDateInvalid
                                              ? AppTheme.dangerRed.withValues(alpha: 0.08)
                                              : AppTheme.surfaceSubtle(context),
                                          isDense: true,
                                          contentPadding: const EdgeInsets.only(left: 4, top: 6.5, bottom: 6.5, right: 0),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(5),
                                            borderSide: BorderSide(color: isDateInvalid ? AppTheme.dangerRed : AppTheme.border(context)),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(5),
                                            borderSide: BorderSide(color: isDateInvalid ? AppTheme.dangerRed : AppTheme.border(context)),
                                          ),
                                          suffixIconConstraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                          suffixIcon: Tooltip(
                                            message: 'Pick Date from Calendar',
                                            child: InkWell(
                                              onTap: () async {
                                                final initial = DateParseUtils.parseFlexibleDmy(d.dateCtrl.text) ?? d.date;
                                                final picked = await showDatePicker(
                                                  context: context,
                                                  initialDate: initial,
                                                  firstDate: DateTime(2015),
                                                  lastDate: DateTime(2050),
                                                );
                                                if (picked != null) {
                                                  setState(() {
                                                    d.date = picked;
                                                    d.dateCtrl.text = DateParseUtils.formatDmy(picked);
                                                    d.isDirty = true;
                                                  });
                                                }
                                              },
                                              borderRadius: BorderRadius.circular(4),
                                              child: Padding(
                                                padding: const EdgeInsets.only(left: 1, right: 3),
                                                child: Icon(Icons.calendar_month_rounded, size: 12, color: accent),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              // M.No selector (unique machines for this row's Khata)
                              Builder(builder: (context) {
                                final rowMachines = _uniqueMachinesForKhata(provider, d.khata);
                                return SizedBox(
                                  width: colW(56),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: DropdownButton<String>(
                                      value: rowMachines.contains(d.machineNo)
                                          ? d.machineNo
                                          : (rowMachines.isNotEmpty ? rowMachines.first : null),
                                      isExpanded: true,
                                      isDense: true,
                                      iconSize: 14,
                                      underline: const SizedBox.shrink(),
                                      items: rowMachines
                                          .map((m) => DropdownMenuItem(
                                                value: m,
                                                child: Text(
                                                  m,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow: TextOverflow.visible,
                                                  style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                                                ),
                                              ))
                                          .toList(),
                                    onChanged: (v) {
                                      if (v == null) return;
                                      setState(() {
                                        d.machineNo = v;
                                        final machineObj = provider.getMachinesForAccount(d.khata).where((x) => x.machineNo == v).firstOrNull;
                                        if (machineObj != null && machineObj.headCapacity > 0) {
                                          d.headsCtrl.text = '${machineObj.headCapacity}';
                                        }
                                        final validOps = provider.operatorsForMachine(d.khata, v).map((e) => e.name).toList();
                                        if (!validOps.any((op) => op.toLowerCase() == d.operatorCtrl.text.trim().toLowerCase())) {
                                          d.operatorCtrl.text = provider.singleAutoOperatorForMachine(d.khata, v, fallbackDefault: machineObj?.defaultOperator ?? '') ?? '';
                                        }
                                        d.isDirty = true;
                                      });
                                    },
                                  ),
                                  ),
                                );
                              }),
                              // Shift toggle
                              SizedBox(
                                width: colW(50),
                                child: Center(
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      d.shift = d.shift == 'Day' ? 'Night' : 'Day';
                                      d.isDirty = true;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: d.shift == 'Day' ? Colors.amber.withValues(alpha: 0.2) : Colors.indigo.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        d.shift,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Strict Operator Autocomplete (A-Z, Up/Down/Enter, shows all when empty)
                              SizedBox(
                                width: colW(100),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AppAutocompleteField<String>(
                                    controller: d.operatorCtrl,
                                    focusNode: d.operatorFocus,
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    optionsBuilder: (q) {
                                      final currentOp = d.operatorCtrl.text.trim();
                                      final opsWithNone = <String>[
                                        'NONE',
                                        ...allowedOps,
                                        if (d.existingId != null &&
                                            currentOp.isNotEmpty &&
                                            currentOp.toUpperCase() != 'NONE' &&
                                            !allowedOps.any((op) => op.toLowerCase() == currentOp.toLowerCase()))
                                          currentOp,
                                      ];
                                      final t = q.trim().toLowerCase();
                                      if (t.isEmpty || opsWithNone.any((op) => op.toLowerCase() == t)) {
                                        return opsWithNone;
                                      }
                                      return [
                                        'NONE',
                                        ...opsWithNone.where((op) => op != 'NONE' && op.toLowerCase().contains(t)),
                                      ];
                                    },
                                    displayStringForOption: (op) => op == 'NONE' ? 'NONE (Optional)' : op,
                                    onSelected: (op) {
                                      setState(() {
                                        d.operatorCtrl.text = op;
                                        d.isDirty = true;
                                        d.missingFields.remove('operator');
                                      });
                                      FocusScope.of(context).requestFocus(d.frameFocus);
                                    },
                                    onChanged: (_) {
                                      final hadMissing = d.missingFields.remove('operator');
                                      if (!d.isDirty || hadMissing) {
                                        setState(() => d.isDirty = true);
                                      }
                                    },
                                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(d.frameFocus),
                                    decoration: InputDecoration(
                                      hintText: allowedOps.isEmpty ? 'No op assigned' : 'Operator',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: d.missingFields.contains('operator')
                                          ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                          : AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('operator') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('operator') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.frameCtrl,
                                colW(46),
                                d,
                                hint: 'Frame',
                                focusNode: d.frameFocus,
                                nextFocus: d.tBreakFocus,
                              ),
                              _cellInput(
                                d.tBreakCtrl,
                                colW(44),
                                d,
                                hint: '0',
                                numeric: true,
                                focusNode: d.tBreakFocus,
                                nextFocus: d.stitchFocus,
                              ),
                              _cellInput(
                                d.stitchCtrl,
                                colW(74),
                                d,
                                hint: '0',
                                numeric: true,
                                bold: true,
                                isWarning: isLowStitch || d.missingFields.contains('stitch'),
                                focusNode: d.stitchFocus,
                                nextFocus: d.designFocus,
                                fieldKey: 'stitch',
                              ),
                              // Design No. with live same-khata/machine rate auto-suggestion (no setState on typing)
                              SizedBox(
                                width: colW(60),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: TextField(
                                    controller: d.designCtrl,
                                    focusNode: d.designFocus,
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onChanged: (_) {
                                      d.isDirty = true;
                                      d.missingFields.remove('design');
                                      _autoFillFromDesign(d, provider, silentNoRebuild: true);
                                    },
                                    onSubmitted: (_) {
                                      _autoFillFromDesign(d, provider);
                                      FocusScope.of(context).requestFocus(d.embTimeFocus);
                                    },
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    decoration: InputDecoration(
                                      hintText: 'D.No',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: d.missingFields.contains('design')
                                          ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                          : AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('design') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('design') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.embTimeCtrl,
                                colW(52),
                                d,
                                hint: '08:30',
                                focusNode: d.embTimeFocus,
                                nextFocus: d.itemFocus,
                                inputFormatters: [_TimeColonFormatter()],
                                onBeforeNextFocus: () => _normalizeTimeCtrl(d.embTimeCtrl),
                              ),
                              // Calc Mode Switch (OFF = Stitch, ON = Meter)
                              SizedBox(
                                width: colW(54),
                                child: Center(
                                  child: Tooltip(
                                    message: d.calculationMethod == ProductionRecord.methodRateMeter
                                        ? 'Active: Rate × Meter (Click to switch to Stitch)'
                                        : 'Active: Stitch Calc (Click to switch to Meter)',
                                    child: Transform.scale(
                                      scale: 0.68,
                                      child: Switch(
                                        value: d.calculationMethod == ProductionRecord.methodRateMeter,
                                        activeThumbColor: AppTheme.tealAccent,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        onChanged: (isMeter) {
                                          setState(() {
                                            d.calculationMethod = isMeter
                                                ? ProductionRecord.methodRateMeter
                                                : ProductionRecord.methodStitch;
                                            d.isDirty = true;
                                          });
                                          if (isMeter) {
                                            FocusScope.of(context).requestFocus(d.meterFocus);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Item selector from Settings.designItems (Placed after Calc; Optional, includes NONE)
                              SizedBox(
                                width: colW(62),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AppAutocompleteField<String>(
                                    controller: d.itemCtrl,
                                    focusNode: d.itemFocus,
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    optionsBuilder: (q) {
                                      final sortedItems = List<String>.from(provider.settings.designItems)
                                        ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
                                      final allWithNone = <String>['NONE', ...sortedItems];
                                      final t = q.trim().toLowerCase();
                                      if (t.isEmpty || allWithNone.any((it) => it.toLowerCase() == t)) {
                                        return allWithNone;
                                      }
                                      return [
                                        'NONE',
                                        ...sortedItems.where((it) => it.toLowerCase().contains(t)),
                                      ];
                                    },
                                    displayStringForOption: (it) => it == 'NONE' ? 'None (Optional)' : it,
                                    onSelected: (it) {
                                      if (it.toUpperCase() == 'NONE') {
                                        setState(() {
                                          d.itemCtrl.clear();
                                          d.meterCtrl.clear();
                                          d.piecesCtrl.clear();
                                          d.calculationMethod = ProductionRecord.methodStitch;
                                          d.isDirty = true;
                                        });
                                        FocusScope.of(context).requestFocus(d.headsFocus);
                                        return;
                                      }
                                      setState(() {
                                        d.itemCtrl.text = it;
                                        d.isDirty = true;
                                      });
                                      _autoFillFromDesign(d, provider);
                                      FocusScope.of(context).requestFocus(
                                        d.calculationMethod == ProductionRecord.methodRateMeter
                                            ? d.meterFocus
                                            : d.headsFocus,
                                      );
                                    },
                                    onChanged: (val) {
                                      final clean = val.trim().toUpperCase();
                                      final shouldClear = clean.isEmpty || clean == 'NONE';
                                      final methodChanged = shouldClear && d.calculationMethod != ProductionRecord.methodStitch;
                                      if (shouldClear) {
                                        d.meterCtrl.clear();
                                        d.piecesCtrl.clear();
                                        d.calculationMethod = ProductionRecord.methodStitch;
                                      }
                                      if (!d.isDirty || methodChanged) {
                                        setState(() => d.isDirty = true);
                                      }
                                    },
                                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(
                                      d.calculationMethod == ProductionRecord.methodRateMeter
                                          ? d.meterFocus
                                          : d.headsFocus,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'None',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide(color: AppTheme.border(context))),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide(color: AppTheme.border(context))),
                                    ),
                                  ),
                                ),
                              ),
                              // Separate Meter column (enabled when Meter switch is ON or Item is selected)
                              SizedBox(
                                width: colW(54),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: TextField(
                                    controller: d.meterCtrl,
                                    focusNode: d.meterFocus,
                                    enabled: d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected,
                                    onChanged: (val) {
                                      final hadMissing = d.missingFields.remove('meter');
                                      final mVal = DecimalUtils.parse4(val);
                                      final nextMethod = mVal > 0
                                          ? ProductionRecord.methodRateMeter
                                          : (d.calculationMethod == ProductionRecord.methodRateMeter
                                              ? ProductionRecord.methodStitch
                                              : d.calculationMethod);
                                      final methodChanged = nextMethod != d.calculationMethod;
                                      d.calculationMethod = nextMethod;
                                      if (!d.isDirty || hadMissing || methodChanged) {
                                        setState(() => d.isDirty = true);
                                      }
                                    },
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onSubmitted: (_) => FocusScope.of(context).requestFocus(d.headsFocus),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: AppTheme.fontSmPlus,
                                      fontWeight: d.calculationMethod == ProductionRecord.methodRateMeter ? FontWeight.w700 : FontWeight.w500,
                                      color: (d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected)
                                          ? AppTheme.textPrimary(context)
                                          : AppTheme.textMuted(context),
                                    ),
                                    decoration: InputDecoration(
                                      hintText: (d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected) ? '0.0' : '-',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: !(d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected)
                                          ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.4)
                                          : (d.missingFields.contains('meter')
                                              ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                              : AppTheme.surfaceSubtle(context)),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
                                      disabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.45)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('meter')
                                              ? AppTheme.dangerRed
                                              : (d.calculationMethod == ProductionRecord.methodRateMeter
                                                  ? AppTheme.tealAccent
                                                  : AppTheme.border(context)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.headsCtrl,
                                colW(44),
                                d,
                                hint: '12',
                                numeric: true,
                                focusNode: d.headsFocus,
                                nextFocus: d.rateFocus,
                              ),
                              _cellInput(
                                d.rateCtrl,
                                colW(58),
                                d,
                                hint: '0.0000',
                                numeric: true,
                                isWarning: d.missingFields.contains('rate'),
                                focusNode: d.rateFocus,
                                nextFocus: d.notesFocus,
                                fieldKey: 'rate',
                              ),
                              SizedBox(
                                width: colW(94),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: AnimatedBuilder(
                                    animation: Listenable.merge([
                                      d.stitchCtrl,
                                      d.meterCtrl,
                                      d.headsCtrl,
                                      d.rateCtrl,
                                    ]),
                                    builder: (context, _) {
                                      final liveCalc = d.compute(provider);
                                      return Text(
                                        d.isBreakdown ? '₹0.00' : '₹${DecimalUtils.formatAmount(liveCalc.finalAmount)}',
                                        textAlign: TextAlign.right,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w800, color: AppTheme.successGreenDark),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: colW(32),
                                child: Checkbox(
                                  value: d.isBreakdown,
                                  activeColor: accent,
                                  onChanged: (v) => setState(() {
                                    d.isBreakdown = v ?? false;
                                    d.isDirty = true;
                                  }),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              SizedBox(
                                width: colW(32),
                                child: Tooltip(
                                  message: 'Sample entry (excluded from real production & operator ranking)',
                                  child: Checkbox(
                                    value: d.isSample,
                                    activeColor: AppTheme.amberAccent,
                                    onChanged: (v) => setState(() {
                                      d.isSample = v ?? false;
                                      d.isDirty = true;
                                    }),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: d.notesCtrl,
                                builder: (context, val, child) {
                                  final noteText = val.text.trim();
                                  return Tooltip(
                                    message: noteText.isNotEmpty
                                        ? 'Note (${d.machineNo} • ${d.shift}):\n$noteText'
                                        : '',
                                    waitDuration: const Duration(milliseconds: 120),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    margin: const EdgeInsets.symmetric(horizontal: 16),
                                    textStyle: const TextStyle(
                                      fontSize: AppTheme.fontMdPlus,
                                      color: Colors.white,
                                      height: 1.35,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.darkNavy,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: accent.withValues(alpha: 0.65)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.35),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: child!,
                                  );
                                },
                                child: KeyedSubtree(
                                  key: d.notesFieldKey,
                                  child: _cellInput(
                                    d.notesCtrl,
                                    colW(88),
                                    d,
                                    hint: 'Notes',
                                    focusNode: d.notesFocus,
                                    nextFocus: d.saveBtnFocus,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: colW(118),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        focusNode: d.saveBtnFocus,
                                        onPressed: () => _saveRow(d, provider),
                                        style: ButtonStyle(
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          backgroundColor: WidgetStatePropertyAll(
                                            d.existingId == null
                                                ? AppTheme.successGreen
                                                : (d.isDirty ? AppTheme.amberAccent : highlight),
                                          ),
                                          foregroundColor: const WidgetStatePropertyAll(Colors.white),
                                          padding: const WidgetStatePropertyAll(
                                            EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                          ),
                                          minimumSize: const WidgetStatePropertyAll(Size(42, 28)),
                                          shape: WidgetStatePropertyAll(
                                            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                          ),
                                          side: WidgetStateProperty.resolveWith((states) {
                                            if (states.contains(WidgetState.focused)) {
                                              return const BorderSide(color: Colors.white, width: 2.0);
                                            }
                                            return BorderSide.none;
                                          }),
                                        ),
                                        child: Text(
                                          d.existingId == null ? 'Save' : (d.isDirty ? 'Update*' : 'Update'),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                    if (d.existingId != null && d.isEditingSaved)
                                      ExcludeFocus(
                                        child: IconButton(
                                          tooltip: 'Cancel Edit',
                                          icon: Icon(Icons.close_rounded, size: 14, color: AppTheme.textMuted(context)),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
                                          onPressed: () => setState(() {
                                            d.isEditingSaved = false;
                                            d.isDirty = false;
                                            _lastSyncSignature = '';
                                          }),
                                        ),
                                      )
                                    else if (d.shift.toLowerCase() == 'day')
                                      ExcludeFocus(
                                        child: IconButton(
                                          tooltip: 'Copy D.No, Item, Time, Heads & Rate to Night row',
                                          icon: Icon(Icons.nightlight_round, size: 13, color: accent),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
                                          onPressed: () => _copyDayToNight(d, provider),
                                        ),
                                      )
                                    else
                                      const SizedBox(width: 22),
                                    const SizedBox(width: 2),
                                    IconButton(
                                      focusNode: d.deleteBtnFocus,
                                      tooltip: d.existingId == null ? 'Delete Row' : 'Delete Record',
                                      icon: const Icon(Icons.delete_outline_rounded, size: 15, color: Colors.redAccent),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
                                      style: ButtonStyle(
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        backgroundColor: WidgetStatePropertyAll(
                                          Colors.redAccent.withValues(alpha: 0.10),
                                        ),
                                        shape: WidgetStatePropertyAll(
                                          RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        ),
                                        side: WidgetStateProperty.resolveWith((states) {
                                          if (states.contains(WidgetState.focused)) {
                                            return const BorderSide(color: Colors.redAccent, width: 1.8);
                                          }
                                          return BorderSide(color: Colors.redAccent.withValues(alpha: 0.30));
                                        }),
                                      ),
                                      onPressed: () => _deleteRow(d, provider),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        );
                      }),
                              ],
                            ),
                          ),
                        ),
                      if (_totalMatchingSavedCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.tableHeaderBg(context),
                            border: Border(top: BorderSide(color: AppTheme.border(context))),
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
                          ),
                          child: TablePaginationBar(
                            currentPage: _currentPage,
                            totalPages: _rowsPerPage <= 0
                                ? 1
                                : ((_totalMatchingSavedCount - 1) ~/ _rowsPerPage) + 1,
                            totalItems: _totalMatchingSavedCount,
                            rowsPerPage: _rowsPerPage,
                            rowsPerPageOptions: const [25, 50, 100, -1],
                            isDark: isDark,
                            accentColor: accent,
                            onPageChanged: (page) => setState(() {
                              _currentPage = page;
                              _lastSyncSignature = '';
                            }),
                            onRowsPerPageChanged: (rows) => setState(() {
                              _rowsPerPage = rows;
                              _currentPage = 1;
                              _lastSyncSignature = '';
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
                );
              },
            ),
          ),
        ),
        ),
        ),
            if (_showFilterSidebar)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _showFilterSidebar = false),
                  child: Container(color: Colors.black.withValues(alpha: 0.16)),
                ),
              ),
            if (_showFilterSidebar)
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                width: 292,
                child: Material(
                  elevation: 16,
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.transparent,
                  child: SingleChildScrollView(
                    child: _buildRightFilterSidebar(
                      context,
                      provider,
                      khatas,
                      availableMonths,
                      machineOpts,
                      accent,
                      highlight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _updateState(VoidCallback fn) => setState(fn);
}
